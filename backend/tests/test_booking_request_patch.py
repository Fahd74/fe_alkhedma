"""Tests for PATCH /api/v1/bookings/{bookingId}/request (D-02 / FR-BOOK-008 / BR-06).

The fakes mirror the real Firestore shapes and transaction rules:
- providerCoverages holds one document per governorate, ID
  ``{providerAccountId}_{governorateId}``, with singular
  ``providerAccountId``/``governorateId`` fields (no governorate list).
- priceOffers carry ``senderAccountId``; appointmentProposals carry
  ``proposedByAccountId``.
- A transaction forbids any read after the first write, exactly like
  Firestore, and queries honour ``where`` filters and ``limit``.
"""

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
CUSTOMER = {"accountId": "cust-1", "role": "customer"}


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
    def __init__(self, data, doc_id="doc", reference=None):
        self._data = data
        self.exists = data is not None
        self.id = doc_id
        self.reference = reference

    def to_dict(self):
        return dict(self._data) if isinstance(self._data, dict) else self._data


class _Tx:
    """Strict transaction: every read must precede the first write."""

    def __init__(self):
        self.updates = []
        self._written = False

    def _read(self):
        assert not self._written, "Firestore transaction read after write"

    def get(self, query):
        self._read()
        return iter(query._execute())

    def update(self, ref, data):
        self._written = True
        self.updates.append((ref, data))

    def create(self, ref, data):
        self._written = True
        self.updates.append((ref, data))

    def set(self, ref, data):
        self._written = True
        self.updates.append((ref, data))

    def delete(self, ref):
        self._written = True
        self.updates.append((ref, None))


class _Query:
    def __init__(self, snaps):
        self._snaps = list(snaps)
        self._filters = []
        self._limit = None

    def where(self, *, filter):
        assert filter.op_string == "=="
        self._filters.append((filter.field_path, filter.value))
        return self

    def limit(self, n):
        self._limit = n
        return self

    def _execute(self):
        rows = [
            snap
            for snap in self._snaps
            if all((snap.to_dict() or {}).get(field) == value for field, value in self._filters)
        ]
        return rows[: self._limit] if self._limit is not None else rows

    def stream(self, transaction=None):
        if transaction is not None:
            transaction._read()
        return iter(self._execute())


class _DocRef:
    def __init__(self, store, key, subcollections=None):
        self._store = store
        self._key = key
        self._subcollections = subcollections or {}
        self.id = key[1]

    def get(self, transaction=None):
        if transaction is not None:
            transaction._read()
        return _Snap(self._store.get(self._key), self._key[1], reference=self)

    def collection(self, name):
        return _Query(self._subcollections.get(name, []))


def _sub_snap(collection, doc_id, data):
    ref = _DocRef({}, (collection, doc_id))
    return _Snap(data, doc_id, reference=ref)


def _offer(doc_id="o-1", sender="cust-1", amount=35000, status="Pending"):
    return _sub_snap(
        "priceOffers",
        doc_id,
        {"senderAccountId": sender, "amountPiastres": amount, "status": status, "createdAt": NOW},
    )


def _proposal(doc_id="p-1", proposer="cust-1", status="Pending"):
    return _sub_snap(
        "appointmentProposals",
        doc_id,
        {
            "proposedByAccountId": proposer,
            "requestedAppointmentAt": NOW + timedelta(days=1),
            "status": status,
            "createdAt": NOW,
        },
    )


def _coverage(provider_id="prov-1", governorate_id="gov-cairo"):
    # Real shape written by provider management: one doc per governorate.
    return (
        ("providerCoverages", f"{provider_id}_{governorate_id}"),
        {
            "providerAccountId": provider_id,
            "governorateId": governorate_id,
            "createdAt": NOW,
            "updatedAt": NOW,
        },
    )


