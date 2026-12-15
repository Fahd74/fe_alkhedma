"""Atomic Firestore persistence for Reviews, RatingSummary, and Discovery."""

from __future__ import annotations

from datetime import datetime, timezone

from firebase_admin import firestore
from google.cloud.firestore_v1.base_query import FieldFilter
from google.cloud.firestore_v1.field_path import FieldPath

from alkhedma_backend.application.reviews import (
    ReviewConflict,
    ReviewForbidden,
    ReviewNotFound,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
    IdempotencyState,
)
from alkhedma_backend.modules.reviews.cursor import ReviewCursorCodec


class ReviewQueryError(Exception):
    """A provider Review cursor is invalid for its query."""


class ReviewPersistenceError(Exception):
    """Persisted Review or rating data violates the approved model."""


class FirestoreReviewsStore:
    REVIEW_COLLECTION = "reviews"
    RATING_SUMMARY_COLLECTION = "providerRatingSummaries"
    DISCOVERY_COLLECTION = "providerDiscoveryEntries"

    def __init__(
        self,
        db,
        idempotency: FirestoreIdempotencyStore,
        cursor_codec: ReviewCursorCodec,
    ) -> None:
        self._db = db
        self._idempotency = idempotency
        self._cursor_codec = cursor_codec

    def publish_review(self, caller, booking_id: str, key: str, payload: dict) -> dict:
        canonical = {"bookingId": booking_id, **payload}
        now = datetime.now(timezone.utc)

        def operation(tx):
            return self._publish_review_in_transaction(tx, caller, booking_id, payload, now)

        state, response = self._idempotency.run_atomically(
            scope="reviews.publish",
            principal=caller.firebase_uid,
            key=key,
            payload=canonical,
            operation=operation,
            now=now,
        )
        self._raise_idempotency_conflict(state)
        if not isinstance(response, dict):
            raise ReviewPersistenceError("Review idempotency response is unavailable")
        return response

    def _publish_review_in_transaction(self, tx, caller, booking_id: str, payload: dict, now: datetime) -> dict:
        mapping_ref = self._db.collection("firebaseUidMappings").document(caller.firebase_uid)
        customer_ref = self._db.collection("userAccounts").document(caller.account_id)
        booking_ref = self._db.collection("bookings").document(booking_id)
        review_ref = self._db.collection(self.REVIEW_COLLECTION).document(booking_id)

        # Read every source and target before queuing the first write. Firestore
        # may retry this callback; it must remain deterministic and side-effect free.
        mapping_snapshot = mapping_ref.get(transaction=tx)
        customer_snapshot = customer_ref.get(transaction=tx)
        booking_snapshot = booking_ref.get(transaction=tx)
        review_snapshot = review_ref.get(transaction=tx)

        if not mapping_snapshot.exists or not customer_snapshot.exists:
            raise ReviewForbidden()
        mapping = mapping_snapshot.to_dict() or {}
        customer = customer_snapshot.to_dict() or {}
        if (
            mapping.get("accountId") != caller.account_id
            or customer.get("accountId") != caller.account_id
            or customer.get("firebaseUid") != caller.firebase_uid
            or customer.get("role") != "customer"
            or customer.get("status") != "active"
            or caller.role != "customer"
        ):
            raise ReviewForbidden()
        if not booking_snapshot.exists:
            raise ReviewNotFound()
        booking = booking_snapshot.to_dict() or {}
        participants = booking.get("participantAccountIds")
        if (
            booking.get("customerAccountId") != caller.account_id
            or not isinstance(participants, list)
            or caller.account_id not in participants
        ):
            raise ReviewForbidden()
        if booking.get("status") != "Completed":
            raise ReviewConflict("STATE_CONFLICT")
        if review_snapshot.exists:
            raise ReviewConflict("DUPLICATE_REVIEW")

        provider_id = booking.get("providerAccountId")
        if not isinstance(provider_id, str) or not provider_id:
            raise ReviewPersistenceError("Completed Booking has no Provider relationship")
        display_name = customer.get("fullName")
        if not isinstance(display_name, str) or not display_name.strip():
            raise ReviewPersistenceError("Customer display data is unavailable")

        rating_ref = self._db.collection(self.RATING_SUMMARY_COLLECTION).document(provider_id)
        projection_query = self._db.collection(self.DISCOVERY_COLLECTION).where(
            filter=FieldFilter("providerId", "==", provider_id)
        )
        rating_snapshot = rating_ref.get(transaction=tx)
        projection_snapshots = list(projection_query.get(transaction=tx))
        old_summary = rating_snapshot.to_dict() or {}
        old_sum, old_count = self._validated_summary(old_summary, rating_snapshot.exists)

        new_sum = old_sum + payload["rating"]
        new_count = old_count + 1
        average = new_sum / new_count
        review_data = {
            "customerAccountId": caller.account_id,
            "providerAccountId": provider_id,
            "rating": payload["rating"],
            "createdAt": now,
        }
        if "comment" in payload:
            review_data["comment"] = payload["comment"]

        response = _review_to_api(booking_id, review_data, display_name)
        tx.create(review_ref, review_data)
        tx.set(rating_ref, {
            "ratingSum": new_sum,
            "reviewCount": new_count,
            "averageRating": average,
            "updatedAt": now,
        })
        self._write_projection_ratings(tx, projection_snapshots, new_sum, new_count, average, now)
        return response

    def publish_reply(self, caller, review_id: str, key: str, payload: dict) -> dict:
        canonical = {"reviewId": review_id, **payload}
        now = datetime.now(timezone.utc)

        def operation(tx):
            return self._publish_reply_in_transaction(tx, caller, review_id, payload, now)

        state, response = self._idempotency.run_atomically(
            scope="reviews.reply",
            principal=caller.firebase_uid,
            key=key,
            payload=canonical,
            operation=operation,
            now=now,
        )
        self._raise_idempotency_conflict(state)
        if not isinstance(response, dict):
            raise ReviewPersistenceError("Provider reply idempotency response is unavailable")
        return response

    def _publish_reply_in_transaction(self, tx, caller, review_id: str, payload: dict, now: datetime) -> dict:
        mapping_ref = self._db.collection("firebaseUidMappings").document(caller.firebase_uid)
        provider_ref = self._db.collection("userAccounts").document(caller.account_id)
        review_ref = self._db.collection(self.REVIEW_COLLECTION).document(review_id)

        mapping_snapshot = mapping_ref.get(transaction=tx)
        provider_snapshot = provider_ref.get(transaction=tx)
        review_snapshot = review_ref.get(transaction=tx)
        if not mapping_snapshot.exists or not provider_snapshot.exists:
            raise ReviewForbidden()
        mapping = mapping_snapshot.to_dict() or {}
        provider = provider_snapshot.to_dict() or {}
        if (
            mapping.get("accountId") != caller.account_id
            or provider.get("accountId") != caller.account_id
            or provider.get("firebaseUid") != caller.firebase_uid
            or provider.get("role") != "provider"
            or provider.get("status") != "active"
            or caller.role != "provider"
        ):
            raise ReviewForbidden()
        if not review_snapshot.exists:
            raise ReviewNotFound()
        review = review_snapshot.to_dict() or {}
        if review.get("providerAccountId") != caller.account_id:
            raise ReviewForbidden()
        if review.get("reply") is not None:
            raise ReviewConflict("STATE_CONFLICT")

        customer_id = review.get("customerAccountId")
        if not isinstance(customer_id, str) or not customer_id:
            raise ReviewPersistenceError("Review author relationship is unavailable")
        customer_ref = self._db.collection("userAccounts").document(customer_id)
        customer_snapshot = customer_ref.get(transaction=tx)
        customer = customer_snapshot.to_dict() or {}
        if not customer_snapshot.exists:
            raise ReviewPersistenceError("Review author display data is unavailable")

        updated_review = dict(review)
        updated_review["reply"] = {"text": payload["text"], "createdAt": now}
        response = _review_to_api(review_id, updated_review, _display_name(customer))
        tx.update(review_ref, {"reply": updated_review["reply"]})
        return response

    def list_provider_reviews(
        self, provider_id: str, *, limit: int, cursor: str | None
    ) -> tuple[list[dict], dict]:
        provider_snapshot = self._db.collection("userAccounts").document(provider_id).get()
        provider = provider_snapshot.to_dict() or {}
        if not provider_snapshot.exists or provider.get("role") != "provider":
            raise ReviewNotFound()

        collection = self._db.collection(self.REVIEW_COLLECTION)
        query = (
            collection.where(filter=FieldFilter("providerAccountId", "==", provider_id))
            .order_by("createdAt", direction=firestore.Query.DESCENDING)
            .order_by(FieldPath.document_id(), direction=firestore.Query.ASCENDING)
        )
        if cursor is not None:
            try:
                review_id = self._cursor_codec.decode(cursor, provider_id)
            except ValueError as exc:
                raise ReviewQueryError("invalid_cursor") from exc
            last_ref = collection.document(review_id)
            last_snapshot = last_ref.get()
            if not last_snapshot.exists or (last_snapshot.to_dict() or {}).get("providerAccountId") != provider_id:
                raise ReviewQueryError("invalid_cursor")
            query = query.start_after(last_snapshot)

        snapshots = list(query.limit(limit + 1).stream())
        has_more = len(snapshots) > limit
        page = snapshots[:limit]
        records = [(snapshot.id, snapshot.to_dict() or {}) for snapshot in page]
        customer_ids = {data.get("customerAccountId") for _, data in records}
        customer_ids.discard(None)
        customer_refs = [self._db.collection("userAccounts").document(item) for item in customer_ids]
        customers = {
            snapshot.id: snapshot.to_dict() or {}
            for snapshot in self._db.get_all(customer_refs)
        }
        reviews = []
        for review_id, data in records:
            customer_id = data.get("customerAccountId")
            customer = customers.get(customer_id)
            if customer is None:
                raise ReviewPersistenceError("Review author display data is unavailable")
            reviews.append(_review_to_api(review_id, data, _display_name(customer)))

        next_cursor = (
            self._cursor_codec.encode(page[-1].id, provider_id)
            if has_more and page
            else None
        )
        return reviews, {"nextCursor": next_cursor, "hasMore": has_more}

    @staticmethod
    def _validated_summary(summary: dict, exists: bool) -> tuple[int, int]:
        if not exists:
            return 0, 0
        rating_sum = summary.get("ratingSum")
        review_count = summary.get("reviewCount")
        if (
            isinstance(rating_sum, bool)
            or not isinstance(rating_sum, int)
            or rating_sum < 1
            or isinstance(review_count, bool)
            or not isinstance(review_count, int)
            or review_count < 1
            or not review_count <= rating_sum <= review_count * 5
        ):
            raise ReviewPersistenceError("Provider RatingSummary is invalid")
        return rating_sum, review_count

    @staticmethod
    def _write_projection_ratings(tx, snapshots, rating_sum, review_count, average, now) -> None:
        for snapshot in snapshots:
            tx.update(snapshot.reference, {
                "averageRating": average,
                "reviewCount": review_count,
                "hasReviews": True,
                "updatedAt": now,
            })

    @staticmethod
    def _raise_idempotency_conflict(state: IdempotencyState) -> None:
        if state == IdempotencyState.PAYLOAD_MISMATCH:
            raise ReviewConflict("IDEMPOTENCY_KEY_REUSED")
        if state == IdempotencyState.IN_PROGRESS:
            raise ReviewConflict("STATE_CONFLICT")


def _display_name(account: dict) -> str:
    name = account.get("fullName")
    if not isinstance(name, str) or not name.strip():
        raise ReviewPersistenceError("Review display name is unavailable")
    return name.strip()


def _review_to_api(review_id: str, review: dict, customer_display_name: str) -> dict:
    created_at = review.get("createdAt")
    if not isinstance(created_at, datetime) or created_at.tzinfo is None:
        raise ReviewPersistenceError("Review timestamp is invalid")
    result = {
        "reviewId": review_id,
        "bookingId": review_id,
        "providerId": review.get("providerAccountId"),
        "customerDisplayName": customer_display_name,
        "rating": review.get("rating"),
        "createdAt": _iso(created_at),
    }
    if "comment" in review:
        result["comment"] = review["comment"]
    reply = review.get("reply")
    if isinstance(reply, dict):
        reply_at = reply.get("createdAt")
        if not isinstance(reply_at, datetime) or reply_at.tzinfo is None:
            raise ReviewPersistenceError("Provider reply timestamp is invalid")
        result["reply"] = {"text": reply.get("text"), "createdAt": _iso(reply_at)}
    return result


def _iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")
