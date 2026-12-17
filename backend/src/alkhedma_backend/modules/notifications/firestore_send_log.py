"""Technical FCM send-attempt log (not a notification-event Domain history).

Records use the approved ``notificationSendLogs`` collection and are written
directly after the business commit. No fixed retention, TTL, cleanup worker,
queue or outbox is defined for these technical records.
"""

from __future__ import annotations

from datetime import datetime, timezone
from uuid import uuid4


class FirestoreNotificationSendLogStore:
    COLLECTION = "notificationSendLogs"

    def __init__(self, db) -> None:
        self._db = db

    def _document(self, log_id: str):
        return self._db.collection(self.COLLECTION).document(log_id)

    def record_attempt(
        self,
        *,
        notification_id: str,
        event_type: str,
        booking_id: str,
        recipient_account_id: str,
        device_id: str,
        attempted_at: datetime | None = None,
    ) -> str:
        timestamp = attempted_at or datetime.now(timezone.utc)
        log_id = uuid4().hex
        self._document(log_id).set(
            {
                "notificationLogId": log_id,
                "notificationId": notification_id,
                "eventType": event_type,
                "bookingId": booking_id,
                "recipientAccountId": recipient_account_id,
                "deviceId": device_id,
                "status": "Attempted",
                "attemptedAt": timestamp,
                "completedAt": None,
                "failureCategory": None,
                "providerMessageId": None,
            }
        )
        return log_id

    def mark_sent(
        self,
        log_id: str,
        provider_message_id: str | None,
        completed_at: datetime | None = None,
    ) -> None:
        self._document(log_id).update(
            {
                "status": "Sent",
                "completedAt": completed_at or datetime.now(timezone.utc),
                "providerMessageId": provider_message_id,
            }
        )

    def mark_failed(
        self,
        log_id: str,
        failure_category: str,
        completed_at: datetime | None = None,
    ) -> None:
        self._document(log_id).update(
            {
                "status": "Failed",
                "completedAt": completed_at or datetime.now(timezone.utc),
                "failureCategory": failure_category,
            }
        )
