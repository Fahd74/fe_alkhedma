import hashlib

import pytest

from alkhedma_backend.application.authentication import (
    PasswordResetConflict,
    PasswordResetService,
)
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
        record_key = (scope, principal, key)
        digest = self.payload_hash(payload)
        existing = self.records.get(record_key)
        if existing:
            if existing["hash"] != digest:
                return IdempotencyState.PAYLOAD_MISMATCH, None
            if existing["response"] is not None:
                return IdempotencyState.REPLAY, existing["response"]
            return IdempotencyState.IN_PROGRESS, None
        self.records[record_key] = {"hash": digest, "response": None}
        return IdempotencyState.STARTED, None

    def complete(self, *, scope, principal, key, payload, response):
        self.records[(scope, principal, key)]["response"] = response


class Accounts:
    def active_firebase_uid(self, email):
        return "firebase-uid-1"


class Identity:
    def __init__(self):
        self.updates = []

    def update_password(self, uid, password):
        self.updates.append((uid, password))


def setup(result=OtpVerificationResult.VALID):
    challenges, idempotency, identity = Challenges(result), Idempotency(), Identity()
    service = PasswordResetService(challenges, idempotency, Accounts(), identity)
    return service, challenges, idempotency, identity


def test_password_reset_updates_firebase_consumes_challenge_and_replays_same_result():
    service, challenges, _, identity = setup()
    args = {
        "email": " Person@Example.com ", "code": "123456",
        "new_password": "long-password", "key": "key-1",
    }

    assert service.reset(**args) == {"accepted": True}
    assert service.reset(**args) == {"accepted": True}
    assert identity.updates == [("firebase-uid-1", "long-password")]
    assert challenges.completions


def test_invalid_code_is_conflict_and_does_not_update_firebase():
    service, _, _, identity = setup(OtpVerificationResult.INVALID)
    with pytest.raises(PasswordResetConflict):
        service.reset(email="p@example.test", code="999999", new_password="long-password", key="k")
    assert identity.updates == []


def test_same_idempotency_key_with_different_password_is_rejected():
    service, _, _, _ = setup()
    common = {"email": "p@example.test", "code": "123456", "key": "k"}
    service.reset(**common, new_password="password-one")
    with pytest.raises(PasswordResetConflict):
        service.reset(**common, new_password="password-two")


def test_firebase_failure_can_resume_same_reserved_action_on_retry():
    class FlakyIdentity(Identity):
        def update_password(self, uid, password):
            self.updates.append((uid, password))
            if len(self.updates) == 1:
                raise RuntimeError("temporary Firebase failure")

    challenges, idempotency, identity = Challenges(), Idempotency(), FlakyIdentity()
    service = PasswordResetService(challenges, idempotency, Accounts(), identity)
    args = {"email": "p@example.test", "code": "123456", "new_password": "long-password", "key": "k"}

    with pytest.raises(RuntimeError):
        service.reset(**args)
    assert service.reset(**args) == {"accepted": True}
    assert len(challenges.reservations) == 2
    assert len(identity.updates) == 2
