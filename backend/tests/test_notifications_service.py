"""Post-commit push dispatch: recipients, failure isolation, invalid tokens."""

from datetime import datetime, timezone

import pytest

from alkhedma_backend.application.notifications import (
    NotificationDeviceConflict,
    NotificationDeviceNotFound,
    NotificationService,
)
from alkhedma_backend.infrastructure.fcm import PushSendResult
from alkhedma_backend.modules.notifications.events import (
    APPROVED_EVENT_TYPES,
    EXCLUDED_CHAT_EVENT_TYPES,
    build_push_payload,
)
from alkhedma_backend.modules.notifications.firestore_devices import (
    FirestoreDeviceRegistrationStore,
)
from alkhedma_backend.modules.notifications.firestore_send_log import (
    FirestoreNotificationSendLogStore,
)
from fake_firestore import FakeFirestore, install_transactional_fake


NOW = datetime(2026, 12, 14, 12, 0, tzinfo=timezone.utc)
CLOCK = lambda: NOW


class FakeSender:
    def __init__(self, results=None, error=None):
        self.calls = []
        self._results = list(results or [])
        self._error = error

    def send(self, token, payload):
        self.calls.append({"token": token, "payload": dict(payload)})
        if self._error is not None:
            raise self._error
        if self._results:
            return self._results.pop(0)
        return PushSendResult(sent=True, provider_message_id="message-id")


class RecordingDevices:
    def __init__(self, devices=None):
        self.devices = list(devices or [])
        self.deactivated = []
        self.registered = []

    def list_active(self, account_id):
        return list(self.devices)

    def register(self, account_id, device_id, fcm_token, now=None):
        self.registered.append((account_id, device_id, fcm_token))
        return {"deviceId": device_id, "active": True}

    def deactivate(self, account_id, device_id, now=None):
        self.deactivated.append((account_id, device_id))
        return {"deviceId": device_id, "active": False}


class RecordingSendLog:
    def __init__(self, fail=False):
        self.records = []
        self.updates = []
        self.fail = fail

    def record_attempt(self, **kwargs):
        if self.fail:
            raise RuntimeError("log unavailable")
        self.records.append(kwargs)
        return f"log-{len(self.records)}"

    def mark_sent(self, log_id, provider_message_id, completed_at=None):
        self.updates.append((log_id, "Sent", provider_message_id))

    def mark_failed(self, log_id, failure_category, completed_at=None):
        self.updates.append((log_id, "Failed", failure_category))


def build_service(devices, sender, send_log=None):
    return NotificationService(
        devices,
        send_log or RecordingSendLog(),
        sender,
        clock=CLOCK,
    )


def test_every_active_recipient_device_is_attempted_with_the_minimal_payload():
    devices = RecordingDevices([
        {"deviceId": "install-one", "fcmToken": "token-one"},
        {"deviceId": "install-two", "fcmToken": "token-two"},
    ])
    sender = FakeSender()
    service = build_service(devices, sender)

    outcomes = service.notify_business_event("bookingRequested", "booking-1", "provider-1")

    assert [call["token"] for call in sender.calls] == ["token-one", "token-two"]
    payload = sender.calls[0]["payload"]
    assert set(payload) == {"eventType", "bookingId", "notificationId"}
    assert payload["eventType"] == "bookingRequested"
    assert payload["bookingId"] == "booking-1"
    assert payload["notificationId"] == outcomes[0].notification_id
    assert {outcome.status for outcome in outcomes} == {"Sent"}
    assert {outcome.device_id for outcome in outcomes} == {"install-one", "install-two"}


def test_failed_send_is_logged_and_does_not_raise_or_retry():
    devices = RecordingDevices([{"deviceId": "install-one", "fcmToken": "token-one"}])
    sender = FakeSender(results=[PushSendResult(sent=False, failure_category="providerFailure")])
    send_log = RecordingSendLog()
    service = build_service(devices, sender, send_log)

    outcomes = service.notify_business_event("offerSubmitted", "booking-1", "provider-1")

    assert len(sender.calls) == 1
    assert outcomes[0].status == "Failed"
    assert outcomes[0].failure_category == "providerFailure"
    assert outcomes[0].invalid_token is False
    assert send_log.updates == [("log-1", "Failed", "providerFailure")]
    assert devices.deactivated == []


def test_invalid_token_is_deactivated_immediately_and_logged_as_failed():
    devices = RecordingDevices([{"deviceId": "install-one", "fcmToken": "stale-token"}])
    sender = FakeSender(results=[
        PushSendResult(sent=False, invalid_token=True, failure_category="invalidToken"),
    ])
    send_log = RecordingSendLog()
    service = build_service(devices, sender, send_log)

    outcomes = service.notify_business_event("bookingAccepted", "booking-1", "customer-1")

    assert outcomes[0].status == "Failed"
    assert outcomes[0].failure_category == "invalidToken"
    assert outcomes[0].invalid_token is True
    assert devices.deactivated == [("customer-1", "install-one")]
    assert send_log.updates == [("log-1", "Failed", "invalidToken")]


def test_unexpected_sender_exception_is_isolated_per_device():
    devices = RecordingDevices([{"deviceId": "install-one", "fcmToken": "token-one"}])
    service = build_service(devices, FakeSender(error=RuntimeError("boom")))

    outcomes = service.notify_business_event("clarificationRequested", "booking-1", "provider-1")

    assert outcomes[0].status == "Failed"
    assert outcomes[0].failure_category == "providerFailure"


