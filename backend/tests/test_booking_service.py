import pytest

from alkhedma_backend.application.booking import (
    BookingForbidden,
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
