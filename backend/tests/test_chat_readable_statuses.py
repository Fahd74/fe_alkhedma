"""Chat readable-status contract without the Firestore Emulator."""

from datetime import datetime, timezone
from unittest.mock import Mock

import pytest

from alkhedma_backend.application.chat import ChatConflict
from alkhedma_backend.modules.chat.firestore_chat import (
    READABLE_STATUSES,
    WRITABLE_STATUSES,
    FirestoreChatRepository,
)
from fake_firestore import FakeFirestore


class _Idempotency:
    def derive_key(self, purpose: str) -> bytes:
        return b"test-cursor-key"

    def run_atomically(self, **kwargs):
        return None, kwargs["operation"](None)


def _repository(status: str) -> FirestoreChatRepository:
    db = FakeFirestore(
        {
            ("bookings", "booking-1"): {
                "bookingId": "booking-1",
                "customerAccountId": "customer-1",
                "providerAccountId": "provider-1",
                "participantAccountIds": ["customer-1", "provider-1"],
                "status": status,
            },
            # Existing history remains readable in terminal Booking states.
            ("bookingChats", "booking-1"): {"bookingId": "booking-1"},
        }
    )
    return FirestoreChatRepository(db, _Idempotency())


def test_readable_statuses_include_rejected_but_writes_do_not():
    assert WRITABLE_STATUSES == ("Accepted", "On The Way", "In Progress")
    assert READABLE_STATUSES == (
        "Accepted",
        "On The Way",
        "In Progress",
        "Completed",
        "Cancelled",
        "Rejected",
    )
    assert "Rejected" not in WRITABLE_STATUSES


@pytest.mark.parametrize("status", ["Pending", "Clarification"])
def test_list_messages_conflicts_when_chat_never_opened(status):
    with pytest.raises(ChatConflict) as blocked:
        _repository(status).list_messages(
            account_id="customer-1", booking_id="booking-1", limit=20, cursor=None
        )
    assert blocked.value.code == "STATE_CONFLICT"


@pytest.mark.parametrize(
    ("account_id", "role", "firebase_uid"),
    [
        ("customer-1", "customer", "customer-uid"),
        ("provider-1", "provider", "provider-uid"),
    ],
)
def test_rejected_booking_allows_participant_to_read_existing_history(
    account_id, role, firebase_uid
):
    booking_snapshot = Mock(exists=True)
    booking_snapshot.to_dict.return_value = {
        "customerAccountId": "customer-1",
        "providerAccountId": "provider-1",
        "participantAccountIds": ["customer-1", "provider-1"],
        "status": "Rejected",
    }
    booking_ref = Mock()
    booking_ref.get.return_value = booking_snapshot

    message_snapshot = Mock(id="message-1")
    message_snapshot.to_dict.return_value = {
        "messageId": "message-1",
        "senderRole": "provider",
        "text": "الموعد لم يعد متاحًا",
        "createdAt": datetime(2026, 12, 20, tzinfo=timezone.utc),
    }
    message_collection = Mock()
    message_collection.order_by.return_value.order_by.return_value.limit.return_value.stream.return_value = [
        message_snapshot
    ]

    chat_ref = Mock()
    chat_ref.get.return_value.exists = True
    chat_ref.collection.return_value = message_collection
    bookings = Mock()
    bookings.document.return_value = booking_ref
    chats = Mock()
    chats.document.return_value = chat_ref
    db = Mock()
    db.collection.side_effect = lambda name: {"bookings": bookings, "bookingChats": chats}[name]

    data, pagination = FirestoreChatRepository(db, _Idempotency()).list_messages(
        account_id=account_id, booking_id="booking-1", limit=20, cursor=None
    )

    assert [message["messageId"] for message in data] == ["message-1"]
    assert pagination == {"nextCursor": None, "hasMore": False}

    with pytest.raises(ChatConflict) as blocked_send:
        FirestoreChatRepository(db, _Idempotency()).send_message(
            firebase_uid=firebase_uid,
            account_id=account_id,
            role=role,
            booking_id="booking-1",
            key="message-key",
            payload={"text": "لا يمكن الإرسال بعد الرفض"},
        )
    assert blocked_send.value.code == "STATE_CONFLICT"
