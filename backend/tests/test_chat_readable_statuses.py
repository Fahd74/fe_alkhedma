"""Chat readable-status contract without the Firestore Emulator.

Decision (20 Dec 2026): no Chat at all after Rejected. Rejection happens
before acceptance and the BookingChat root is created atomically on
acceptance, so a Rejected Booking has no legitimate messages to read.
"""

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
            # Even a stray chat root must not make a Rejected Booking readable.
            ("bookingChats", "booking-1"): {"bookingId": "booking-1"},
        }
    )
    return FirestoreChatRepository(db, _Idempotency())


def test_readable_statuses_are_exactly_the_post_acceptance_states():
    assert WRITABLE_STATUSES == ("Accepted", "On The Way", "In Progress")
    assert READABLE_STATUSES == (
        "Accepted",
        "On The Way",
        "In Progress",
        "Completed",
        "Cancelled",
    )
    assert "Rejected" not in READABLE_STATUSES


@pytest.mark.parametrize("status", ["Pending", "Clarification", "Rejected"])
def test_list_messages_conflicts_when_chat_never_opened(status):
    with pytest.raises(ChatConflict) as blocked:
        _repository(status).list_messages(
            account_id="customer-1", booking_id="booking-1", limit=20, cursor=None
        )
    assert blocked.value.code == "STATE_CONFLICT"
