"""Authentication and account lifecycle integration against local Firebase emulators.

Run from ``backend`` with:

    firebase emulators:exec --config ../firebase.json --project demo-alkhedma --only auth,firestore "python -m pytest -q tests/test_firebase_auth_emulator.py"
"""

from __future__ import annotations

import ipaddress
import json
import os
import urllib.error
import urllib.parse
import urllib.request
import uuid

import firebase_admin
import pytest
from firebase_admin import auth, credentials, firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService
from alkhedma_backend.application.authentication import (
    AuthenticationOtpService,
    PasswordResetService,
    RegistrationService,
)
from alkhedma_backend.infrastructure.firebase import FirebaseIdentityProvider
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import FirestoreAccountProfileStore
from alkhedma_backend.modules.authentication.firestore_accounts import FirestoreAccountLookup
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    IDEMPOTENCY_COLLECTION,
    FirestoreIdempotencyStore,
)
from alkhedma_backend.modules.authentication.firestore_otp import (
    OTP_CHALLENGES_COLLECTION,
    OTP_SEND_LIMITS_COLLECTION,
    FirestoreOtpChallengeStore,
)
from alkhedma_backend.modules.authentication.firestore_registration import FirestoreRegistrationStore
from alkhedma_backend.modules.authentication.otp import OtpPurpose
from alkhedma_backend.modules.identity_access.service import FirestoreIdentityAccessService


pytestmark = pytest.mark.skipif(
    not (
        os.environ.get("FIREBASE_AUTH_EMULATOR_HOST")
        and os.environ.get("FIRESTORE_EMULATOR_HOST")
    ),
    reason="Run with Firebase Auth and Firestore emulators via firebase emulators:exec",
)


class _AnonymousEmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


class _CapturingEmailSender:
    def __init__(self):
        self.messages = []

    def send_otp(self, recipient, code, purpose):
        self.messages.append((recipient, code, purpose))
        return "emulator-email"


def _require_loopback_emulator(name: str) -> str:
    host = os.environ[name]
    parsed = urllib.parse.urlsplit(f"//{host}")
    hostname = parsed.hostname
    if not hostname:
        pytest.fail(f"{name} must contain a local emulator host and port")
    try:
        is_loopback = ipaddress.ip_address(hostname).is_loopback
    except ValueError:
        is_loopback = hostname == "localhost"
    if not is_loopback:
        pytest.fail(f"{name} must point to a loopback emulator")
    return host


def _identity_toolkit_request(operation: str, payload: dict) -> dict:
    host = _require_loopback_emulator("FIREBASE_AUTH_EMULATOR_HOST")
    url = (
        f"http://{host}/identitytoolkit.googleapis.com/v1/"
        f"accounts:{operation}?key=fake-api-key"
    )
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=5) as response:
        return json.loads(response.read().decode("utf-8"))


