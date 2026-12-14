"""Device registration use cases and direct post-commit push dispatch.

``NotificationService.notify_business_event`` is the application capability the
owning business domains call after their Firestore transaction has committed.
It performs one direct best-effort FCM attempt per active recipient device,
records the technical outcome, deactivates invalid tokens, and never raises,
retries, queues, or schedules work that could affect the committed business
operation.
"""

from __future__ import annotations

import logging
from dataclasses import dataclass
from datetime import datetime, timezone
from uuid import uuid4

from alkhedma_backend.modules.notifications.events import (
    build_push_payload,
    is_approved_event_type,
)
from alkhedma_backend.modules.notifications.firestore_devices import (
    DeviceOwnedByAnotherAccount,
    DeviceRegistrationNotFound,
)
from alkhedma_backend.modules.notifications.validation import (
    validate_device_id,
    validate_device_registration,
)


class NotificationDeviceConflict(Exception):
    """The installation is active for another account."""


class NotificationDeviceNotFound(Exception):
    """The caller has no registration for this installation."""


@dataclass(frozen=True)
class NotificationSendOutcome:
    notification_id: str
    device_id: str
    status: str
    failure_category: str | None = None
    invalid_token: bool = False


class NotificationService:
    def __init__(self, devices, send_log, sender, clock=None, logger=None) -> None:
        self._devices = devices
        self._send_log = send_log
        self._sender = sender
        self._clock = clock or (lambda: datetime.now(timezone.utc))
        self._logger = logger or logging.getLogger(__name__)

    def register_device(self, account_id: str, device_id: str, body: object) -> dict:
        validated_device_id = validate_device_id(device_id)
        registration = validate_device_registration(body)
        try:
            return self._devices.register(
                account_id,
                validated_device_id,
                registration["fcmToken"],
                now=self._clock(),
            )
        except DeviceOwnedByAnotherAccount:
            raise NotificationDeviceConflict() from None

    def deactivate_device(self, account_id: str, device_id: str) -> dict:
        validated_device_id = validate_device_id(device_id)
        try:
            return self._devices.deactivate(account_id, validated_device_id, now=self._clock())
        except DeviceRegistrationNotFound:
            raise NotificationDeviceNotFound() from None

    def notify_business_event(
        self,
        event_type: str,
        booking_id: str,
        recipient_account_id: str,
    ) -> list[NotificationSendOutcome]:
        """Attempt direct best-effort push delivery after the business commit."""
        if not is_approved_event_type(event_type):
            self._logger.warning("notification_event_rejected")
            return []
        notification_id = str(uuid4())
        payload = build_push_payload(event_type, booking_id, notification_id)
        try:
            devices = self._devices.list_active(recipient_account_id)
        except Exception:
            self._logger.warning("notification_recipient_devices_unavailable")
            return []

        outcomes: list[NotificationSendOutcome] = []
        for device in devices:
            outcome = self._attempt_device_push(
                device=device,
                notification_id=notification_id,
                event_type=event_type,
                booking_id=booking_id,
                recipient_account_id=recipient_account_id,
                payload=payload,
            )
            outcomes.append(outcome)
        return outcomes

    def _attempt_device_push(
        self,
        *,
        device: dict,
        notification_id: str,
        event_type: str,
        booking_id: str,
        recipient_account_id: str,
        payload: dict[str, str],
    ) -> NotificationSendOutcome:
        device_id = device["deviceId"]
        log_id = None
        try:
            log_id = self._send_log.record_attempt(
                notification_id=notification_id,
                event_type=event_type,
                booking_id=booking_id,
                recipient_account_id=recipient_account_id,
                device_id=device_id,
                attempted_at=self._clock(),
            )
        except Exception:
            self._logger.warning("notification_send_log_write_failed")

        try:
            result = self._sender.send(device["fcmToken"], payload)
        except Exception:
            result = None

        if result is not None and result.sent:
            self._mark_sent(log_id, result.provider_message_id)
            return NotificationSendOutcome(
                notification_id=notification_id,
                device_id=device_id,
                status="Sent",
            )

        failure_category = result.failure_category if result is not None else "providerFailure"
        invalid_token = bool(result is not None and result.invalid_token)
        self._mark_failed(log_id, failure_category)
        if invalid_token:
            self._deactivate_invalid_device(recipient_account_id, device_id)
        return NotificationSendOutcome(
            notification_id=notification_id,
            device_id=device_id,
            status="Failed",
            failure_category=failure_category,
            invalid_token=invalid_token,
        )

    def _mark_sent(self, log_id: str | None, provider_message_id: str | None) -> None:
        if log_id is None:
            return
        try:
            self._send_log.mark_sent(log_id, provider_message_id, completed_at=self._clock())
        except Exception:
            self._logger.warning("notification_send_log_write_failed")

    def _mark_failed(self, log_id: str | None, failure_category: str) -> None:
        if log_id is None:
            return
        try:
            self._send_log.mark_failed(log_id, failure_category, completed_at=self._clock())
        except Exception:
            self._logger.warning("notification_send_log_write_failed")

    def _deactivate_invalid_device(self, account_id: str, device_id: str) -> None:
        try:
            self._devices.deactivate(account_id, device_id, now=self._clock())
        except Exception:
            self._logger.warning("notification_invalid_token_deactivation_failed")
