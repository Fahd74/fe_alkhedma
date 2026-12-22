import pytest
from firebase_admin import firestore

from alkhedma_backend import create_app
from alkhedma_backend.application.authentication import OtpRateLimitError
from alkhedma_backend.modules.authentication.otp import OtpIssueDecision, OtpPurpose


class AccountLookup:
    def __init__(self, exists=False):
        self.exists = exists
        self.lookups = []

    def email_exists(self, email):
        self.lookups.append(email)
        return self.exists


class OtpService:
    def __init__(self, error=None):
        self.error = error
        self.requests = []

    def request_code(self, email, purpose, *, eligible=True):
        self.requests.append((email, purpose, eligible))
        if self.error:
            raise self.error


def build_app(*, lookup=None, service=None, reset_service=None, registration_service=None):
    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        AUTH_OTP_SERVICE = service or OtpService()
        AUTH_ACCOUNT_LOOKUP = lookup or AccountLookup()
        AUTH_PASSWORD_RESET_SERVICE = reset_service
        AUTH_REGISTRATION_SERVICE = registration_service

    return create_app(TestConfig)


def test_registration_otp_returns_contract_envelope_and_does_not_disclose_existing_email():
    lookup = AccountLookup(exists=True)
    service = OtpService()
    app = build_app(lookup=lookup, service=service)

    response = app.test_client().post(
        "/api/v1/auth/registration-otp",
        json={"email": "person@example.com"},
        headers={"X-Request-ID": "request-1"},
    )

    assert response.status_code == 202
    assert response.get_json() == {"data": {"accepted": True}, "meta": {"requestId": "request-1"}}
    assert service.requests == [("person@example.com", OtpPurpose.EMAIL_VERIFICATION, False)]


def test_password_reset_otp_is_generic_for_unknown_email():
    lookup = AccountLookup(exists=False)
    service = OtpService()
    response = build_app(lookup=lookup, service=service).test_client().post(
        "/api/v1/auth/password-reset-otp", json={"email": "person@example.com"}
    )

    assert response.status_code == 202
    assert response.get_json()["data"] == {"accepted": True}
    assert service.requests == [("person@example.com", OtpPurpose.PASSWORD_RESET, False)]


@pytest.mark.parametrize(
    ("path", "exists", "expected_sends"),
    [
        ("registration-otp", False, 1),
        ("registration-otp", True, 0),
        ("password-reset-otp", True, 1),
        ("password-reset-otp", False, 0),
    ],
)
def test_otp_api_with_firestore_store_does_not_disclose_account_existence(
    monkeypatch, path, exists, expected_sends,
):
    from alkhedma_backend.application.authentication import AuthenticationOtpService
    from alkhedma_backend.modules.authentication.firestore_otp import FirestoreOtpChallengeStore
    from test_authentication_service import FakeEmailSender
    from test_firestore_otp_store import FakeFirestore

    monkeypatch.setattr(firestore, "transactional", lambda callback: callback)
    db = FakeFirestore()
    sender = FakeEmailSender()
    service = AuthenticationOtpService(
        FirestoreOtpChallengeStore(db, "test-pepper"), sender
    )
    client = build_app(lookup=AccountLookup(exists), service=service).test_client()
    body = {"email": "person@example.test"}

    response = client.post(f"/api/v1/auth/{path}", json=body)
    assert response.status_code == 202
    assert response.get_json()["data"] == {"accepted": True}
    assert len(sender.sent) == expected_sends
    assert sum(key[0] == "otpChallenges" for key in db.documents) == expected_sends
    assert sum(key[0] == "otpSendLimits" for key in db.documents) == 1

    limited = client.post(f"/api/v1/auth/{path}", json=body)
    assert limited.status_code == 429
    assert int(limited.headers["Retry-After"]) > 0
    assert len(sender.sent) == expected_sends


def test_registered_email_is_eligible_for_password_reset():
    lookup = AccountLookup(exists=True)
    service = OtpService()
    response = build_app(lookup=lookup, service=service).test_client().post(
        "/api/v1/auth/password-reset-otp", json={"email": "person@example.com"}
    )

    assert response.status_code == 202
    assert service.requests == [("person@example.com", OtpPurpose.PASSWORD_RESET, True)]


def test_rate_limit_uses_shared_contract_error_envelope():
    service = OtpService(
        OtpRateLimitError(OtpIssueDecision.RESEND_TOO_SOON, retry_after_seconds=7)
    )
    response = build_app(service=service).test_client().post(
        "/api/v1/auth/registration-otp", json={"email": "person@example.com"}
    )

    assert response.status_code == 429
    assert response.get_json()["error"]["code"] == "RATE_LIMITED"
    assert response.headers.get("Retry-After") == "7"
    assert response.get_json()["error"]["details"]["retryAfterSeconds"] == 7
    assert "requestId" in response.get_json()["meta"]


