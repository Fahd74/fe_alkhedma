"""FCM adapter: minimal data payload and safe provider-failure classification."""

import pytest
from firebase_admin import messaging

from alkhedma_backend import infrastructure
from alkhedma_backend.infrastructure.fcm import FcmPushSender
from alkhedma_backend.modules.notifications.events import APPROVED_EVENT_TYPES

# Exact generic Arabic body per approved event type. Parametrising from
# APPROVED_EVENT_TYPES means a newly approved event type fails here until it
# gets its own body, instead of silently falling back to the default text.
EXPECTED_BODIES = {
    "bookingRequested": "لديك طلب حجز جديد.",
    "offerSubmitted": "تم إرسال عرض سعر جديد.",
    "offerResponded": "تم الرد على عرض السعر.",
    "clarificationRequested": "تم طلب توضيح بخصوص حجز.",
    "clarificationResponded": "تم الرد على طلب التوضيح.",
    "appointmentProposed": "تم اقتراح موعد جديد.",
    "appointmentResponded": "تم الرد على الموعد المقترح.",
    "bookingAccepted": "تم قبول الحجز.",
    "bookingRejected": "تم رفض الحجز.",
    "bookingCancelled": "تم إلغاء الحجز.",
    "bookingExecutionStatusChanged": "تم تحديث حالة تنفيذ الحجز.",
}

PAYLOAD = {"eventType": "bookingRequested", "bookingId": "booking-1", "notificationId": "notification-1"}


def _sender(monkeypatch, send):
    monkeypatch.setattr(infrastructure.fcm, "get_firebase_app", lambda project_id=None: object())
    monkeypatch.setattr(infrastructure.fcm.messaging, "send", send)
    return FcmPushSender("alkhedma-test")


def test_successful_send_returns_provider_message_id(monkeypatch):
    sent_messages = []

    def send(message, app=None):
        sent_messages.append(message)
        return "projects/alkhedma-test/messages/1"

    result = _sender(monkeypatch, send).send("device-token", PAYLOAD)

    assert result.sent is True
    assert result.provider_message_id == "projects/alkhedma-test/messages/1"
    message = sent_messages[0]
    assert message.data == PAYLOAD
    assert message.notification is not None
    assert message.notification.title == "تحديث الحجز"
    assert message.notification.body == "لديك طلب حجز جديد."
    assert "booking-1" not in message.notification.body
    assert "notification-1" not in message.notification.body
    assert message.android.priority == "high"


@pytest.mark.parametrize("event_type", sorted(APPROVED_EVENT_TYPES))
def test_every_approved_event_type_gets_its_generic_arabic_notification(monkeypatch, event_type):
    sent_messages = []

    def send(message, app=None):
        sent_messages.append(message)
        return "projects/alkhedma-test/messages/3"

    payload = {
        "eventType": event_type,
        "bookingId": "booking-secret",
        "notificationId": "notification-secret",
    }
    result = _sender(monkeypatch, send).send("device-token", payload)

    assert result.sent is True
    message = sent_messages[0]
    # The data payload shape is unchanged for the Flutter tap router.
    assert message.data == payload
    assert message.notification is not None
    assert message.notification.title == "تحديث الحجز"
    assert message.notification.body == EXPECTED_BODIES[event_type]
    assert "booking-secret" not in message.notification.body
    assert "notification-secret" not in message.notification.body
    # Android: high priority on the shared booking-updates channel (also the
    # manifest default channel), default sound, no private text.
    assert message.android.priority == "high"
    assert message.android.notification is not None
    assert message.android.notification.channel_id == "booking_updates"
    assert message.android.notification.default_sound is True
    # iOS: alert push at immediate priority with the default sound; FCM fills
    # the aps alert from the top-level notification above.
    assert message.apns is not None
    assert message.apns.headers == {"apns-priority": "10", "apns-push-type": "alert"}
    assert message.apns.payload.aps.sound == "default"
    assert message.apns.payload.aps.badge is None


def test_unknown_event_type_falls_back_to_generic_arabic_notification(monkeypatch):
    sent_messages = []

    def send(message, app=None):
        sent_messages.append(message)
        return "projects/alkhedma-test/messages/2"

    payload = {"eventType": "unexpectedEvent", "bookingId": "booking-secret", "notificationId": "notif-2"}
    result = _sender(monkeypatch, send).send("device-token", payload)

    assert result.sent is True
    message = sent_messages[0]
    assert message.notification is not None
    assert message.notification.title == "تحديث الحجز"
    assert message.notification.body == "لديك تحديث جديد على أحد حجوزاتك."
    assert "booking-secret" not in message.notification.body


def test_unregistered_and_sender_mismatch_tokens_are_classified_as_invalid(monkeypatch):
    def unregistered(message, app=None):
        raise messaging.UnregisteredError("Requested entity was not found")

    unregistered_result = _sender(monkeypatch, unregistered).send("device-token", PAYLOAD)
    assert unregistered_result.sent is False
    assert unregistered_result.invalid_token is True
    assert unregistered_result.failure_category == "invalidToken"

    def sender_mismatch(message, app=None):
        raise messaging.SenderIdMismatchError("Sender ID mismatch")

    mismatch_result = _sender(monkeypatch, sender_mismatch).send("device-token", PAYLOAD)
    assert mismatch_result.invalid_token is True
    assert mismatch_result.failure_category == "senderMismatch"


def test_other_provider_failures_are_classified_without_raising(monkeypatch):
    cases = {
        messaging.QuotaExceededError: "quotaExceeded",
        messaging.ThirdPartyAuthError: "authError",
        RuntimeError: "providerFailure",
    }
    for exception_type, expected_category in cases.items():
        def send(message, app=None, exception_type=exception_type):
            raise exception_type("provider failure")

        result = _sender(monkeypatch, send).send("device-token", PAYLOAD)
        assert result.sent is False
        assert result.invalid_token is False
        assert result.failure_category == expected_category


def test_missing_fcm_configuration_is_a_provider_failure(monkeypatch):
    def unavailable(project_id=None):
        raise RuntimeError("credentials unavailable")

    monkeypatch.setattr(infrastructure.fcm, "get_firebase_app", unavailable)
    result = FcmPushSender("alkhedma-test").send("device-token", PAYLOAD)

    assert result.sent is False
    assert result.failure_category == "providerFailure"
