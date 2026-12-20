"""Provider setup through Flask, persisted to the local Firestore Emulator."""

import os
import uuid
from copy import deepcopy
from datetime import datetime, timezone

import firebase_admin
import pytest
from firebase_admin import credentials, firestore
from google.auth.credentials import AnonymousCredentials
from google.cloud.firestore_v1.base_query import FieldFilter

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService
from alkhedma_backend.application.discovery import DiscoveryService
from alkhedma_backend.application.provider_management import ProviderManagementService
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import FirestoreAccountProfileStore
from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.firestore_store import FirestoreDiscoveryStore
from alkhedma_backend.modules.identity_access.service import Caller
from alkhedma_backend.modules.provider_management.firestore_store import FirestoreProviderManagementStore
from alkhedma_backend.reference_data import load_reference_catalogue


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="A local Firestore Emulator is required",
)


class _EmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


class _TestIdentity:
    def __init__(self, provider_id):
        self.provider_id = provider_id

    def resolve(self, token):
        if token == "provider-test":
            return Caller(self.provider_id, "provider", "active", "provider-test")
        return Caller("customer-test", "customer", "active", "customer-test")


class _TestPicture:
    def assert_usable(self, account_id, asset_id, role):
        assert asset_id == "picture-test"


def test_setup_search_edit_and_existing_booking_snapshot():
    unique = uuid.uuid4().hex
    provider_id = f"int-prov-{unique}"
    booking_id = f"int-prov-booking-{unique}"
    name = f"TestProvider{unique}"
    renamed = f"RenamedProvider{unique}"
    firebase_app = firebase_admin.initialize_app(
        credential=_EmulatorCredential(),
        options={"projectId": "demo-alkhedma"},
        name=f"provider-integration-{unique}",
    )
    db = firestore.client(app=firebase_app)
    account_ref = db.collection("userAccounts").document(provider_id)
    profile_ref = db.collection("providerProfiles").document(provider_id)
    booking_ref = db.collection("bookings").document(booking_id)
    booking = {
        "providerAccountId": provider_id,
        "providerServiceSnapshot": {
            "serviceCategoryId": "cat-plumbing",
            "startingPriceSnapshot": 35000,
        },
        "serviceAppointmentAt": "2026-12-20T10:00:00Z",
    }

    try:
        account_ref.set({
            "accountId": provider_id,
            "firebaseUid": unique,
            "role": "provider",
            "status": "active",
            "fullName": name,
            "email": "provider@example.test",
            "createdAt": datetime.now(timezone.utc),
            "updatedAt": datetime.now(timezone.utc),
        })
        profile_ref.set({})
        booking_ref.set(booking)
        accounts = AccountProfileService(FirestoreAccountProfileStore(db), _TestPicture())
        providers = ProviderManagementService(FirestoreProviderManagementStore(db))
        codec = DiscoveryCursorCodec(b"local-integration-test-cursor-key")
        discovery = DiscoveryService(
            FirestoreDiscoveryStore(db, codec),
            load_reference_catalogue(),
            accounts,
            providers,
            codec,
        )

        class TestConfig:
            APP_ENV = "test"
            LOG_LEVEL = "CRITICAL"
            SECRET_KEY = "test-only"
            IDENTITY_ACCESS_SERVICE = _TestIdentity(provider_id)
            ACCOUNT_PROFILE_SERVICE = accounts
            PROVIDER_MANAGEMENT_SERVICE = providers
            DISCOVERY_SERVICE = discovery
            NOTIFICATION_SERVICE = object()

        client = create_app(TestConfig).test_client()
        provider_headers = {"Authorization": "Bearer provider-test"}
        customer_headers = {"Authorization": "Bearer customer-test"}

        def search(governorate, query):
            response = client.get(
                "/api/v1/discovery/providers",
                query_string={"governorateId": governorate, "name": query},
                headers=customer_headers,
            )
            assert response.status_code == 200
            return response.get_json()["data"]

        def replace(path, payload, expected=200):
            response = client.put(path, json=payload, headers=provider_headers)
            assert response.status_code == expected
            return response

        assert search("gov-cairo", name) == []
        replace("/api/v1/provider-services/me", {
            "serviceCategoryId": "cat-plumbing", "startingPricePiastres": 29999,
        }, expected=422)
        replace("/api/v1/provider-services/me", {
            "serviceCategoryId": "cat-plumbing", "startingPricePiastres": 35000,
        })
        replace("/api/v1/provider-coverage/me", {"governorateIds": ["gov-cairo"]})
        assert search("gov-cairo", name) == []
        replace("/api/v1/provider-schedule/me", {"workingDays": []}, expected=422)
        assert search("gov-cairo", name) == []
        replace("/api/v1/provider-schedule/me", {"workingDays": [
            {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]},
        ]})
        cards = search("gov-cairo", name)
        assert len(cards) == 1
        assert cards[0]["providerId"] == provider_id
        assert cards[0]["startingPricePiastres"] == 35000
        details = client.get(f"/api/v1/discovery/providers/{provider_id}", headers=customer_headers)
        assert details.status_code == 200
        assert details.get_json()["data"]["workingDays"][0]["weekday"] == 1

        response = client.patch("/api/v1/accounts/me", json={
            "fullName": renamed, "profilePictureMediaAssetId": "picture-test",
        }, headers=provider_headers)
        assert response.status_code == 200
        replace("/api/v1/provider-services/me", {
            "serviceCategoryId": "cat-electrical", "startingPricePiastres": 50000,
        })
        replace("/api/v1/provider-coverage/me", {"governorateIds": ["gov-giza"]})
        replace("/api/v1/provider-schedule/me", {"workingDays": [
            {"weekday": 2, "periods": [{"startTime": "10:00", "endTime": "15:00"}]},
        ]})
        assert search("gov-cairo", name) == []
        updated = search("gov-giza", renamed)
        assert len(updated) == 1
        assert updated[0]["providerName"] == renamed
        assert updated[0]["profilePictureMediaAssetId"] == "picture-test"
        assert updated[0]["startingPricePiastres"] == 50000
        assert updated[0]["serviceCategory"]["id"] == "cat-electrical"
        assert booking_ref.get().to_dict() == deepcopy(booking)
    finally:
        for collection, field in (
            ("providerDiscoveryEntries", "providerId"),
            ("providerCoverages", "providerAccountId"),
        ):
            query = db.collection(collection).where(
                filter=FieldFilter(field, "==", provider_id)
            )
            for snapshot in query.stream():
                snapshot.reference.delete()
        for collection in ("providerServices", "providerWorkingSchedules"):
            db.collection(collection).document(provider_id).delete()
        booking_ref.delete()
        profile_ref.delete()
        account_ref.delete()
        firebase_admin.delete_app(firebase_app)
