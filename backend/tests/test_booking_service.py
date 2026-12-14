import pytest

from alkhedma_backend.application.booking import (
    BookingForbidden,
    BookingMutationResult,
    BookingService,
    BookingUnauthenticated,
)


class IdentityProvider:
    def __init__(self, claims=None):
        self.claims = {"uid": "firebase-uid-1"} if claims is None else claims

    def verify_id_token(self, token):
        return self.claims


class BookingRepository:
    def __init__(self, principal):
        self.principal = principal
        self.resolved_uid = None
        self.create_call = None
        self.get_call = None
        self.schedule_call = None
        self.lifecycle_call = None

    def resolve_identity(self, firebase_uid):
        self.resolved_uid = firebase_uid
        return self.principal

    def create_booking(self, **kwargs):
        self.create_call = kwargs
        return {"bookingId": "booking-1"}

    def get_booking(self, **kwargs):
        self.get_call = kwargs
        return {"bookingId": kwargs["booking_id"]}

    def list_schedule(self, **kwargs):
        self.schedule_call = kwargs
        return [], {"nextCursor": None, "hasMore": False}

    def list_clarifications(self, **kwargs):
        self.clarifications_call = kwargs
        return [], {"nextCursor": None, "hasMore": False}

    def mutate_booking(self, **kwargs):
        self.lifecycle_call = kwargs
        return {"bookingId": kwargs["booking_id"]}


def test_booking_create_uses_verified_uid_and_customer_role():
    repository = BookingRepository({"accountId": "customer-1", "role": "customer"})
    service = BookingService(IdentityProvider(), repository)
    payload = {"providerId": "provider-1"}

    result = service.create(token="verified-token", key="key-1", payload=payload)

    assert result == {"bookingId": "booking-1"}
    assert repository.resolved_uid == "firebase-uid-1"
    assert repository.create_call["firebase_uid"] == "firebase-uid-1"
    assert repository.create_call["principal"] == {"accountId": "customer-1", "role": "customer"}


def test_provider_role_cannot_create_a_customer_booking():
    repository = BookingRepository({"accountId": "provider-1", "role": "provider"})
    service = BookingService(IdentityProvider(), repository)

    with pytest.raises(BookingForbidden):
        service.create(token="verified-token", key="key-1", payload={})

    assert repository.create_call is None


def test_schedule_read_requires_provider_role():
    customer_repository = BookingRepository({"accountId": "customer-1", "role": "customer"})
    customer_service = BookingService(IdentityProvider(), customer_repository)
    with pytest.raises(BookingForbidden):
        customer_service.list_schedule(token="verified-token", month="2026-12", limit=20, cursor=None)
    assert customer_repository.schedule_call is None

    provider_repository = BookingRepository({"accountId": "provider-1", "role": "provider"})
    provider_service = BookingService(IdentityProvider(), provider_repository)
    result = provider_service.list_schedule(
        token="verified-token", month="2026-12", limit=20, cursor=None
    )

    assert result == ([], {"nextCursor": None, "hasMore": False})
    assert provider_repository.schedule_call["principal"]["accountId"] == "provider-1"


@pytest.mark.parametrize("claims", [{}, {"uid": ""}, {"uid": None}])
def test_booking_operations_reject_tokens_without_a_firebase_uid(claims):
    service = BookingService(IdentityProvider(claims), BookingRepository({"accountId": "x", "role": "customer"}))

    with pytest.raises(BookingUnauthenticated):
        service.get(token="verified-token", booking_id="booking-1")


def test_lifecycle_commands_use_verified_identity_and_clarification_reads_use_account_scope():
    repository = BookingRepository({"accountId": "customer-1", "role": "customer"})
    service = BookingService(IdentityProvider(), repository)
    command = {"expectedVersion": 3, "text": "It leaks beneath the sink.", "mediaAssetIds": []}

    result = service.mutate(
        token="verified-token", operation="clarification_respond", booking_id="booking-1",
        clarification_id="clarification-1", key="key-1", payload=command,
    )
    listed = service.list_clarifications(
        token="verified-token", booking_id="booking-1", limit=10, cursor=None
    )

    assert result == {"bookingId": "booking-1"}
    assert repository.lifecycle_call["firebase_uid"] == "firebase-uid-1"
    assert repository.lifecycle_call["principal"] == {"accountId": "customer-1", "role": "customer"}
    assert repository.lifecycle_call["clarification_id"] == "clarification-1"
    assert repository.clarifications_call["account_id"] == "customer-1"
    assert listed == ([], {"nextCursor": None, "hasMore": False})


def test_lifecycle_notification_dispatch_happens_after_commit_and_hides_internal_context():
    repository = BookingRepository({"accountId": "customer-1", "role": "customer"})
    repository.committed = False

    def commit_mutation(**kwargs):
        repository.lifecycle_call = kwargs
        repository.committed = True
        return BookingMutationResult(
            {"bookingId": "booking-1", "status": "pending", "version": 3},
            {"eventType": "clarificationResponded", "recipientAccountId": "provider-1"},
        )

    repository.mutate_booking = commit_mutation

    class RecordingNotifications:
        def __init__(self):
            self.calls = []

        def notify_business_event(self, event_type, booking_id, recipient_account_id):
            assert repository.committed
            self.calls.append((event_type, booking_id, recipient_account_id))

    notifications = RecordingNotifications()
    service = BookingService(IdentityProvider(), repository, notifications)

    result = service.mutate(
        token="verified-token",
        operation="clarification_respond",
        booking_id="booking-1",
        clarification_id="clarification-1",
        key="key-1",
        payload={"expectedVersion": 2, "text": "Fixed.", "mediaAssetIds": []},
    )

    assert result == {"bookingId": "booking-1", "status": "pending", "version": 3}
    assert notifications.calls == [
        ("clarificationResponded", "booking-1", "provider-1")
    ]


def test_lifecycle_notification_failure_does_not_fail_the_committed_command():
    repository = BookingRepository({"accountId": "customer-1", "role": "customer"})
    repository.mutate_booking = lambda **kwargs: BookingMutationResult(
        {"bookingId": "booking-1", "status": "cancelled", "version": 4},
        {"eventType": "bookingCancelled", "recipientAccountId": "provider-1"},
    )

    class FailingNotifications:
        def notify_business_event(self, *args):
            raise RuntimeError("FCM unavailable")

    service = BookingService(IdentityProvider(), repository, FailingNotifications())

    result = service.mutate(
        token="verified-token",
        operation="cancel",
        booking_id="booking-1",
        clarification_id=None,
        key="key-2",
        payload={"expectedVersion": 3, "reasonCode": "other"},
    )

    assert result == {"bookingId": "booking-1", "status": "cancelled", "version": 4}