@pytest.mark.parametrize("role", ["customer", "provider"])
def test_registration_and_password_reset_run_against_firebase_emulators(role):
    _require_loopback_emulator("FIREBASE_AUTH_EMULATOR_HOST")
    _require_loopback_emulator("FIRESTORE_EMULATOR_HOST")

    project_id = os.environ.get("GCLOUD_PROJECT") or os.environ.get("GOOGLE_CLOUD_PROJECT")
    if not project_id or not project_id.startswith("demo-"):
        pytest.fail("Use a Firebase demo project, for example --project demo-alkhedma")
    try:
        firebase_admin.get_app()
    except ValueError:
        pass
    else:
        pytest.fail("This integration test requires an isolated Firebase Admin default app")

    admin_app = firebase_admin.initialize_app(
        credential=_AnonymousEmulatorCredential(),
        options={"projectId": project_id},
    )
    db = firestore.client(app=admin_app)
    identity = FirebaseIdentityProvider(project_id)
    otp_pepper = "local-emulator-otp-pepper"
    idempotency_pepper = "local-emulator-idempotency-pepper"
    challenges = FirestoreOtpChallengeStore(db, otp_pepper)
    idempotency = FirestoreIdempotencyStore(db, idempotency_pepper)
    accounts = FirestoreAccountLookup(db)
    email_sender = _CapturingEmailSender()
    user_uid = None
    account_id = None
    email = f"auth-emulator-{role}-{uuid.uuid4().hex}@example.test"
    initial_password = "initial-emulator-password"
    reset_password = "reset-emulator-password"
    failed_registration_key = str(uuid.uuid4())
    registration_key = str(uuid.uuid4())
    password_reset_key = str(uuid.uuid4())

    try:
        client_auth = _identity_toolkit_request(
            "signUp",
            {"email": email, "password": initial_password, "returnSecureToken": True},
        )
        user_uid = client_auth["localId"]
        id_token = client_auth["idToken"]
        assert auth.get_user(user_uid, app=admin_app).email_verified is False
        assert identity.verify_registration_identity(id_token) == (user_uid, email)

        otp_service = AuthenticationOtpService(challenges, email_sender)
        identity_access = FirestoreIdentityAccessService(db, identity)
        profile_service = AccountProfileService(FirestoreAccountProfileStore(db))
        app_config = type(
            "EmulatorAuthConfig",
            (),
            {
                "APP_ENV": "test",
                "LOG_LEVEL": "ERROR",
                "SECRET_KEY": "local-emulator-only",
                "FIREBASE_PROJECT_ID": project_id,
                "AUTH_OTP_SERVICE": otp_service,
                "AUTH_ACCOUNT_LOOKUP": accounts,
                "AUTH_PASSWORD_RESET_SERVICE": PasswordResetService(
                    challenges, idempotency, accounts, identity
                ),
                "AUTH_REGISTRATION_SERVICE": RegistrationService(
                    challenges, idempotency, identity, FirestoreRegistrationStore(db)
                ),
                "IDENTITY_ACCESS_SERVICE": identity_access,
                "ACCOUNT_PROFILE_SERVICE": profile_service,
            },
        )
        flask_client = create_app(app_config).test_client()
        authorization = {"Authorization": f"Bearer {id_token}"}

        before_verification = flask_client.get("/api/v1/accounts/me", headers=authorization)
        assert before_verification.status_code == 403

        otp_response = flask_client.post(
            "/api/v1/auth/registration-otp", json={"email": email}
        )
        assert otp_response.status_code == 202
        registration_code = email_sender.messages[-1][1]
        registration_body = {
            "verificationCode": registration_code,
            "fullName": f"Emulator {role.title()}",
            "role": role,
        }
        if role == "customer":
            registration_body["defaultAddress"] = {
                "governorateId": "gov-cairo",
                "cityArea": "Nasr City",
                "street": "Test Street",
                "buildingNumber": "1",
            }

        invalid_registration = flask_client.post(
            "/api/v1/auth/register",
            json={
                **registration_body,
                "verificationCode": "000000" if registration_code != "000000" else "000001",
            },
            headers={**authorization, "Idempotency-Key": failed_registration_key},
        )
        assert invalid_registration.status_code == 409
        assert auth.get_user(user_uid, app=admin_app).email_verified is False
        assert accounts.email_exists(email) is False

        registration = flask_client.post(
            "/api/v1/auth/register",
            json=registration_body,
            headers={**authorization, "Idempotency-Key": registration_key},
        )
        assert registration.status_code == 201
        account = registration.get_json()["data"]
        account_id = account["accountId"]
        assert account["status"] == "active"
        assert account["role"] == role
        profile_collection = "customerProfiles" if role == "customer" else "providerProfiles"
        other_profile_collection = "providerProfiles" if role == "customer" else "customerProfiles"
        assert db.collection(profile_collection).document(account_id).get().exists
        assert not db.collection(other_profile_collection).document(account_id).get().exists
        assert auth.get_user(user_uid, app=admin_app).email_verified is True

        verified_sign_in = _identity_toolkit_request(
            "signInWithPassword",
            {"email": email, "password": initial_password, "returnSecureToken": True},
        )
        verified_authorization = {"Authorization": f"Bearer {verified_sign_in['idToken']}"}
        after_verification = flask_client.get(
            "/api/v1/accounts/me", headers=verified_authorization
        )
        assert after_verification.status_code == 200
        assert after_verification.get_json()["data"]["accountId"] == account_id

        reset_otp = flask_client.post(
            "/api/v1/auth/password-reset-otp", json={"email": email}
        )
        assert reset_otp.status_code == 202
        reset_code = email_sender.messages[-1][1]
        reset = flask_client.post(
            "/api/v1/auth/password-reset",
            json={
                "email": email,
                "verificationCode": reset_code,
                "newPassword": reset_password,
            },
            headers={"Idempotency-Key": password_reset_key},
        )
        assert reset.status_code == 200

        signed_in = _identity_toolkit_request(
            "signInWithPassword",
            {"email": email, "password": reset_password, "returnSecureToken": True},
        )
        assert signed_in["localId"] == user_uid
        assert identity.verify_registration_identity(signed_in["idToken"]) == (user_uid, email)
        with pytest.raises(urllib.error.HTTPError) as rejected_old_password:
            _identity_toolkit_request(
                "signInWithPassword",
                {"email": email, "password": initial_password, "returnSecureToken": True},
            )
        assert rejected_old_password.value.code == 400
    finally:
        if account_id:
            for collection in ("userAccounts", "customerProfiles", "providerProfiles"):
                db.collection(collection).document(account_id).delete()
        if user_uid:
            db.collection("firebaseUidMappings").document(user_uid).delete()
        for purpose in (OtpPurpose.EMAIL_VERIFICATION, OtpPurpose.PASSWORD_RESET):
            key = challenges._key(email, purpose)
            db.collection(OTP_CHALLENGES_COLLECTION).document(key).delete()
            db.collection(OTP_SEND_LIMITS_COLLECTION).document(key).delete()
        for scope, principal, key in (
            (RegistrationService.SCOPE, user_uid, failed_registration_key),
            (RegistrationService.SCOPE, user_uid, registration_key),
            (PasswordResetService.SCOPE, email, password_reset_key),
        ):
            if principal:
                record_id = idempotency._record_id(scope, principal, key)
                db.collection(IDEMPOTENCY_COLLECTION).document(record_id).delete()
        if user_uid:
            auth.delete_user(user_uid, app=admin_app)
        firebase_admin.delete_app(admin_app)
