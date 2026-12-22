from datetime import datetime, timedelta, timezone

import pytest
from firebase_admin import firestore

from alkhedma_backend.modules.authentication.firestore_otp import FirestoreOtpChallengeStore
from alkhedma_backend.modules.authentication.otp import (
    OtpIssueDecision,
    OtpPurpose,
    OtpVerificationResult,
)


NOW = datetime(2026, 12, 10, 12, 0, tzinfo=timezone.utc)


@pytest.fixture(autouse=True)
def run_transaction_callbacks_against_fake(monkeypatch):
    monkeypatch.setattr(firestore, "transactional", lambda callback: callback)


class Snapshot:
    def __init__(self, data):
        self._data = data
        self.exists = data is not None

    def to_dict(self):
        return self._data


class Ref:
    def __init__(self, db, collection, document_id):
        self.db = db
        self.key = (collection, document_id)

    def get(self, transaction=None):
        return Snapshot(self.db.documents.get(self.key))


class Collection:
    def __init__(self, db, name):
        self.db = db
        self.name = name

    def document(self, document_id):
        return Ref(self.db, self.name, document_id)


class Transaction:
    def __init__(self, db):
        self.db = db

    def set(self, ref, data):
        self.db.documents[ref.key] = dict(data)

    def update(self, ref, data):
        self.db.documents[ref.key].update(data)


class FakeFirestore:
    def __init__(self):
        self.documents = {}

    def collection(self, name):
        return Collection(self, name)

    def transaction(self):
        return Transaction(self)


def test_issue_stores_digest_only_and_separates_purposes():
    db = FakeFirestore()
    store = FirestoreOtpChallengeStore(db, "test-pepper")

    decision, _, _ = store.issue("person@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW)
    reset_decision, _, _ = store.issue(
        "person@example.test", OtpPurpose.PASSWORD_RESET, "654321", now=NOW
    )

    challenges = [data for (collection, _), data in db.documents.items() if collection == "otpChallenges"]
    assert decision is OtpIssueDecision.ALLOWED
    assert reset_decision is OtpIssueDecision.ALLOWED
    assert len(challenges) == 2
    assert all("email" not in item for item in challenges)
    assert all(item["codeDigest"] not in {"123456", "654321"} for item in challenges)


def test_issue_enforces_cooldown_and_hourly_limit_atomically():
    db = FakeFirestore()
    store = FirestoreOtpChallengeStore(db, "test-pepper")

    assert store.issue("p@example.test", OtpPurpose.PASSWORD_RESET, "111111", now=NOW)[0] is OtpIssueDecision.ALLOWED
    resend_limit = store.issue(
        "p@example.test", OtpPurpose.PASSWORD_RESET, "222222", now=NOW + timedelta(seconds=59)
    )
    assert resend_limit[0] is OtpIssueDecision.RESEND_TOO_SOON
    assert resend_limit[2] == 1
    for minute in (1, 2, 3, 4):
        assert store.issue(
            "p@example.test",
            OtpPurpose.PASSWORD_RESET,
            "333333",
            now=NOW + timedelta(minutes=minute),
        )[0] is OtpIssueDecision.ALLOWED
    hourly_limit = store.issue(
        "p@example.test",
        OtpPurpose.PASSWORD_RESET,
        "444444",
        now=NOW + timedelta(minutes=5),
    )
    assert hourly_limit[0] is OtpIssueDecision.HOURLY_LIMIT_REACHED
    assert hourly_limit[2] == 55 * 60


def test_verify_counts_failed_attempts_then_consumes_once():
    store = FirestoreOtpChallengeStore(FakeFirestore(), "test-pepper")
    store.issue("p@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW)

    assert store.verify("p@example.test", OtpPurpose.PASSWORD_RESET, "123456", now=NOW) is OtpVerificationResult.INVALID
    for _ in range(5):
        result = store.verify("p@example.test", OtpPurpose.EMAIL_VERIFICATION, "999999", now=NOW)
    assert result is OtpVerificationResult.EXHAUSTED
    assert store.verify("p@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW) is OtpVerificationResult.EXHAUSTED


def test_verify_accepts_a_code_once_and_expires_at_five_minutes():
    store = FirestoreOtpChallengeStore(FakeFirestore(), "test-pepper")
    store.issue("p@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW)

    assert store.verify("p@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW) is OtpVerificationResult.VALID
    assert store.verify("p@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW) is OtpVerificationResult.USED

    store.issue("q@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW)
    assert store.verify(
        "q@example.test", OtpPurpose.EMAIL_VERIFICATION, "123456", now=NOW + timedelta(minutes=5)
    ) is OtpVerificationResult.EXPIRED


def test_action_reservation_allows_same_retry_and_consumes_only_after_completion():
    db = FakeFirestore()
    store = FirestoreOtpChallengeStore(db, "test-pepper")
    store.issue("reset@example.test", OtpPurpose.PASSWORD_RESET, "123456", now=NOW)

    kwargs = {"action_id": "action-1", "payload_hash": "payload-1"}
    assert store.reserve_for_action(
        "reset@example.test", OtpPurpose.PASSWORD_RESET, "123456", **kwargs, now=NOW
    ) is OtpVerificationResult.VALID
    assert store.reserve_for_action(
        "reset@example.test", OtpPurpose.PASSWORD_RESET, "123456", **kwargs, now=NOW
    ) is OtpVerificationResult.VALID
    assert store.reserve_for_action(
        "reset@example.test", OtpPurpose.PASSWORD_RESET, "123456",
        action_id="other", payload_hash="payload-1", now=NOW,
    ) is OtpVerificationResult.USED
    assert store.complete_action(
        "reset@example.test", OtpPurpose.PASSWORD_RESET, **kwargs, now=NOW
    )
    assert store.verify(
        "reset@example.test", OtpPurpose.PASSWORD_RESET, "123456", now=NOW
    ) is OtpVerificationResult.USED