def _make_repo(booking, *, offers=None, proposals=None, coverages=None):
    store = {
        ("bookings", "b-1"): booking,
        ("providerWorkingSchedules", "prov-1"): {
            "providerAccountId": "prov-1",
            "workingDays": [1, 2, 3, 4, 5, 6, 7],
            "workingPeriods": [{"startTime": "00:00", "endTime": "23:59"}],
            "createdAt": NOW,
            "updatedAt": NOW,
        },
    }
    for key, data in [_coverage()] if coverages is None else coverages:
        store[key] = data
    booking_ref = _DocRef(
        store,
        ("bookings", "b-1"),
        {
            "priceOffers": [_offer()] if offers is None else offers,
            "appointmentProposals": [_proposal()] if proposals is None else proposals,
        },
    )

    class _Col:
        def __init__(self, name):
            self._name = name

        def document(self, doc_id):
            if self._name == "bookings" and doc_id == "b-1":
                return booking_ref
            return _DocRef(store, (self._name, doc_id))

        def where(self, *, filter):
            snaps = [
                _Snap(data, key[1], reference=_DocRef(store, key))
                for key, data in store.items()
                if key[0] == self._name
            ]
            return _Query(snaps).where(filter=filter)

    class _Db:
        def collection(self, name):
            return _Col(name)

    repo = object.__new__(FirestoreBookingRepository)
    repo._db = _Db()
    repo._media_validator = lambda tx, mid, uid, *, purpose: True
    repo._governorate_ids = {"gov-cairo", "gov-giza"}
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
        "latestProposedPricePiastres": 35000,
        "serviceAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "S", "buildingNumber": "1"},
        "requestedAppointmentAt": NOW + timedelta(days=1),
        "createdAt": NOW,
        "updatedAt": NOW,
        "latestActivityAt": NOW,
        **overrides,
    }


def _edit(repo, tx, payload):
    return repo._edit_request_in_transaction(
        tx, principal=CUSTOMER, booking_id="b-1", payload=payload, now=NOW
    )


def _address(governorate_id):
    return {
        "governorateId": governorate_id,
        "cityArea": "Nasr City",
        "street": "S",
        "buildingNumber": "1",
    }


def test_edit_request_blocked_after_first_provider_response_or_non_customer():
    repo, _ = _make_repo(_base_booking(firstProviderResponseAt=NOW))
    tx = _Tx()
    with pytest.raises(BookingConflict, match="STATE_CONFLICT"):
        _edit(repo, tx, {"expectedVersion": 1, "problemDescription": "New"})
    assert tx.updates == []

    repo2, _ = _make_repo(_base_booking())
    tx2 = _Tx()
    with pytest.raises(BookingForbidden):
        repo2._edit_request_in_transaction(
            tx2,
            principal={"accountId": "prov-1", "role": "provider"},
            booking_id="b-1",
            payload={"expectedVersion": 1, "problemDescription": "New"},
            now=NOW,
        )
    assert tx2.updates == []


def test_edit_request_updates_fields_and_bumps_version_before_provider_response():
    repo, _ = _make_repo(_base_booking())
    tx = _Tx()
    updated = _edit(
        repo,
        tx,
        {
            "expectedVersion": 1,
            "problemDescription": "Updated leak",
            "initialOffer": {"amountPiastres": 40000, "note": "Urgent"},
        },
    )
    assert updated["problemDescription"] == "Updated leak"
    assert updated["version"] == 2
    assert updated["latestProposedPricePiastres"] == 40000
    assert len(tx.updates) == 2  # pending offer + booking root
    booking_update = tx.updates[-1][1]
    assert booking_update["version"] == 2
    assert booking_update["latestProposedPricePiastres"] == 40000
    assert tx.updates[0][1] == {"amountPiastres": 40000, "note": "Urgent"}


def test_edit_request_address_in_covered_governorate_succeeds():
    repo, _ = _make_repo(_base_booking())
    tx = _Tx()
    updated = _edit(repo, tx, {"expectedVersion": 1, "serviceAddress": _address("gov-cairo")})
    assert updated["serviceAddress"]["governorateId"] == "gov-cairo"
    assert updated["version"] == 2
    assert len(tx.updates) == 1


