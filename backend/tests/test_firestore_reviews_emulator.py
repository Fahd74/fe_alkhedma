"""Firestore Emulator tests for Review atomicity, ownership, and pagination."""

from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
import os
import uuid

import pytest
from firebase_admin import firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend.application.reviews import ReviewConflict, ReviewForbidden
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
)
from alkhedma_backend.modules.identity_access.service import Caller
from alkhedma_backend.modules.reviews.cursor import ReviewCursorCodec
from alkhedma_backend.modules.reviews.firestore_store import (
    FirestoreReviewsStore,
    ReviewQueryError,
)


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="requires the Firestore Emulator",
)


def _fixture():
    db = firestore.Client(project="alkhedma-test", credentials=AnonymousCredentials())
    customer_id = f"review-customer-{uuid.uuid4()}"
    provider_id = f"review-provider-{uuid.uuid4()}"
    customer_uid = f"review-uid-customer-{uuid.uuid4()}"
    provider_uid = f"review-uid-provider-{uuid.uuid4()}"
    booking_id = f"review-booking-{uuid.uuid4()}"
    now = datetime.now(timezone.utc)
    customer = {
        "accountId": customer_id,
        "firebaseUid": customer_uid,
        "role": "customer",
        "status": "active",
        "fullName": "Mona Hassan",
        "email": "private@example.test",
        "phoneNumber": "01000000000",
    }
    provider = {
        "accountId": provider_id,
        "firebaseUid": provider_uid,
        "role": "provider",
        "status": "active",
        "fullName": "Ali Provider",
    }
    db.collection("firebaseUidMappings").document(customer_uid).set({"accountId": customer_id})
    db.collection("firebaseUidMappings").document(provider_uid).set({"accountId": provider_id})
    db.collection("userAccounts").document(customer_id).set(customer)
    db.collection("userAccounts").document(provider_id).set(provider)
    db.collection("bookings").document(booking_id).set({
        "bookingId": booking_id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "status": "Completed",
    })
    projections = []
    for governorate in ("gov-cairo", "gov-giza"):
        ref = db.collection("providerDiscoveryEntries").document(f"{provider_id}_{governorate}")
        ref.set({
            "providerId": provider_id,
            "governorateId": governorate,
            "serviceCategoryId": "cat-plumbing",
            "providerName": "Ali Provider",
            "nameSearchPrefixes": ["a", "al"],
            "profilePictureMediaAssetId": "profile-media",
            "startingPricePiastres": 35000,
            "averageRating": None,
            "reviewCount": 0,
            "hasReviews": False,
            "updatedAt": now,
        })
        projections.append(ref)
    idempotency = FirestoreIdempotencyStore(db, f"reviews-pepper-{uuid.uuid4()}")
    repository = FirestoreReviewsStore(
        db, idempotency, ReviewCursorCodec(idempotency.derive_key("test-review-cursors"))
    )
    customer_caller = Caller(customer_id, "customer", "active", customer_uid)
    provider_caller = Caller(provider_id, "provider", "active", provider_uid)
    return db, repository, idempotency, booking_id, customer_id, provider_id, customer_caller, provider_caller, projections