def test_send_log_write_failure_does_not_prevent_the_push_attempt():
    devices = RecordingDevices([{"deviceId": "install-one", "fcmToken": "token-one"}])
    sender = FakeSender()
    service = build_service(devices, sender, RecordingSendLog(fail=True))

    outcomes = service.notify_business_event("appointmentProposed", "booking-1", "provider-1")

    assert len(sender.calls) == 1
    assert outcomes[0].status == "Sent"


@pytest.mark.parametrize("event_type", ["chatMessage", "chatMessageSent", "reminder", "", None])
def test_unapproved_event_types_are_rejected_without_any_send(event_type):
    devices = RecordingDevices([{"deviceId": "install-one", "fcmToken": "token-one"}])
    sender = FakeSender()
    service = build_service(devices, sender)

    outcomes = service.notify_business_event(event_type, "booking-1", "provider-1")

    assert outcomes == []
    assert sender.calls == []


def test_recipient_without_devices_produces_no_attempt_and_no_log():
    sender = FakeSender()
    send_log = RecordingSendLog()
    service = build_service(RecordingDevices([]), sender, send_log)

    assert service.notify_business_event("bookingCancelled", "booking-1", "provider-1") == []
    assert sender.calls == []
    assert send_log.records == []


def test_every_approved_event_family_builds_the_approved_payload():
    expected = {
        "bookingRequested",
        "offerSubmitted",
        "offerResponded",
        "clarificationRequested",
        "clarificationResponded",
        "appointmentProposed",
        "appointmentResponded",
        "bookingAccepted",
        "bookingRejected",
        "bookingCancelled",
        "bookingExecutionStatusChanged",
    }
    assert set(APPROVED_EVENT_TYPES) == expected
    assert not (APPROVED_EVENT_TYPES & EXCLUDED_CHAT_EVENT_TYPES)
    for event_type in APPROVED_EVENT_TYPES:
        payload = build_push_payload(event_type, "booking-1", "notification-1")
        assert set(payload) == {"eventType", "bookingId", "notificationId"}


def test_committed_business_state_survives_a_total_push_failure(monkeypatch):
    install_transactional_fake(monkeypatch)
    db = FakeFirestore({
        ("bookings", "booking-1"): {"bookingId": "booking-1", "status": "pending"},
        ("deviceRegistrations", "install-one"): {
            "deviceRegistrationId": "install-one",
            "deviceId": "install-one",
            "accountId": "provider-1",
            "fcmToken": "stale-token",
            "active": True,
            "createdAt": NOW,
            "updatedAt": NOW,
        },
    })
    sender = FakeSender(results=[
        PushSendResult(sent=False, invalid_token=True, failure_category="invalidToken"),
    ])
    service = NotificationService(
        FirestoreDeviceRegistrationStore(db),
        FirestoreNotificationSendLogStore(db),
        sender,
        clock=CLOCK,
    )

    outcomes = service.notify_business_event("bookingRequested", "booking-1", "provider-1")

    assert outcomes[0].status == "Failed"
    assert db.documents[("bookings", "booking-1")] == {"bookingId": "booking-1", "status": "pending"}
    assert db.documents[("deviceRegistrations", "install-one")]["active"] is False
    logs = [value for key, value in db.documents.items() if key[0] == "notificationSendLogs"]
    assert len(logs) == 1
    assert logs[0]["status"] == "Failed"
    assert logs[0]["failureCategory"] == "invalidToken"
    assert logs[0]["retentionExpiresAt"] == datetime(2027, 1, 13, 12, 0, tzinfo=timezone.utc)


def test_device_store_records_attempt_status_and_deactivation_in_firestore(monkeypatch):
    install_transactional_fake(monkeypatch)
    db = FakeFirestore()
    devices = FirestoreDeviceRegistrationStore(db)
    send_log = FirestoreNotificationSendLogStore(db)
    service = NotificationService(devices, send_log, FakeSender(), clock=CLOCK)

    service.register_device("customer-1", "install-one", {"fcmToken": "token-one"})
    device = db.documents[("deviceRegistrations", "install-one")]
    assert device["active"] is True
    assert device["createdAt"] == NOW

    service.notify_business_event("bookingRequested", "booking-1", "customer-1")
    log = next(value for key, value in db.documents.items() if key[0] == "notificationSendLogs")
    assert log["status"] == "Sent"
    assert log["attemptedAt"] == NOW
    assert log["completedAt"] == NOW


def test_live_device_conflict_and_missing_deactivation_are_reported(monkeypatch):
    install_transactional_fake(monkeypatch)
    db = FakeFirestore()
    devices = FirestoreDeviceRegistrationStore(db)
    service = NotificationService(devices, RecordingSendLog(), FakeSender(), clock=CLOCK)

    service.register_device("customer-1", "install-one", {"fcmToken": "token-one"})

    with pytest.raises(NotificationDeviceConflict):
        service.register_device("customer-2", "install-one", {"fcmToken": "token-two"})

    with pytest.raises(NotificationDeviceNotFound):
        service.deactivate_device("customer-2", "install-one")
