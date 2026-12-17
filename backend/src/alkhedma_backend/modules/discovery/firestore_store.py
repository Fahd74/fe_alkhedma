"""Read-only Firestore queries for Provider Discovery."""

from __future__ import annotations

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
            document_id = self._decode_cursor(cursor, context)
            snapshot = collection.document(document_id).get()
            if not snapshot.exists or not _matches_filters(
                snapshot.to_dict() or {},
                governorate_id=governorate_id,
                service_category_id=service_category_id,
                name_prefix=name_prefix,
            ):
                raise DiscoveryQueryError("invalid_cursor")
            query = query.start_after(snapshot)

        snapshots = list(query.limit(limit + 1).stream())
        has_more = len(snapshots) > limit
        page = snapshots[:limit]
        rows = []
        for snapshot in page:
            row = snapshot.to_dict() or {}
            row["_documentId"] = snapshot.id
            rows.append(row)
        next_cursor = (
            self._cursor_codec.encode(page[-1].id, context)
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

    def _decode_cursor(self, cursor: str, context: dict) -> str:
        try:
            return self._cursor_codec.decode(cursor, context)
        except ValueError as exc:
            raise DiscoveryQueryError("invalid_cursor") from exc


def _matches_filters(
    value: dict,
    *,
    governorate_id: str,
    service_category_id: str | None,
    name_prefix: str | None,
) -> bool:
    if value.get("governorateId") != governorate_id:
        return False
    if service_category_id is not None and value.get("serviceCategoryId") != service_category_id:
        return False
    if name_prefix is not None and name_prefix not in (value.get("nameSearchPrefixes") or []):
        return False
    return True
