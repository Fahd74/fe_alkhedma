from datetime import datetime, timezone
import hashlib
import json

import pytest
from firebase_admin import firestore

from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
    IdempotencyState,
)


NOW = datetime(2026, 12, 10, 12, 0, tzinfo=timezone.utc)


class Snapshot:
    def __init__(self, data):
        self._data = data
        self.exists = data is not None

    def to_dict(self):
        return self._data


class Ref:
    def __init__(self, db, key):
        self.db = db
        self.key = key

    def get(self, transaction=None):
        return Snapshot(self.db.documents.get(self.key))


class Collection:
    def __init__(self, db, name):
        self.db = db
        self.name = name

    def document(self, key):
        return Ref(self.db, (self.name, key))


class Transaction:
    def __init__(self, db):
        self.db = db

    def set(self, ref, value):
        self.db.documents[ref.key] = dict(value)

    def update(self, ref, value):
        self.db.documents[ref.key].update(value)


class FakeFirestore:
    def __init__(self):
        self.documents = {}

    def collection(self, name):
        return Collection(self, name)

    def transaction(self):
        return Transaction(self)


@pytest.fixture(autouse=True)
def use_fake_transaction_runner(monkeypatch):
    monkeypatch.setattr(firestore, "transactional", lambda callback: callback)


def test_idempotency_replays_same_payload_and_rejects_changed_payload():
    store = FirestoreIdempotencyStore(FakeFirestore(), "test-pepper")
    payload = {"verificationCode": "123456", "newPassword": "secret-password"}
    args = {"scope": "auth.password-reset", "principal": "uid-1", "key": "key-1", "payload": payload}

    state, replay = store.begin(**args, now=NOW)
    assert state is IdempotencyState.STARTED and replay is None

    store.complete(**args, response={"accepted": True}, now=NOW)
    assert store.begin(**args, now=NOW) == (IdempotencyState.REPLAY, {"accepted": True})
    assert store.begin(**{**args, "payload": {**payload, "newPassword": "other-password"}}, now=NOW)[0] is IdempotencyState.PAYLOAD_MISMATCH


def test_idempotency_record_does_not_store_key_or_password():
    db = FakeFirestore()
    store = FirestoreIdempotencyStore(db, "test-pepper")
    store.begin(
        scope="auth.password-reset",
        principal="person@example.test",
        key="raw-idempotency-key",
        payload={"newPassword": "secret-password"},
        now=NOW,
    )
    document = next(iter(db.documents.values()))
    assert "raw-idempotency-key" not in repr(document)
    assert "secret-password" not in repr(document)
    raw_digest = hashlib.sha256(
        json.dumps({"newPassword": "secret-password"}, sort_keys=True, separators=(",", ":")).encode()
    ).hexdigest()
    assert raw_digest not in repr(document)


def test_payload_fingerprint_is_keyed_by_the_idempotency_pepper():
    payload = {"newPassword": "guessable-password"}
    first = FirestoreIdempotencyStore(FakeFirestore(), "pepper-one").payload_hash(payload)
    second = FirestoreIdempotencyStore(FakeFirestore(), "pepper-two").payload_hash(payload)

    assert first != second


def test_idempotency_expiry_allows_a_new_reservation_after_24_hours():
    store = FirestoreIdempotencyStore(FakeFirestore(), "test-pepper")
    args = {"scope": "auth.register", "principal": "uid-1", "key": "key-1", "payload": {"role": "customer"}}
    store.begin(**args, now=NOW)
    assert store.begin(**args, now=datetime(2026, 12, 11, 12, 0, tzinfo=timezone.utc))[0] is IdempotencyState.STARTED
