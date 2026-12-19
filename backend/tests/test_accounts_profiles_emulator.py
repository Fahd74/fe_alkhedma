"""Firestore Emulator verification for account-to-Discovery transaction writes."""

from __future__ import annotations

import os
import uuid

import firebase_admin
import pytest
from firebase_admin import credentials, firestore
from google.auth.credentials import AnonymousCredentials
from google.cloud.firestore_v1 import FieldFilter

from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    DiscoveryProjectionLimitExceeded,
    FirestoreAccountProfileStore,
)
from alkhedma_backend.modules.discovery.projection import (
    MAX_PROVIDER_DISCOVERY_ENTRIES,
    PROJECTIONS,
)


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="Set FIRESTORE_EMULATOR_HOST to run account transaction integration checks",
)


class _AnonymousEmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


def _seed_provider(db, account_id: str, projection_count: int) -> None:
    db.collection("userAccounts").document(account_id).set({
        "accountId": account_id,
        "firebaseUid": f"uid-{account_id}",
        "fullName": "Before Update",
        "email": "provider@example.test",
        "role": "provider",
        "status": "active",
        "createdAt": firestore.SERVER_TIMESTAMP,
        "updatedAt": firestore.SERVER_TIMESTAMP,
    })
    db.collection("providerProfiles").document(account_id).set({})
    for index in range(projection_count):
        db.collection(PROJECTIONS).document(f"{account_id}_gov-{index}").set({
            "providerId": account_id,
            "governorateId": f"gov-{index}",
            "serviceCategoryId": "cat-plumbing",
            "providerName": "Before Update",
            "nameSearchPrefixes": ["b"],
            "startingPricePiastres": 30000,
            "averageRating": 4.5,
            "reviewCount": 2,
            "hasReviews": True,
        })


def _projection_snapshots(db, account_id: str):
    return list(db.collection(PROJECTIONS).where(
        filter=FieldFilter("providerId", "==", account_id)
    ).stream())


def _create_emulator_app():
    project_id = os.environ.get("GOOGLE_CLOUD_PROJECT", "alkhedma-test")
    return firebase_admin.initialize_app(
        credential=_AnonymousEmulatorCredential(),
        options={"projectId": project_id},
        name=f"account-test-{uuid.uuid4().hex}",
    )


def _delete_provider_data(db, account_id: str) -> None:
    for snapshot in _projection_snapshots(db, account_id):
        snapshot.reference.delete()
    db.collection("providerProfiles").document(account_id).delete()
    db.collection("userAccounts").document(account_id).delete()


def test_provider_profile_update_commits_all_27_projection_writes_atomically():
    app = _create_emulator_app()
    db = firestore.client(app=app)
    account_id = f"provider-{uuid.uuid4().hex}"
    _seed_provider(db, account_id, MAX_PROVIDER_DISCOVERY_ENTRIES)

    try:
        FirestoreAccountProfileStore(db).patch_account(account_id, {"fullName": "After"})

        assert db.collection("userAccounts").document(account_id).get().to_dict()["fullName"] == "After"
        entries = _projection_snapshots(db, account_id)
        assert len(entries) == MAX_PROVIDER_DISCOVERY_ENTRIES
        assert all(entry.to_dict()["providerName"] == "After" for entry in entries)
        assert all(
            entry.to_dict()["nameSearchPrefixes"] == ["a", "af", "aft", "afte", "after"]
            for entry in entries
        )
        assert all(entry.to_dict()["averageRating"] == 4.5 for entry in entries)
    finally:
        _delete_provider_data(db, account_id)
        firebase_admin.delete_app(app)


def test_provider_profile_update_fails_without_partial_writes_above_projection_bound():
    app = _create_emulator_app()
    db = firestore.client(app=app)
    account_id = f"provider-{uuid.uuid4().hex}"
    _seed_provider(db, account_id, MAX_PROVIDER_DISCOVERY_ENTRIES + 1)

    try:
        with pytest.raises(DiscoveryProjectionLimitExceeded):
            FirestoreAccountProfileStore(db).patch_account(account_id, {"fullName": "After Update"})

        assert db.collection("userAccounts").document(account_id).get().to_dict()["fullName"] == "Before Update"
        entries = _projection_snapshots(db, account_id)
        assert len(entries) == MAX_PROVIDER_DISCOVERY_ENTRIES + 1
        assert all(entry.to_dict()["providerName"] == "Before Update" for entry in entries)
    finally:
        _delete_provider_data(db, account_id)
        firebase_admin.delete_app(app)