def test_hourly_otp_limit_returns_the_actual_remaining_window():
    service = OtpService(
        OtpRateLimitError(
            OtpIssueDecision.HOURLY_LIMIT_REACHED, retry_after_seconds=3300
        )
    )
    response = build_app(service=service).test_client().post(
        "/api/v1/auth/registration-otp", json={"email": "person@example.com"}
    )

    assert response.status_code == 429
    assert response.headers.get("Retry-After") == "3300"
    assert response.get_json()["error"]["details"] == {
        "retryAfterSeconds": 3300,
        "reason": OtpIssueDecision.HOURLY_LIMIT_REACHED.value,
    }


def test_invalid_body_and_unconfigured_services_fail_with_safe_errors():
    client = build_app().test_client()
    missing = client.post("/api/v1/auth/registration-otp", json={})
    malformed = client.post("/api/v1/auth/password-reset-otp", data="{", content_type="application/json")
    unavailable = create_app().test_client().post(
        "/api/v1/auth/registration-otp", json={"email": "person@example.com"}
    )

    assert missing.status_code == 422
    assert malformed.status_code == 400
    assert unavailable.status_code == 503


def test_password_reset_validates_contract_and_requires_idempotency_key():
    client = build_app().test_client()
    body = {
        "email": "person@example.com", "verificationCode": "123456",
        "newPassword": "long-password",
    }
    invalid = client.post("/api/v1/auth/password-reset", json={**body, "extra": True})
    missing_key = client.post("/api/v1/auth/password-reset", json=body)

    assert invalid.status_code == 422
    assert missing_key.status_code == 400


def test_password_reset_returns_acknowledgement_with_idempotency_key():
    class ResetService:
        def reset(self, **kwargs):
            assert kwargs["key"] == "00000000-0000-4000-8000-000000000001"
            assert kwargs["code"] == "123456"
            return {"accepted": True}

    body = {
        "email": "person@example.com", "verificationCode": "123456",
        "newPassword": "long-password",
    }
    response = build_app(reset_service=ResetService()).test_client().post(
        "/api/v1/auth/password-reset", json=body,
        headers={"Idempotency-Key": "00000000-0000-4000-8000-000000000001"},
    )

    assert response.status_code == 200
    assert response.get_json()["data"] == {"accepted": True}


def test_customer_registration_requires_customer_address_and_auth_headers():
    client = build_app().test_client()
    body = {"verificationCode": "123456", "fullName": "Mona", "role": "customer"}

    response = client.post("/api/v1/auth/register", json=body)

    assert response.status_code == 422
    assert "defaultAddress" in response.get_json()["error"]["details"]["fieldErrors"]


def test_provider_registration_rejects_customer_address_and_requires_firebase_token():
    body = {
        "verificationCode": "123456", "fullName": "Provider", "role": "provider",
        "defaultAddress": {"governorateId": "gov-cairo"},
    }
    response = build_app().test_client().post(
        "/api/v1/auth/register", json=body,
        headers={"Idempotency-Key": "00000000-0000-4000-8000-000000000001"},
    )

    assert response.status_code == 422


def test_registration_uses_otp_then_creates_account_and_returns_contract_response():
    class RegistrationService:
        def __init__(self):
            self.calls = []

        def register(self, **kwargs):
            assert kwargs["token"] == "firebase-token"
            assert kwargs["code"] == "123456"
            assert kwargs["role"] == "provider"
            assert kwargs["default_address"] is None
            assert kwargs["key"] == "00000000-0000-4000-8000-000000000001"
            self.calls.append(kwargs)
            return {"accountId": "account-1", "role": "provider", "status": "active"}

    registration_service = RegistrationService()
    response = build_app(registration_service=registration_service).test_client().post(
        "/api/v1/auth/register",
        json={
            "verificationCode": "123456",
            "fullName": "Provider",
            "role": "provider",
            "phoneNumber": "  +20123456789  ",
        },
        headers={
            "Authorization": "Bearer firebase-token",
            "Idempotency-Key": "00000000-0000-4000-8000-000000000001",
        },
    )

    assert response.status_code == 201
    assert response.get_json()["data"]["status"] == "active"
    assert registration_service.calls[0]["phone_number"] == "+20123456789"


def test_registration_rejects_whitespace_only_phone_number():
    response = build_app().test_client().post(
        "/api/v1/auth/register",
        json={
            "verificationCode": "123456",
            "fullName": "Provider",
            "role": "provider",
            "phoneNumber": "   ",
        },
        headers={
            "Authorization": "Bearer firebase-token",
            "Idempotency-Key": "00000000-0000-4000-8000-000000000001",
        },
    )

    assert response.status_code == 422
    assert "phoneNumber" in response.get_json()["error"]["details"]["fieldErrors"]
