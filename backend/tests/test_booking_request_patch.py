"""Tests for PATCH /api/v1/bookings/{bookingId}/request (D-02 / FR-BOOK-008 / BR-06)."""

from datetime import datetime, timedelta, timezone

import pytest

from alkhedma_backend import create_app
from alkhedma_backend.application.booking import (
    BookingConflict,
    BookingForbidden,
    BookingValidationError,
    validate_booking_request_patch,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState
from alkhedma_backend.modules.booking.firestore_booking import FirestoreBookingRepository


NOW = datetime(2026, 12, 20, 10, 0, tzinfo=timezone.utc)


def test_validate_booking_request_patch_accepts_partial_updates_and_rejects_invalid():
    future = (NOW + timedelta(days=2)).replace(second=0, microsecond=0)
    parsed = validate_booking_request_patch(
        {
            "expectedVersion": 1,
            "problemDescription": "  Updated description  ",
            "requestedAppointmentAt": future.isoformat().replace("+00:00", "Z"),
            "initialOffer": {"amountPiastres": 35000, "note": "Bring tools"},
            "mediaAssetIds": ["media-1"],
        },
        now=NOW,
    )
    assert parsed["problemDescription"] == "Updated description"
    assert parsed["requestedAppointmentAt"] == future
    assert parsed["initialOffer"] == {"amountPiastres": 35000, "note": "Bring tools"}

    for bad in (
        {"expectedVersion": 1},  # no editable fields
        {"problemDescription": "Missing version"},
        {"expectedVersion": 1, "extra": True},
        {"expectedVersion": 1, "problemDescription": "   "},
        {"expectedVersion": 1, "mediaAssetIds": ["m1", "m2"]},
        {"expectedVersion": 1, "initialOffer": {"amountPiastres": 1000}},
        {"expectedVersion": 1, "requestedAppointmentAt": NOW.isoformat().replace("+00:00", "Z")},
    ):
        with pytest.raises(BookingValidationError):
            validate_booking_request_patch(bad, now=NOW)


class _Snap:
    def __init__(self, data, doc_id="doc"):
        self._data = data
        self.exists = data is not None
        self.id = doc_id

    def to_dict(self):
        return self._data


class _DocRef:
    def __init__(self, store, key, subcollections=None):
        self._store = store
        self._key = key
        self._subcollections = subcollections or {}

    def get(self, transaction=None):
        return _Snap(self._store.get(self._key), self._key[1])

    def collection(self, name):
        return _SubCol(self._subcollections.get(name, []))


class _SubCol:
    def __init__(self, items):
        self._items = items

    def where(self, *, filter):
        return self

    def limit(self, n):
        return self

    def stream(self, transaction=None):
        return self._items


class _Tx:
    def __init__(self):
        self.updates = []

    def update(self, ref, data):
        self.updates.append((ref, data))


def _make_repo(booking):
    store = {("bookings", "b-1"): booking}
    offer_ref = _DocRef({}, ("priceOffers", "o-1"))
    offer_snap = _Snap({"status": "Pending", "amountPiastres": 35000}, "o-1")
    offer_snap.reference = offer_ref
    proposal_ref = _DocRef({}, ("appointmentProposals", "p-1"))
    proposal_snap = _Snap({"status": "Pending"}, "p-1")
    proposal_snap.reference = proposal_ref
    booking_ref = _DocRef(
        store,
        ("bookings", "b-1"),
        {"priceOffers": [offer_snap], "appointmentProposals": [proposal_snap]},
    )

    class _Col:
        def __init__(self, name):
            self._name = name

        def document(self, doc_id):
            if self._name == "bookings" and doc_id == "b-1":
                return booking_ref
            return _DocRef(store, (self._name, doc_id))

    class _Db:
        def collection(self, name):
            return _Col(name)

    repo = object.__new__(FirestoreBookingRepository)
    repo._db = _Db()
    repo._media_validator = lambda tx, mid, uid, *, purpose: True
    repo._governorate_ids = {"gov-cairo"}
    return repo, store


def _base_booking(**overrides):
    return {
        "bookingId": "b-1",
        "customerAccountId": "cust-1",
        "providerAccountId": "prov-1",
        "providerServiceId": "prov-1",
        "participantAccountIds": ["cust-1", "prov-1"],
        "status": "Pending",
        "version": 1,
        "problemDescription": "Old description",
        "startingPricePiastres": 30000,
        "serviceAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "S", "buildingNumber": "1"},
        "requestedAppointmentAt": NOW + timedelta(days=1),
        "createdAt": NOW,
        "updatedAt": NOW,
        "latestActivityAt": NOW,
        **overrides,
    }


def test_edit_request_blocked_after_first_provider_response_or_non_customer():
    repo, _ = _make_repo(_base_booking(firstProviderResponseAt=NOW))
    with pytest.raises(BookingConflict, match="STATE_CONFLICT"):
        repo._edit_request_in_transaction(
            _Tx(),
            principal={"accountId": "cust-1", "role": "customer"},
            booking_id="b-1",
            payload={"expectedVersion": 1, "problemDescription": "New"},
            now=NOW,
        )

    repo2, _ = _make_repo(_base_booking())
    with pytest.raises(BookingForbidden):
        repo2._edit_request_in_transaction(
            _Tx(),
            principal={"accountId": "prov-1", "role": "provider"},
            booking_id="b-1",
            payload={"expectedVersion": 1, "problemDescription": "New"},
            now=NOW,
        )


def test_edit_request_updates_fields_and_bumps_version_before_provider_response():
    repo, _ = _make_repo(_base_booking())
    tx = _Tx()
    updated = repo._edit_request_in_transaction(
        tx,
        principal={"accountId": "cust-1", "role": "customer"},
        booking_id="b-1",
        payload={
            "expectedVersion": 1,
            "problemDescription": "Updated leak",
            "initialOffer": {"amountPiastres": 40000, "note": "Urgent"},
        },
        now=NOW,
    )
    assert updated["problemDescription"] == "Updated leak"
    assert updated["version"] == 2
    assert len(tx.updates) == 2  # pending offer + booking root


def test_edit_request_returns_idempotency_in_progress():
    repo = object.__new__(FirestoreBookingRepository)

    class _Idem:
        def run_atomically(self, **kwargs):
            return IdempotencyState.IN_PROGRESS, None

    repo._idempotency = _Idem()
    with pytest.raises(BookingConflict, match="IDEMPOTENCY_IN_PROGRESS"):
        repo.edit_booking_request(
            firebase_uid="uid-1",
            principal={"accountId": "cust-1", "role": "customer"},
            booking_id="b-1",
            key="3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
            payload={"expectedVersion": 1, "problemDescription": "Updated"},
        )


def test_patch_booking_request_endpoint_and_invalid_cursor_400():
    class Service:
        def edit_request(self, *, token, booking_id, key, payload):
            return {"bookingId": booking_id, "status": "pending", "version": 2}

        def list_active(self, *, token, limit, cursor):
            raise BookingValidationError({"cursor": ["invalid_cursor"]})

    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        BOOKING_SERVICE = Service()

    client = create_app(TestConfig).test_client()
    headers = {
        "Authorization": "Bearer valid-token",
        "Idempotency-Key": "3b4c5315-21cf-4e53-ae48-e5f65c6b2280",
    }
    resp = client.patch(
        "/api/v1/bookings/b-1/request",
        json={"expectedVersion": 1, "problemDescription": "Updated"},
        headers=headers,
    )
    assert resp.status_code == 200
    assert resp.get_json()["data"]["version"] == 2

    missing_key = client.patch(
        "/api/v1/bookings/b-1/request",
        json={"expectedVersion": 1, "problemDescription": "Updated"},
        headers={"Authorization": "Bearer valid-token"},
    )
    assert missing_key.status_code == 400

    empty_cursor = client.get("/api/v1/bookings/me/active?cursor=", headers=headers)
    assert empty_cursor.status_code == 400
    assert empty_cursor.get_json()["error"]["code"] == "INVALID_REQUEST"

    bad_cursor = client.get("/api/v1/bookings/me/active?cursor=tampered", headers=headers)
    assert bad_cursor.status_code == 400
    assert bad_cursor.get_json()["error"]["code"] == "INVALID_REQUEST"
