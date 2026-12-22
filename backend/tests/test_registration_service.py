import hashlib

import pytest

from alkhedma_backend.application.authentication import RegistrationConflict, RegistrationService
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState
from alkhedma_backend.modules.authentication.otp import OtpPurpose, OtpVerificationResult


class Challenges:
    def __init__(self, result=OtpVerificationResult.VALID):
        self.result = result
        self.reservations = []
        self.completions = []

    def reserve_for_action(self, email, purpose, code, **kwargs):
        self.reservations.append((email, purpose, code, kwargs))
        return self.result

    def complete_action(self, email, purpose, **kwargs):
        self.completions.append((email, purpose, kwargs))
        return True


class Idempotency:
    def __init__(self):
        self.records = {}

    @staticmethod
    def payload_hash(payload):
        return hashlib.sha256(repr(sorted(payload.items())).encode()).hexdigest()

    def begin(self, *, scope, principal, key, payload):
        ref = (scope, principal, key)
        digest = self.payload_hash(payload)
        previous = self.records.get(ref)
        if previous:
            if previous["hash"] != digest:
                return IdempotencyState.PAYLOAD_MISMATCH, None
            if previous["response"] is not None:
                return IdempotencyState.REPLAY, previous["response"]
            return IdempotencyState.IN_PROGRESS, None
        self.records[ref] = {"hash": digest, "response": None}
        return IdempotencyState.STARTED, None

    def complete(self, *, scope, principal, key, payload, response):
        self.records[(scope, principal, key)]["response"] = response


class Identity:
    def __init__(self):
        self.marked = []

    def verify_registration_identity(self, token):
        assert token == "valid-firebase-id-token"
        return "firebase-uid-1", "Person@Example.com"

    def mark_email_verified(self, uid):
        self.marked.append(uid)


class Accounts:
    def __init__(self):
        self.created = []

    def create_account(self, **kwargs):
        self.created.append(kwargs)
        return {"accountId": "account-1", "status": "active", "role": kwargs["role"]}


def setup(otp_result=OtpVerificationResult.VALID):
    challenges, idempotency, identity, accounts = (
        Challenges(otp_result), Idempotency(), Identity(), Accounts()
    )
    service = RegistrationService(challenges, idempotency, identity, accounts)
    return service, challenges, identity, accounts


def test_registration_verifies_otp_before_firebase_verification_flag_or_account_creation():
    service, challenges, identity, accounts = setup()
    address = {
        "governorateId": "gov-cairo", "cityArea": "Nasr City",
        "street": "Example", "buildingNumber": "12",
    }

    account = service.register(
        token="valid-firebase-id-token", code="123456", full_name="Person",
        role="customer", phone_number="01000000000", default_address=address, key="key-1",
    )

    assert account["status"] == "active"
    assert challenges.reservations[0][:3] == (
        "person@example.com", OtpPurpose.EMAIL_VERIFICATION, "123456"
    )
    assert identity.marked == ["firebase-uid-1"]
    assert accounts.created[0]["firebase_uid"] == "firebase-uid-1"
    assert accounts.created[0]["email"] == "person@example.com"
    assert accounts.created[0]["phone_number"] == "01000000000"
    assert challenges.completions


def test_invalid_otp_does_not_mark_firebase_email_or_create_application_account():
    service, _, identity, accounts = setup(OtpVerificationResult.INVALID)

    with pytest.raises(RegistrationConflict):
        service.register(
            token="valid-firebase-id-token", code="999999", full_name="Person",
            role="provider", key="key-1",
        )

    assert identity.marked == []
    assert accounts.created == []


def test_registration_replays_same_account_response_for_idempotent_retry():
    service, _, identity, accounts = setup()
    args = {
        "token": "valid-firebase-id-token", "code": "123456",
        "full_name": "Person", "role": "provider", "key": "key-1",
    }

    first = service.register(**args)
    second = service.register(**args)

    assert second == first
    assert len(accounts.created) == 1
    assert identity.marked == ["firebase-uid-1"]


def test_same_idempotency_key_with_changed_registration_payload_conflicts():
    service, _, _, _ = setup()
    common = {"token": "valid-firebase-id-token", "code": "123456", "role": "provider", "key": "key-1"}
    service.register(**common, full_name="First")

    with pytest.raises(RegistrationConflict) as error:
        service.register(**common, full_name="Different")

    assert error.value.code == "IDEMPOTENCY_KEY_REUSED"


def test_account_already_exists_does_not_mark_email_verified():
    from alkhedma_backend.modules.authentication.errors import AccountAlreadyExists

    service, _, identity, accounts = setup()

    def fail_existing(**kwargs):
        raise AccountAlreadyExists("already exists")

    accounts.create_account = fail_existing

    with pytest.raises(RegistrationConflict):
        service.register(
            token="valid-firebase-id-token",
            code="123456",
            full_name="Person",
            role="provider",
            key="key-existing",
        )

    assert identity.marked == []
