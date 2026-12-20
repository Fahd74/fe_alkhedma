"""Read-only Firestore queries for Provider Discovery."""

from __future__ import annotations

import math

from firebase_admin import firestore
from google.cloud.firestore_v1.base_query import FieldFilter
from google.cloud.firestore_v1.field_path import FieldPath

from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.projection import PROJECTIONS


class DiscoveryQueryError(Exception):
    """A query cursor is invalid for its requested Discovery query."""


class FirestoreDiscoveryStore:
    def __init__(self, db, cursor_codec: DiscoveryCursorCodec) -> None:
        self._db = db
        self._cursor_codec = cursor_codec

    def search_providers(
        self,
        *,
        governorate_id: str,
        service_category_id: str | None,
        name_prefix: str | None,
        sort_by: str,
        limit: int,
        cursor: str | None,
    ) -> tuple[list[dict], dict]:
        collection = self._db.collection(PROJECTIONS)
        query = collection.where(filter=FieldFilter("governorateId", "==", governorate_id))
        if service_category_id is not None:
            query = query.where(filter=FieldFilter("serviceCategoryId", "==", service_category_id))
        if name_prefix is not None:
            query = query.where(filter=FieldFilter("nameSearchPrefixes", "array_contains", name_prefix))

        if sort_by == "rating":
            query = (
                query.order_by("hasReviews", direction=firestore.Query.DESCENDING)
                .order_by("averageRating", direction=firestore.Query.DESCENDING)
            )
        else:
            query = query.order_by("startingPricePiastres", direction=firestore.Query.ASCENDING)
        query = query.order_by(FieldPath.document_id(), direction=firestore.Query.ASCENDING)

        context = {
            "kind": "provider-search",
            "governorateId": governorate_id,
            "serviceCategoryId": service_category_id,
            "namePrefix": name_prefix,
            "sortBy": sort_by,
        }
        if cursor is not None:
            document_id, sort_values = self._decode_cursor(cursor, context)
            if not _valid_sort_values(sort_by, sort_values):
                raise DiscoveryQueryError("invalid_cursor")
            # start_after by values (document ID last, matching the order_by
            # chain) keeps paging valid even if the cursor document was
            # deleted or left the filters between pages.
            query = query.start_after([*sort_values, document_id])

        snapshots = list(query.limit(limit + 1).stream())
        has_more = len(snapshots) > limit
        page = snapshots[:limit]
        rows = []
        for snapshot in page:
            row = snapshot.to_dict() or {}
            row["_documentId"] = snapshot.id
            rows.append(row)
        next_cursor = (
            self._cursor_codec.encode_search(
                page[-1].id, _sort_values(sort_by, rows[-1]), context
            )
            if has_more and page
            else None
        )
        return rows, {"nextCursor": next_cursor, "hasMore": has_more}

    def get_provider_entry(self, provider_id: str) -> dict | None:
        snapshots = list(
            self._db.collection(PROJECTIONS)
            .where(filter=FieldFilter("providerId", "==", provider_id))
            .limit(1)
            .stream()
        )
        if not snapshots:
            return None
        return snapshots[0].to_dict() or {}

    def _decode_cursor(self, cursor: str, context: dict) -> tuple[str, list]:
        try:
            return self._cursor_codec.decode_search(cursor, context)
        except ValueError as exc:
            raise DiscoveryQueryError("invalid_cursor") from exc


def _sort_values(sort_by: str, row: dict) -> list:
    if sort_by == "rating":
        return [bool(row.get("hasReviews", False)), row.get("averageRating")]
    return [row.get("startingPricePiastres")]


def _valid_sort_values(sort_by: str, values: list) -> bool:
    if sort_by == "rating":
        if len(values) != 2 or not isinstance(values[0], bool):
            return False
        rating = values[1]
        return rating is None or (
            isinstance(rating, (int, float))
            and not isinstance(rating, bool)
            and math.isfinite(rating)
        )
    return (
        len(values) == 1
        and isinstance(values[0], int)
        and not isinstance(values[0], bool)
    )
