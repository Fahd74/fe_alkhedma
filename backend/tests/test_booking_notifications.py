import pytest

from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState
from alkhedma_backend.modules.booking.firestore_booking import (
    FirestoreBookingRepository,
    _booking_notification_context,
)


@pytest.mark.parametrize(
    ("operation", "actor", "event_type", "recipient"),
    [
        ("clarification_create", "provider-1", "clarificationRequested", "customer-1"),
        ("clarification_respond", "customer-1", "clarificationResponded", "provider-1"),
        ("reject", "provider-1", "bookingRejected", "customer-1"),
        ("cancel", "customer-1", "bookingCancelled", "provider-1"),
        ("cancel", "provider-1", "bookingCancelled", "customer-1"),
        (
            "status_transition",
            "provider-1",
            "bookingExecutionStatusChanged",
            "customer-1",
        ),
    ],
)
def test_booking_lifecycle_notification_targets_the_other_participant(
    operation, actor, event_type, recipient
):
    context = _booking_notification_context(
        operation=operation,
        booking={"customerAccountId": "customer-1", "providerAccountId": "provider-1"},
        actor_account_id=actor,
    )

    assert context == {"eventType": event_type, "recipientAccountId": recipient}


@pytest.mark.parametrize(
    ("state", "expected_context"),
    [
        (
            IdempotencyState.STARTED,
            {"eventType": "bookingCancelled", "recipientAccountId": "provider-1"},
        ),
        (IdempotencyState.REPLAY, None),
    ],
)
def test_mutation_only_returns_notification_context_for_a_new_commit(state, expected_context):
    context = {"eventType": "bookingCancelled", "recipientAccountId": "provider-1"}

    class Idempotency:
        def run_atomically(self, **kwargs):
            return state, {"apiResponse": {"bookingId": "booking-1"}, "notificationContext": context}

    repository = object.__new__(FirestoreBookingRepository)
    repository._idempotency = Idempotency()

    result = repository.mutate_booking(
        firebase_uid="firebase-uid-1",
        principal={"accountId": "customer-1", "role": "customer"},
        operation="cancel",
        booking_id="booking-1",
        clarification_id=None,
        key="idempotency-key",
        payload={"expectedVersion": 1, "reasonCode": "other"},
    )

    assert result == {"bookingId": "booking-1"}
    assert result.notification_context == expected_context