def test_edit_request_address_outside_coverage_conflicts_with_zero_writes():
    repo, _ = _make_repo(_base_booking())
    tx = _Tx()
    with pytest.raises(BookingConflict, match="PROVIDER_DOES_NOT_COVER_GOVERNORATE"):
        _edit(repo, tx, {"expectedVersion": 1, "serviceAddress": _address("gov-giza")})
    assert tx.updates == []


def test_edit_request_all_fields_together_reads_before_writes_and_bumps_once():
    repo, _ = _make_repo(_base_booking())
    tx = _Tx()
    appointment = NOW + timedelta(days=2)
    updated = _edit(
        repo,
        tx,
        {
            "expectedVersion": 1,
            "problemDescription": "Updated leak",
            "serviceAddress": _address("gov-cairo"),
            "requestedAppointmentAt": appointment,
            "initialOffer": {"amountPiastres": 40000, "note": "Urgent"},
            "mediaAssetIds": ["media-1"],
        },
    )
    assert updated["version"] == 2
    assert updated["latestProposedPricePiastres"] == 40000
    assert updated["problemDescription"] == "Updated leak"
    # proposal + offer + booking root, booking written exactly once.
    assert len(tx.updates) == 3
    booking_updates = [data for ref, data in tx.updates if ref.id == "b-1"]
    assert len(booking_updates) == 1
    assert booking_updates[0]["version"] == 2
    assert booking_updates[0]["latestProposedPricePiastres"] == 40000
    assert booking_updates[0]["requestedAppointmentAt"] == appointment
    assert booking_updates[0]["mediaAssetIds"] == ["media-1"]


@pytest.mark.parametrize(
    "offers",
    [
        [_offer(sender="prov-1")],  # provider's pending offer
        [],  # no pending offer
        [_offer(status="Superseded")],  # no *pending* offer
        [_offer("o-1"), _offer("o-2", sender="prov-1")],  # two pending
        [_offer("o-1"), _offer("o-2")],  # two customer pending
    ],
)
def test_edit_request_offer_guard_rejects_without_writes(offers):
    repo, _ = _make_repo(_base_booking(), offers=offers)
    tx = _Tx()
    with pytest.raises(BookingConflict, match="STATE_CONFLICT"):
        _edit(repo, tx, {"expectedVersion": 1, "initialOffer": {"amountPiastres": 40000}})
    assert tx.updates == []


@pytest.mark.parametrize(
    "proposals",
    [
        [_proposal(proposer="prov-1")],  # provider's pending proposal
        [],  # no pending proposal
        [_proposal(status="Declined")],  # no *pending* proposal
        [_proposal("p-1"), _proposal("p-2", proposer="prov-1")],  # two pending
        [_proposal("p-1"), _proposal("p-2")],  # two customer pending
    ],
)
def test_edit_request_proposal_guard_rejects_without_writes(proposals):
    repo, _ = _make_repo(_base_booking(), proposals=proposals)
    tx = _Tx()
    with pytest.raises(BookingConflict, match="STATE_CONFLICT"):
        _edit(
            repo,
            tx,
            {"expectedVersion": 1, "requestedAppointmentAt": NOW + timedelta(days=2)},
        )
    assert tx.updates == []


def test_edit_request_returns_idempotency_in_progress():
    repo = object.__new__(FirestoreBookingRepository)

    class _Idem:
        def run_atomically(self, **kwargs):
            return IdempotencyState.IN_PROGRESS, None

    repo._idempotency = _Idem()
    with pytest.raises(BookingConflict, match="IDEMPOTENCY_IN_PROGRESS"):
        repo.edit_booking_request(
            firebase_uid="uid-1",
            principal=CUSTOMER,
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
