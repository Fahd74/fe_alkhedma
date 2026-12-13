from datetime import datetime, timezone

import pytest
from firebase_admin import firestore

from alkhedma_backend.modules.authentication.firestore_registration import (
    FirestoreRegistrationStore,
)
from alkhedma_backend.modules.authentication.errors import AccountAlreadyExists


NOW = datetime(2026, 12, 12, 12, 0, tzinfo=timezone.utc)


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
    def __init__(self, db, key):
        self.db = db
        self.key = key

    def get(self, transaction=None):
        return Snapshot(self.db.documents.get(self.key))


class Collection:
    def __init__(self, db, name):
        self.db = db
        self.name = name

    def document(self, document_id):
        return Ref(self.db, (self.name, document_id))


class Transaction:
    def __init__(self, db):
        self.db = db

    def create(self, ref, data):
        if ref.key in self.db.documents:
            raise RuntimeError("document already exists")
        self.db.documents[ref.key] = dict(data)


class FakeFirestore:
    def __init__(self):
        self.documents = {}

    def collection(self, name):
        return Collection(self, name)

    def transaction(self):
        return Transaction(self)


def test_customer_account_and_profile_are_created_together_after_service_verifies_otp():
    db = FakeFirestore()
    store = FirestoreRegistrationStore(db)
    address = {
        "governorateId": "gov-cairo", "cityArea": "Nasr City",
        "street": "Example", "buildingNumber": "12",
    }

    account = store.create_account(
        firebase_uid="firebase-uid", email="customer@example.test",
        full_name="Mona Hassan", role="customer", phone_number="01000000000",
        default_address=address, now=NOW,
    )

    account_doc = db.documents[("userAccounts", account["accountId"])]
    mapping = db.documents[("firebaseUidMappings", "firebase-uid")]
    profile = db.documents[("customerProfiles", account["accountId"])]
    assert account["status"] == "active"
    assert account_doc["firebaseUid"] == "firebase-uid"
    assert account_doc["phoneNumber"] == "01000000000"
    assert mapping["accountId"] == account["accountId"]
    assert profile["defaultAddress"] == address
    assert not any(collection == "providerProfiles" for collection, _ in db.documents)


def test_provider_registration_creates_only_provider_profile_and_omits_phone_when_absent():
    db = FakeFirestore()
    store = FirestoreRegistrationStore(db)

    account = store.create_account(
        firebase_uid="provider-uid", email="provider@example.test",
        full_name="Provider One", role="provider", now=NOW,
    )

    assert "phoneNumber" not in db.documents[("userAccounts", account["accountId"])]
    assert db.documents[("providerProfiles", account["accountId"])] == {}
    assert not any(collection == "customerProfiles" for collection, _ in db.documents)


def test_same_identity_and_payload_can_recover_after_a_committed_account_write():
    db = FakeFirestore()
    store = FirestoreRegistrationStore(db)
    args = {
        "firebase_uid": "firebase-uid", "email": "customer@example.test",
        "full_name": "Mona Hassan", "role": "customer",
        "default_address": {
            "governorateId": "gov-cairo", "cityArea": "Nasr City",
            "street": "Example", "buildingNumber": "12",
        },
        "now": NOW,
    }

    first = store.create_account(**args)
    second = store.create_account(**args)

    assert second == first
    assert len([key for key in db.documents if key[0] == "userAccounts"]) == 1


def test_existing_identity_cannot_be_rebound_to_a_different_role():
    store = FirestoreRegistrationStore(FakeFirestore())
    store.create_account(
        firebase_uid="firebase-uid", email="person@example.test",
        full_name="Person", role="provider", now=NOW,
    )

    with pytest.raises(AccountAlreadyExists):
        store.create_account(
            firebase_uid="firebase-uid", email="person@example.test",
            full_name="Person", role="customer",
            default_address={"governorateId": "g", "cityArea": "a", "street": "s", "buildingNumber": "1"},
            now=NOW,
        )
