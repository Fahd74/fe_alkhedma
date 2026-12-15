"""Technical FCM send-attempt log (not a notification-event Domain history).

Architecture v1.0.1 fixes the technical record and the 30-day retention but
leaves the physical collection name to confirm; ``notificationSendLogs`` is the
working collection name for this implementation. No queue, outbox or cleanup
worker is involved: records are written directly after the business commit and
carry a retention boundary that can later back a Firestore TTL policy.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
from uuid import uuid4


class FirestoreNotificationSendLogStore:
    COLLECTION = "notificationSendLogs"
    RETENTION = timedelta(days=30)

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
                "retentionExpiresAt": timestamp + self.RETENTION,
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
