"""Approved business-event families and the minimal push payload.

The event names below are derived only from the approved SRS v2.1 notification
scope (Section 9.2, FR-NOTIF-002/003): new booking requests, price offers and
responses, clarification requests and responses, appointment proposals and
responses, acceptance/rejection/cancellation, and execution-status changes.

Regular Booking Chat messages never produce a push notification (FR-NOTIF-004),
so they are an explicit non-event here rather than an approved event type.
"""

from __future__ import annotations

APPROVED_EVENT_TYPES = frozenset(
    {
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
)

EXCLUDED_CHAT_EVENT_TYPES = frozenset({"chatMessage", "chatMessageSent"})


def is_approved_event_type(value: object) -> bool:
    return isinstance(value, str) and value in APPROVED_EVENT_TYPES


def build_push_payload(event_type: str, booking_id: str, notification_id: str) -> dict[str, str]:
    """Return the approved minimal payload: event type, BookingId, notification ID."""
    return {
        "eventType": event_type,
        "bookingId": booking_id,
        "notificationId": notification_id,
    }