def test_review_publication_updates_summary_and_discovery_atomically_and_replays_once():
    db, repo, idempotency, booking_id, customer_id, provider_id, customer, _, projections = _fixture()
    key = str(uuid.uuid4())
    payload = {"rating": 4, "comment": "Good service"}
    try:
        published = repo.publish_review(customer, booking_id, key, payload)
        replay = repo.publish_review(customer, booking_id, key, payload)
        assert replay == published
        assert published["customerDisplayName"] == "Mona Hassan"
        assert "email" not in published and "phoneNumber" not in published
        review = db.collection("reviews").document(booking_id).get().to_dict()
        assert review["customerAccountId"] == customer_id
        assert review["providerAccountId"] == provider_id
        assert review["rating"] == 4 and review["comment"] == "Good service"
        assert isinstance(review["createdAt"], datetime)
        summary = db.collection("providerRatingSummaries").document(provider_id).get().to_dict()
        assert summary["ratingSum"] == 4 and summary["reviewCount"] == 1
        assert summary["averageRating"] == 4.0 and isinstance(summary["updatedAt"], datetime)
        for projection in projections:
            data = projection.get().to_dict()
            assert data["averageRating"] == 4.0
            assert data["reviewCount"] == 1 and data["hasReviews"] is True
            assert data["profilePictureMediaAssetId"] == "profile-media"

        with pytest.raises(ReviewConflict, match="DUPLICATE_REVIEW"):
            repo.publish_review(customer, booking_id, str(uuid.uuid4()), payload)
        with pytest.raises(ReviewConflict, match="IDEMPOTENCY_KEY_REUSED"):
            repo.publish_review(customer, booking_id, key, {"rating": 5})
        assert db.collection("providerRatingSummaries").document(provider_id).get().to_dict()["reviewCount"] == 1
    finally:
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def test_review_transaction_rolls_back_all_writes_if_projection_update_fails(monkeypatch):
    db, repo, idempotency, booking_id, customer_id, provider_id, customer, _, projections = _fixture()
    key = str(uuid.uuid4())
    original = repo._write_projection_ratings

    def fail_after_queueing_writes(tx, snapshots, rating_sum, review_count, average, now):
        original(tx, snapshots, rating_sum, review_count, average, now)
        raise RuntimeError("simulated projection write failure")

    monkeypatch.setattr(repo, "_write_projection_ratings", fail_after_queueing_writes)
    idem_ref = db.collection("idempotencyRecords").document(
        idempotency._record_id("reviews.publish", customer.firebase_uid, key)
    )
    try:
        with pytest.raises(RuntimeError, match="simulated projection write failure"):
            repo.publish_review(customer, booking_id, key, {"rating": 5})
        assert not db.collection("reviews").document(booking_id).get().exists
        assert not db.collection("providerRatingSummaries").document(provider_id).get().exists
        assert not idem_ref.get().exists
        assert all(ref.get().to_dict()["reviewCount"] == 0 for ref in projections)
    finally:
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def test_concurrent_duplicate_review_publication_creates_one_review_and_one_rating():
    db, repo, _, booking_id, customer_id, provider_id, customer, _, projections = _fixture()

    def publish(_):
        try:
            return repo.publish_review(customer, booking_id, str(uuid.uuid4()), {"rating": 5})
        except ReviewConflict as exc:
            return exc.code

    try:
        with ThreadPoolExecutor(max_workers=2) as executor:
            results = list(executor.map(publish, range(2)))
        assert sum(isinstance(item, dict) for item in results) == 1
        assert results.count("DUPLICATE_REVIEW") == 1
        assert db.collection("providerRatingSummaries").document(provider_id).get().to_dict()["reviewCount"] == 1
    finally:
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def test_provider_reply_is_owned_single_and_review_list_is_paginated_without_private_fields():
    db, repo, _, booking_id, customer_id, provider_id, customer, provider, projections = _fixture()
    second_review_id = f"review-list-second-{uuid.uuid4()}"
    try:
        repo.publish_review(customer, booking_id, str(uuid.uuid4()), {"rating": 5})
        reply = repo.publish_reply(provider, booking_id, str(uuid.uuid4()), {"text": "Thank you"})
        assert reply["reply"]["text"] == "Thank you"
        assert "email" not in reply and "phoneNumber" not in reply
        with pytest.raises(ReviewConflict, match="STATE_CONFLICT"):
            repo.publish_reply(provider, booking_id, str(uuid.uuid4()), {"text": "Another reply"})
        wrong_provider = Caller("other-provider", "provider", "active", "uid-other-provider")
        with pytest.raises(ReviewForbidden):
            repo.publish_reply(wrong_provider, booking_id, str(uuid.uuid4()), {"text": "Not mine"})

        db.collection("reviews").document(second_review_id).set({
            "customerAccountId": customer_id,
            "providerAccountId": provider_id,
            "rating": 3,
            "createdAt": datetime.now(timezone.utc) + timedelta(seconds=1),
        })
        first_page, pagination = repo.list_provider_reviews(provider_id, limit=1, cursor=None)
        assert len(first_page) == 1 and first_page[0]["reviewId"] == second_review_id
        assert pagination["hasMore"] is True and pagination["nextCursor"]
        assert set(first_page[0]).isdisjoint({"customerAccountId", "email", "phoneNumber"})
        second_page, last_page = repo.list_provider_reviews(
            provider_id, limit=1, cursor=pagination["nextCursor"]
        )
        assert len(second_page) == 1 and second_page[0]["reply"]["text"] == "Thank you"
        assert last_page == {"nextCursor": None, "hasMore": False}
        invalid_cursor = repo._cursor_codec.encode(booking_id, "another-provider")
        with pytest.raises(ReviewQueryError, match="invalid_cursor"):
            repo.list_provider_reviews(provider_id, limit=1, cursor=invalid_cursor)
    finally:
        db.collection("reviews").document(second_review_id).delete()
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def test_rating_summary_accumulates_reviews_from_separate_bookings():
    db, repo, _, booking_id, customer_id, provider_id, customer, _, projections = _fixture()
    second_booking_id = f"review-booking-second-{uuid.uuid4()}"
    db.collection("bookings").document(second_booking_id).set({
        "bookingId": second_booking_id,
        "customerAccountId": customer_id,
        "providerAccountId": provider_id,
        "participantAccountIds": [customer_id, provider_id],
        "status": "Completed",
    })
    try:
        repo.publish_review(customer, booking_id, str(uuid.uuid4()), {"rating": 2})
        repo.publish_review(customer, second_booking_id, str(uuid.uuid4()), {"rating": 5})

        summary = db.collection("providerRatingSummaries").document(provider_id).get().to_dict()
        assert summary["ratingSum"] == 7
        assert summary["reviewCount"] == 2
        assert summary["averageRating"] == 3.5
        assert all(
            projection.get().to_dict()["averageRating"] == 3.5
            and projection.get().to_dict()["reviewCount"] == 2
            for projection in projections
        )
    finally:
        db.collection("reviews").document(second_booking_id).delete()
        db.collection("bookings").document(second_booking_id).delete()
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def test_provider_reply_idempotency_replays_and_rejects_payload_mismatch():
    db, repo, _, booking_id, customer_id, provider_id, customer, provider, projections = _fixture()
    reply_key = str(uuid.uuid4())
    try:
        repo.publish_review(customer, booking_id, str(uuid.uuid4()), {"rating": 5})
        reply = repo.publish_reply(provider, booking_id, reply_key, {"text": "Thank you"})
        replay = repo.publish_reply(provider, booking_id, reply_key, {"text": "Thank you"})
        assert replay == reply
        with pytest.raises(ReviewConflict, match="IDEMPOTENCY_KEY_REUSED"):
            repo.publish_reply(provider, booking_id, reply_key, {"text": "Different reply"})
        stored = db.collection("reviews").document(booking_id).get().to_dict()
        assert stored["reply"]["text"] == "Thank you"
    finally:
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def test_ineligible_booking_and_nonparticipant_cannot_publish_review():
    db, repo, _, booking_id, customer_id, provider_id, customer, _, projections = _fixture()
    booking_ref = db.collection("bookings").document(booking_id)
    try:
        booking_ref.update({"status": "Accepted"})
        with pytest.raises(ReviewConflict, match="STATE_CONFLICT"):
            repo.publish_review(customer, booking_id, str(uuid.uuid4()), {"rating": 5})
        booking_ref.update({"status": "Completed", "customerAccountId": "another-customer"})
        with pytest.raises(ReviewForbidden):
            repo.publish_review(customer, booking_id, str(uuid.uuid4()), {"rating": 5})
    finally:
        _cleanup_fixture(db, booking_id, customer_id, provider_id, projections)


def _cleanup_fixture(db, booking_id, customer_id, provider_id, projections):
    db.collection("reviews").document(booking_id).delete()
    db.collection("providerRatingSummaries").document(provider_id).delete()
    db.collection("bookings").document(booking_id).delete()
    for projection in projections:
        projection.delete()
    for account_id in (customer_id, provider_id):
        account = db.collection("userAccounts").document(account_id).get().to_dict() or {}
        uid = account.get("firebaseUid")
        if uid:
            db.collection("firebaseUidMappings").document(uid).delete()
        db.collection("userAccounts").document(account_id).delete()
