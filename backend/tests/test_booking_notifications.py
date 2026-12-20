import pytest

from alkhedma_backend.application.booking import BookingMutationResult, BookingService
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState
from alkhedma_backend.modules.booking.firestore_booking import (
    FirestoreBookingRepository,
    _booking_notification_context,
    _booking_notification_contexts,
)


@pytest.mark.parametrize(
    ("operation", "actor", "event_type", "recipient"),
    [
        ("create", "customer-1", "bookingRequested", "provider-1"),
        ("offer_create", "provider-1", "offerSubmitted", "customer-1"),
        ("offer_accept", "customer-1", "offerResponded", "provider-1"),
        ("offer_reject", "provider-1", "offerResponded", "customer-1"),
        ("appointment_create", "provider-1", "appointmentProposed", "customer-1"),
        ("appointment_accept", "customer-1", "appointmentResponded", "provider-1"),
        ("appointment_decline", "provider-1", "appointmentResponded", "customer-1"),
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


def test_negotiation_acceptance_emits_both_response_and_booking_accepted():
    contexts = _booking_notification_contexts(
        operation="appointment_accept",
        booking={"customerAccountId": "customer-1", "providerAccountId": "provider-1"},
        actor_account_id="provider-1",
        accepted_now=True,
    )

    assert contexts == [
        {"eventType": "appointmentResponded", "recipientAccountId": "customer-1"},
        {"eventType": "bookingAccepted", "recipientAccountId": "customer-1"},
    ]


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


@pytest.mark.parametrize("state", [IdempotencyState.STARTED, IdempotencyState.REPLAY])
def test_create_and_negotiate_suppress_notifications_on_replay(state):
    create_context = {"eventType": "bookingRequested", "recipientAccountId": "provider-1"}
    negotiate_contexts = [
        {"eventType": "offerResponded", "recipientAccountId": "customer-1"},
        {"eventType": "bookingAccepted", "recipientAccountId": "customer-1"},
    ]

    class CreateIdempotency:
        def run_atomically(self, **kwargs):
            return state, {
                "apiResponse": {"bookingId": "booking-1"},
                "notificationContext": create_context,
            }

    class NegotiateIdempotency:
        def run_atomically(self, **kwargs):
            return state, {
                "apiResponse": {"bookingId": "booking-1", "status": "accepted"},
                "notificationContext": negotiate_contexts[0],
                "notificationContexts": negotiate_contexts,
            }

    repo = object.__new__(FirestoreBookingRepository)
    repo._idempotency = CreateIdempotency()
    from datetime import datetime, timezone

    created = repo.create_booking(
        firebase_uid="uid-1",
        principal={"accountId": "customer-1", "role": "customer"},
        key="key-1",
        payload={"requestedAppointmentAt": datetime(2026, 12, 25, 10, 0, tzinfo=timezone.utc)},
    )
    assert created.notification_context == (
        create_context if state is IdempotencyState.STARTED else None
    )

    repo._idempotency = NegotiateIdempotency()
    negotiated = repo.negotiate(
        firebase_uid="uid-1",
        principal={"accountId": "provider-1", "role": "provider"},
        operation="offer_accept",
        booking_id="booking-1",
        record_id="offer-1",
        key="key-2",
        payload={"expectedVersion": 1},
    )
    assert negotiated.notification_contexts == (
        negotiate_contexts if state is IdempotencyState.STARTED else []
    )


def test_booking_service_dispatches_create_and_negotiate_and_swallows_push_errors():
    sent = []

    class FakeIdentity:
        def verify_id_token(self, token):
            return {"uid": "uid-1"}

    class FakeRepo:
        def resolve_identity(self, uid):
            return {"accountId": "customer-1", "role": "customer"}

        def create_booking(self, **kwargs):
            return BookingMutationResult(
                {"bookingId": "b-1"},
                {"eventType": "bookingRequested", "recipientAccountId": "provider-1"},
            )

        def negotiate(self, **kwargs):
            return BookingMutationResult(
                {"bookingId": "b-1", "status": "accepted"},
                notification_contexts=[
                    {"eventType": "offerResponded", "recipientAccountId": "provider-1"},
                    {"eventType": "bookingAccepted", "recipientAccountId": "provider-1"},
                ],
            )

    class FlakyNotifier:
        def notify_business_event(self, event_type, booking_id, recipient_id):
            sent.append((event_type, booking_id, recipient_id))
            if event_type == "offerResponded":
                raise RuntimeError("fcm down")

    service = BookingService(FakeIdentity(), FakeRepo(), notification_service=FlakyNotifier())
    assert service.create(token="t", key="k1", payload={}) == {"bookingId": "b-1"}
    assert service.negotiate(
        token="t", operation="offer_accept", booking_id="b-1", record_id="o-1", key="k2", payload={}
    ) == {"bookingId": "b-1", "status": "accepted"}
    assert sent == [
        ("bookingRequested", "b-1", "provider-1"),
        ("offerResponded", "b-1", "provider-1"),
        ("bookingAccepted", "b-1", "provider-1"),
    ]
