"""INT-REV-01: Booking responses expose hasReview so the Customer review
entry can hide once a Review exists, without an N+1 read per Booking.

The Review document ID is the Booking ID (see FirestoreReviewsStore), so a
page of completed Bookings needs exactly one batch get against ``reviews``.
"""

import json
from datetime import datetime, timezone
from pathlib import Path

from alkhedma_backend.modules.booking.firestore_booking import (
    FirestoreBookingRepository,
    _booking_to_api,
)

REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
NOW = datetime(2026, 12, 20, tzinfo=timezone.utc)


def _booking(booking_id="booking-1", status="Completed", **overrides):
    booking = {
        "bookingId": booking_id,
        "customerAccountId": "customer-1",
        "providerAccountId": "provider-1",
        "providerServiceId": "provider-1",
        "status": status,
        "version": 5,
        "problemDescription": "تسريب مياه",
        "serviceAddress": {"governorateId": "cairo"},
        "startingPricePiastres": 30000,
        "participantAccountIds": ["customer-1", "provider-1"],
        "createdAt": NOW,
        "updatedAt": NOW,
        "latestActivityAt": NOW,
    }
    booking.update(overrides)
    return booking


class _Snapshot:
    def __init__(self, doc_id, data):
        self.id = doc_id
        self._data = data
        self.exists = data is not None

    def to_dict(self):
        return self._data


class _Ref:
    def __init__(self, db, collection, doc_id):
        self._db = db
        self.collection_name = collection
        self.id = doc_id

    def get(self):
        self._db.single_gets.append((self.collection_name, self.id))
        return _Snapshot(
            self.id, self._db.collections.get(self.collection_name, {}).get(self.id)
        )


class _Collection:
    def __init__(self, db, name):
        self._db = db
        self._name = name

    def document(self, doc_id):
        return _Ref(self._db, self._name, doc_id)


class _Db:
    def __init__(self, collections):
        self.collections = collections
        self.single_gets = []
        self.batch_gets = []

    def collection(self, name):
        return _Collection(self, name)

    def get_all(self, refs):
        refs = list(refs)
        self.batch_gets.append([(ref.collection_name, ref.id) for ref in refs])
        return [
            _Snapshot(ref.id, self.collections.get(ref.collection_name, {}).get(ref.id))
            for ref in refs
        ]


class _Query:
    """Minimal stand-in for the Firestore query _page consumes."""

    def __init__(self, snapshots):
        self._snapshots = snapshots

    def limit(self, count):
        return _Query(self._snapshots[:count])

    def stream(self):
        return iter(self._snapshots)


def _repo(collections):
    repo = object.__new__(FirestoreBookingRepository)
    repo._db = _Db(collections)
    return repo


def test_booking_serializer_defaults_has_review_false_and_accepts_true():
    assert _booking_to_api(_booking(status="Pending"))["hasReview"] is False
    assert _booking_to_api(_booking(), has_review=True)["hasReview"] is True


def test_get_booking_completed_reports_existing_review():
    repo = _repo(
        {
            "bookings": {"booking-1": _booking()},
            "reviews": {"booking-1": {"rating": 5}},
        }
    )

    result = repo.get_booking(account_id="customer-1", booking_id="booking-1")

    assert result["hasReview"] is True


def test_get_booking_completed_without_review_reports_false():
    repo = _repo({"bookings": {"booking-1": _booking()}, "reviews": {}})

    result = repo.get_booking(account_id="provider-1", booking_id="booking-1")

    assert result["hasReview"] is False


def test_get_booking_not_completed_never_reads_reviews():
    repo = _repo(
        {
            "bookings": {"booking-1": _booking(status="In Progress")},
            # A stray Review document must not flip a non-completed Booking:
            # Reviews are only publishable after Completed.
            "reviews": {"booking-1": {"rating": 5}},
        }
    )

    result = repo.get_booking(account_id="customer-1", booking_id="booking-1")

    assert result["hasReview"] is False
    assert [get for get in repo._db.single_gets if get[0] == "reviews"] == []
    assert repo._db.batch_gets == []


def test_history_page_batch_gets_reviews_once_for_completed_only():
    bookings = [
        _booking("booking-rated"),
        _booking("booking-unrated"),
        _booking("booking-cancelled", status="Cancelled"),
        _booking("booking-rejected", status="Rejected"),
        _booking("booking-rated-2"),
    ]
    repo = _repo(
        {
            "bookings": {b["bookingId"]: b for b in bookings},
            "reviews": {
                "booking-rated": {"rating": 5},
                "booking-rated-2": {"rating": 4},
                "booking-cancelled": {"rating": 1},
            },
        }
    )
    query = _Query([_Snapshot(b["bookingId"], b) for b in bookings])

    items, pagination = repo._page(
        query, limit=20, cursor=None, context={"kind": "history"}
    )

    assert {item["bookingId"]: item["hasReview"] for item in items} == {
        "booking-rated": True,
        "booking-unrated": False,
        "booking-cancelled": False,
        "booking-rejected": False,
        "booking-rated-2": True,
    }
    assert pagination == {"nextCursor": None, "hasMore": False}
    # Exactly one batch get, only for the completed Bookings: no N+1 and no
    # reads wasted on terminal-but-unreviewable statuses.
    assert repo._db.batch_gets == [
        [
            ("reviews", "booking-rated"),
            ("reviews", "booking-unrated"),
            ("reviews", "booking-rated-2"),
        ]
    ]
    assert [get for get in repo._db.single_gets if get[0] == "reviews"] == []


def test_page_without_completed_bookings_skips_review_reads():
    bookings = [
        _booking("booking-1", status="Pending"),
        _booking("booking-2", status="Cancelled"),
    ]
    repo = _repo({"bookings": {}, "reviews": {"booking-1": {"rating": 5}}})
    query = _Query([_Snapshot(b["bookingId"], b) for b in bookings])

    items, _ = repo._page(query, limit=20, cursor=None, context={"kind": "active"})

    assert [item["hasReview"] for item in items] == [False, False]
    assert repo._db.batch_gets == []
    assert repo._db.single_gets == []


def test_openapi_booking_schema_requires_has_review_boolean():
    contract = json.loads(
        (REPOSITORY_ROOT / "docs" / "api" / "openapi.json").read_text(
            encoding="utf-8"
        )
    )
    booking = contract["components"]["schemas"]["Booking"]

    assert booking["properties"]["hasReview"] == {"type": "boolean"}
    assert "hasReview" in booking["required"]
