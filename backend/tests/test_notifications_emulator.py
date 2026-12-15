"""Optional Firestore Emulator verification of the Notifications persistence boundary."""

import os
import uuid
from datetime import timedelta

import pytest
import firebase_admin
from firebase_admin import credentials, firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend.modules.notifications.firestore_devices import (
    DeviceOwnedByAnotherAccount,
    DeviceRegistrationNotFound,
    FirestoreDeviceRegistrationStore,
)
from alkhedma_backend.modules.notifications.firestore_send_log import (
    FirestoreNotificationSendLogStore,
)


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="Set FIRESTORE_EMULATOR_HOST to run Firestore Notifications integration checks",
)


class _AnonymousEmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


def _client():
    project_id = os.environ.get("GOOGLE_CLOUD_PROJECT", "alkhedma-test")
    app = firebase_admin.initialize_app(
        credential=_AnonymousEmulatorCredential(),
        options={"projectId": project_id},
        name=f"notifications-test-{uuid.uuid4().hex}",
    )
    return app, firestore.client(app=app)


def test_device_registration_lifecycle_and_ownership_are_atomic_in_emulator():
    app, db = _client()
    store = FirestoreDeviceRegistrationStore(db)
    device_id = f"device-test-{uuid.uuid4().hex}"
    account_id = f"account-test-{uuid.uuid4().hex}"
    other_account_id = f"account-test-{uuid.uuid4().hex}"
    document = db.collection(FirestoreDeviceRegistrationStore.COLLECTION).document(device_id)

    try:
        registered = store.register(account_id, device_id, "token-initial")
        assert registered == {"deviceId": device_id, "active": True}
        record = document.get().to_dict()
        assert record["deviceRegistrationId"] == device_id
        assert record["accountId"] == account_id
        assert record["fcmToken"] == "token-initial"
        assert record["active"] is True
        assert record["createdAt"] == record["updatedAt"]
        assert len(list(db.collection(FirestoreDeviceRegistrationStore.COLLECTION)
                        .where("accountId", "==", account_id).get())) == 1

        store.register(account_id, device_id, "token-refreshed")
        refreshed = document.get().to_dict()
        assert refreshed["fcmToken"] == "token-refreshed"
        assert refreshed["createdAt"] == record["createdAt"]
        assert store.list_active(account_id) == [
            {"deviceId": device_id, "fcmToken": "token-refreshed"}
        ]

        with pytest.raises(DeviceOwnedByAnotherAccount):
            store.register(other_account_id, device_id, "token-other-account")
        assert document.get().to_dict()["accountId"] == account_id

        deactivated = store.deactivate(account_id, device_id)
        assert deactivated == {"deviceId": device_id, "active": False}
        assert document.get().to_dict()["active"] is False
        assert store.list_active(account_id) == []

        with pytest.raises(DeviceRegistrationNotFound):
            store.deactivate(other_account_id, device_id)

        store.register(other_account_id, device_id, "token-reactivated")
        reactivated = document.get().to_dict()
        assert reactivated["accountId"] == other_account_id
        assert reactivated["active"] is True
        assert reactivated["fcmToken"] == "token-reactivated"
        assert store.list_active(account_id) == []
        assert store.list_active(other_account_id) == [
            {"deviceId": device_id, "fcmToken": "token-reactivated"}
        ]
    finally:
        document.delete()
        firebase_admin.delete_app(app)


def test_send_log_records_attempted_sent_and_failed_with_retention_in_emulator():
    app, db = _client()
    store = FirestoreNotificationSendLogStore(db)
    device_id = f"device-test-{uuid.uuid4().hex}"
    recipient = f"account-test-{uuid.uuid4().hex}"

    try:
        sent_id = store.record_attempt(
            notification_id=f"notification-{uuid.uuid4().hex}",
            event_type="bookingRequested",
            booking_id=f"booking-{uuid.uuid4().hex}",
            recipient_account_id=recipient,
            device_id=device_id,
        )
        sent = db.collection(FirestoreNotificationSendLogStore.COLLECTION).document(sent_id).get()
        data = sent.to_dict()
        assert data["notificationLogId"] == sent_id
        assert data["status"] == "Attempted"
        assert data["completedAt"] is None
        assert data["failureCategory"] is None
        assert data["providerMessageId"] is None
        assert data["retentionExpiresAt"] - data["attemptedAt"] == timedelta(days=30)

        store.mark_sent(sent_id, "provider-message-1")
        sent = db.collection(FirestoreNotificationSendLogStore.COLLECTION).document(sent_id).get().to_dict()
        assert sent["status"] == "Sent"
        assert sent["providerMessageId"] == "provider-message-1"
        assert sent["completedAt"] is not None

        failed_id = store.record_attempt(
            notification_id=f"notification-{uuid.uuid4().hex}",
            event_type="bookingAccepted",
            booking_id=f"booking-{uuid.uuid4().hex}",
            recipient_account_id=recipient,
            device_id=device_id,
        )
        store.mark_failed(failed_id, "invalidToken")
        failed = db.collection(FirestoreNotificationSendLogStore.COLLECTION).document(failed_id).get().to_dict()
        assert failed["status"] == "Failed"
        assert failed["failureCategory"] == "invalidToken"
        assert failed["completedAt"] is not None
        assert failed["providerMessageId"] is None
    finally:
        for snapshot in db.collection(FirestoreNotificationSendLogStore.COLLECTION).where(
            "recipientAccountId", "==", recipient
        ).stream():
            snapshot.reference.delete()
        firebase_admin.delete_app(app)
