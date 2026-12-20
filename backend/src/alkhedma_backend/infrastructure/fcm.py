"""Backend-only Firebase Cloud Messaging adapter.

Only trusted Backend code uses this adapter with server credentials. Business
modules depend on the application-level notification capability instead of this
provider-specific SDK surface. Sends are direct, single-attempt, and classify
failures for safe logging; nothing here retries or schedules work.
"""

from __future__ import annotations

from dataclasses import dataclass

from firebase_admin import messaging

from alkhedma_backend.infrastructure.firebase import get_firebase_app


_DEFAULT_TITLE = "تحديث الحجز"
_DEFAULT_BODY = "لديك تحديث جديد على أحد حجوزاتك."
_GENERIC_NOTIFICATION_BODIES = {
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


# Shared Android notification channel for booking updates. The same ID is the
# manifest default channel (com.google.firebase.messaging
# .default_notification_channel_id), so background display works before the
# Flutter side creates the channel with its Arabic name/importance; creating
# a channel with this ID later only updates its presentation.
ANDROID_CHANNEL_ID = "booking_updates"


def _build_generic_notification(payload: dict[str, str]) -> messaging.Notification:
    """Return a short Arabic notification with zero private booking details."""
    body = _GENERIC_NOTIFICATION_BODIES.get(payload.get("eventType", ""), _DEFAULT_BODY)
    return messaging.Notification(title=_DEFAULT_TITLE, body=body)


@dataclass(frozen=True)
class PushSendResult:
    sent: bool
    invalid_token: bool = False
    failure_category: str | None = None
    provider_message_id: str | None = None


class FcmPushSender:
    def __init__(self, project_id: str | None = None) -> None:
        self._project_id = project_id

    def send(self, token: str, payload: dict[str, str]) -> PushSendResult:
        try:
            app = get_firebase_app(self._project_id)
            # ``token`` is kept for the declared firebase-admin 6-7 SDK range
            # and serializes as the standard FCM v1 "token" field.
            message = messaging.Message(
                notification=_build_generic_notification(payload),
                data=dict(payload),
                token=token,
                android=messaging.AndroidConfig(
                    priority="high",
                    notification=messaging.AndroidNotification(
                        channel_id=ANDROID_CHANNEL_ID,
                        default_sound=True,
                    ),
                ),
                # iOS alert push, delivered immediately with the default
                # sound. No aps alert/badge is set here: FCM fills the alert
                # from the generic top-level notification, and no badge count
                # is known server-side.
                apns=messaging.APNSConfig(
                    headers={"apns-priority": "10", "apns-push-type": "alert"},
                    payload=messaging.APNSPayload(
                        aps=messaging.Aps(sound="default")
                    ),
                ),
            )
            message_id = messaging.send(message, app=app)
        except messaging.UnregisteredError:
            return PushSendResult(sent=False, invalid_token=True, failure_category="invalidToken")
        except messaging.SenderIdMismatchError:
            return PushSendResult(sent=False, invalid_token=True, failure_category="senderMismatch")
        except messaging.QuotaExceededError:
            return PushSendResult(sent=False, failure_category="quotaExceeded")
        except messaging.ThirdPartyAuthError:
            return PushSendResult(sent=False, failure_category="authError")
        except Exception:
            return PushSendResult(sent=False, failure_category="providerFailure")
        return PushSendResult(sent=True, provider_message_id=message_id)
