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

    def transaction(self, *, max_attempts=5):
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


def test_idempotency_lookup_classifies_in_progress_replay_mismatch_and_expiry():
    store = FirestoreIdempotencyStore(FakeFirestore(), "test-pepper")
    args = {
        "scope": "media.uploadSession",
        "principal": "uid-1",
        "key": "media-key",
        "payload": {"purpose": "bookingRequest"},
    }

    assert store.lookup(**args, now=NOW) == (IdempotencyState.STARTED, None)
    store.begin(**args, now=NOW)
    assert store.lookup(**args, now=NOW) == (IdempotencyState.IN_PROGRESS, None)
    assert store.lookup(
        **{**args, "payload": {"purpose": "providerProfilePicture"}}, now=NOW
    ) == (IdempotencyState.PAYLOAD_MISMATCH, None)
    store.complete(**args, response={"mediaAssetId": "asset-1"}, now=NOW)
    assert store.lookup(**args, now=NOW) == (
        IdempotencyState.REPLAY,
        {"mediaAssetId": "asset-1"},
    )
    assert store.lookup(
        **args, now=datetime(2026, 12, 11, 12, 0, tzinfo=timezone.utc)
    ) == (IdempotencyState.STARTED, None)


def test_atomic_operation_and_idempotency_response_commit_together_and_replay_once():
    db = FakeFirestore()
    store = FirestoreIdempotencyStore(db, "test-pepper")
    args = {
        "scope": "booking.create",
        "principal": "uid-1",
        "key": "key-1",
        "payload": {"providerId": "provider-1"},
    }
    booking_ref = db.collection("bookings").document("booking-1")
    calls = []

    def create(tx):
        calls.append(1)
        tx.set(booking_ref, {"status": "Pending"})
        return {"bookingId": "booking-1"}

    state, response = store.run_atomically(**args, operation=create, now=NOW)
    assert (state, response) == (IdempotencyState.STARTED, {"bookingId": "booking-1"})
    assert db.documents[booking_ref.key] == {"status": "Pending"}

    state, replay = store.run_atomically(
        **args, operation=lambda tx: pytest.fail("replay must not run the business mutation"), now=NOW
    )
    assert (state, replay) == (IdempotencyState.REPLAY, {"bookingId": "booking-1"})
    assert calls == [1]

    changed = {**args, "payload": {"providerId": "another-provider"}}
    state, replay = store.run_atomically(
        **changed, operation=lambda tx: pytest.fail("payload mismatch must not run the mutation"), now=NOW
    )
    assert state is IdempotencyState.PAYLOAD_MISMATCH
    assert replay is None
