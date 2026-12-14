"""Optional Firestore Emulator verification of the provider transaction boundary."""

import os
import uuid

import pytest
import firebase_admin
from firebase_admin import credentials, firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend.application.provider_management import ProviderManagementService
from alkhedma_backend.modules.provider_management.firestore_store import FirestoreProviderManagementStore


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="Set FIRESTORE_EMULATOR_HOST to run Firestore transaction integration checks",
)


class _AnonymousEmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


def test_provider_replacements_and_discovery_projection_are_atomic_in_emulator():
    project_id = os.environ.get("GOOGLE_CLOUD_PROJECT", "alkhedma-test")
    app = firebase_admin.initialize_app(
        credential=_AnonymousEmulatorCredential(),
        options={"projectId": project_id}, name=f"provider-test-{uuid.uuid4().hex}"
    )
    db = firestore.client(app=app)
    account_id = f"provider-test-{uuid.uuid4().hex}"
    booking_id = f"booking-test-{uuid.uuid4().hex}"
    account_ref = db.collection("userAccounts").document(account_id)
    profile_ref = db.collection("providerProfiles").document(account_id)
    booking_ref = db.collection("bookings").document(booking_id)
    store = FirestoreProviderManagementStore(db)
    service = ProviderManagementService(store)

    account_ref.set({
        "accountId": account_id,
        "firebaseUid": f"uid-{uuid.uuid4().hex}",
        "role": "provider",
        "status": "active",
        "fullName": "Emulator Provider",
    })
    profile_ref.set({})
    booking = {
        "bookingId": booking_id,
        "providerAccountId": account_id,
        "providerServiceSnapshot": {"startingPriceSnapshot": 35000},
        "serviceAppointmentAt": "2026-12-20T10:00:00Z",
    }
    booking_ref.set(booking)

    try:
        service.replace_service(account_id, {
            "serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000,
        })
        service.replace_coverage(account_id, {"governorateIds": ["gov-cairo", "gov-giza"]})
        assert not list(db.collection("providerDiscoveryEntries").where("providerId", "==", account_id).stream())
        service.replace_schedule(account_id, {"workingDays": [
            {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]},
            {"weekday": 3, "periods": [{"startTime": "09:00", "endTime": "17:00"}]},
        ]})
        entries = list(db.collection("providerDiscoveryEntries").where("providerId", "==", account_id).stream())
        assert len(entries) == 2
        schedule = db.collection("providerWorkingSchedules").document(account_id).get().to_dict()
        assert schedule["workingDays"] == [1, 3]
        assert schedule["workingPeriods"] == [{"startTime": "09:00", "endTime": "17:00"}]

        service.replace_coverage(account_id, {"governorateIds": ["gov-giza"]})
        assert len(list(db.collection("providerDiscoveryEntries").where("providerId", "==", account_id).stream())) == 1
        assert booking_ref.get().to_dict() == booking
    finally:
        for collection in (
            "providerDiscoveryEntries",
            "providerCoverages",
        ):
            for snapshot in db.collection(collection).where(
                "providerId" if collection == "providerDiscoveryEntries" else "providerAccountId",
                "==",
                account_id,
            ).stream():
                snapshot.reference.delete()
        for collection in (
            "providerServices", "providerWorkingSchedules", "providerProfiles", "userAccounts", "bookings",
        ):
            document_id = booking_id if collection == "bookings" else account_id
            db.collection(collection).document(document_id).delete()
        firebase_admin.delete_app(app)
