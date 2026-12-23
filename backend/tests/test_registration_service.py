import hashlib

import pytest

from alkhedma_backend.application.authentication import RegistrationConflict, RegistrationService
from alkhedma_backend.modules.authentication.errors import AccountAlreadyExists
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState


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
    def verify_registration_identity(self, token):
        assert token == "valid-firebase-id-token"
        return "firebase-uid-1", "Person@Example.com"


class Accounts:
    def __init__(self):
        self.created = []

    def create_account(self, **kwargs):
        self.created.append(kwargs)
        return {"accountId": "account-1", "status": "active", "role": kwargs["role"]}


def setup():
    idempotency, identity, accounts = Idempotency(), Identity(), Accounts()
    service = RegistrationService(idempotency, identity, accounts)
    return service, identity, accounts


def test_registration_creates_active_account_directly_from_verified_token():
    service, _, accounts = setup()
    address = {
        "governorateId": "gov-cairo", "cityArea": "Nasr City",
        "street": "Example", "buildingNumber": "12",
    }

    account = service.register(
        token="valid-firebase-id-token", full_name="Person",
        role="customer", phone_number="01000000000", default_address=address, key="key-1",
    )

    assert account["status"] == "active"
    assert accounts.created[0]["firebase_uid"] == "firebase-uid-1"
    assert accounts.created[0]["email"] == "person@example.com"
    assert accounts.created[0]["phone_number"] == "01000000000"


def test_registration_replays_same_account_response_for_idempotent_retry():
    service, _, accounts = setup()
    args = {
        "token": "valid-firebase-id-token",
        "full_name": "Person", "role": "provider", "key": "key-1",
    }

    first = service.register(**args)
    second = service.register(**args)

    assert second == first
    assert len(accounts.created) == 1


def test_same_idempotency_key_with_changed_registration_payload_conflicts():
    service, _, _ = setup()
    common = {"token": "valid-firebase-id-token", "role": "provider", "key": "key-1"}
    service.register(**common, full_name="First")

    with pytest.raises(RegistrationConflict) as error:
        service.register(**common, full_name="Different")

    assert error.value.code == "IDEMPOTENCY_KEY_REUSED"


def test_account_already_exists_raises_registration_conflict():
    service, _, accounts = setup()

    def fail_existing(**kwargs):
        raise AccountAlreadyExists("already exists")

    accounts.create_account = fail_existing

    with pytest.raises(RegistrationConflict):
        service.register(
            token="valid-firebase-id-token",
            full_name="Person",
            role="provider",
            key="key-existing",
        )
