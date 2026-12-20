"""Firestore query-builder behavior against a small in-memory query fake."""

from copy import deepcopy

import pytest

from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.firestore_store import (
    DiscoveryQueryError,
    FirestoreDiscoveryStore,
)
from alkhedma_backend.modules.discovery.projection import name_search_prefixes


class Snapshot:
    def __init__(self, db, collection, document_id):
        self._db = db
        self._collection = collection
        self.id = document_id
        self.exists = (collection, document_id) in db.documents

    def to_dict(self):
        value = self._db.documents.get((self._collection, self.id))
        return deepcopy(value) if value is not None else None


class Query:
    def __init__(self, db, collection, filters=(), orders=(), limit_count=None, start_values=None):
        self._db = db
        self._collection = collection
        self._filters = tuple(filters)
        self._orders = tuple(orders)
        self._limit_count = limit_count
        self._start_values = start_values

    def where(self, *, filter):
        return Query(
            self._db,
            self._collection,
            self._filters + ((filter.field_path, filter.op_string, filter.value),),
            self._orders,
            self._limit_count,
            self._start_values,
        )

    def order_by(self, field, direction):
        return Query(
            self._db,
            self._collection,
            self._filters,
            self._orders + ((field, direction),),
            self._limit_count,
            self._start_values,
        )

    def limit(self, count):
        return Query(
            self._db,
            self._collection,
            self._filters,
            self._orders,
            count,
            self._start_values,
        )

    def start_after(self, snapshot_or_values):
        if isinstance(snapshot_or_values, (list, tuple)):
            values = list(snapshot_or_values)
        else:
            values = [snapshot_or_values.id]
        return Query(
            self._db,
            self._collection,
            self._filters,
            self._orders,
            self._limit_count,
            values,
        )

    def stream(self):
        rows = [
            (document_id, value)
            for (collection, document_id), value in self._db.documents.items()
            if collection == self._collection and self._matches(value)
        ]
        rows.sort(key=lambda item: item[0])
        for field, direction in reversed(self._orders):
            reverse = direction == "DESCENDING"
            rows.sort(key=lambda item: self._order_value(item, field, reverse), reverse=reverse)
        if self._start_values is not None:
            cursor_key = self._cursor_key(self._start_values)
            rows = [row for row in rows if self._row_key(row) > cursor_key]
        if self._limit_count is not None:
            rows = rows[: self._limit_count]
        return [Snapshot(self._db, self._collection, document_id) for document_id, _ in rows]

    def _matches(self, value):
        for field, operator, expected in self._filters:
            current = value.get(field)
            if operator == "==" and current != expected:
                return False
            if operator == "array_contains" and expected not in (current or []):
                return False
        return True

    def _row_key(self, item):
        document_id, value = item
        values = [
            document_id if field == "__name__" else value.get(field)
            for field, _ in self._orders
        ]
        return self._cursor_key(values)

    def _cursor_key(self, values):
        key = []
        for (field, direction), current in zip(self._orders, values):
            if isinstance(current, str):
                # Only the document-ID tie-breaker is a string, ascending.
                key.append((1, current))
            elif current is None:
                # Firestore: null sorts before numbers ascending, last descending.
                key.append((0, float("inf") if direction == "DESCENDING" else float("-inf")))
            elif direction == "DESCENDING":
                key.append((0, -float(current)))
            else:
                key.append((0, float(current)))
        return tuple(key)

    @staticmethod
    def _order_value(item, field, reverse):
        document_id, value = item
        if field == "__name__":
            return document_id
        current = value.get(field)
        # Firestore sorts null after numeric values for descending rating queries.
        if current is None:
            return float("-inf") if reverse else float("inf")
        return current


class Collection(Query):
    def document(self, document_id):
        return DocumentReference(self._db, self._collection, document_id)


class DocumentReference:
    def __init__(self, db, collection, document_id):
        self._db = db
        self._collection = collection
        self.id = document_id

    def get(self):
        return Snapshot(self._db, self._collection, self.id)


class FakeFirestore:
    def __init__(self, documents):
        self.documents = deepcopy(documents)

    def collection(self, name):
        return Collection(self, name)


def _entry(
    *, provider_id, category, prefixes, has_reviews, rating, price, governorate="gov-cairo"
):
    return {
        "providerId": provider_id,
        "governorateId": governorate,
        "serviceCategoryId": category,
        "providerName": provider_id,
        "nameSearchPrefixes": prefixes,
        "startingPricePiastres": price,
        "averageRating": rating,
        "reviewCount": 1 if has_reviews else 0,
        "hasReviews": has_reviews,
    }


@pytest.fixture
def discovery_store():
    docs = {
        ("providerDiscoveryEntries", "provider-10_gov-cairo"): _entry(
            provider_id="provider-10", category="cat-plumbing", prefixes=["a", "al", "ali"],
            has_reviews=True, rating=5.0, price=45000,
        ),
        ("providerDiscoveryEntries", "provider-2_gov-cairo"): _entry(
            provider_id="provider-2", category="cat-plumbing", prefixes=["a", "al", "ali"],
            has_reviews=True, rating=5.0, price=45000,
        ),
        ("providerDiscoveryEntries", "provider-3_gov-cairo"): _entry(
            provider_id="provider-3", category="cat-electrical", prefixes=["a", "al", "ali"],
            has_reviews=True, rating=4.0, price=30000,
        ),
        ("providerDiscoveryEntries", "provider-4_gov-cairo"): _entry(
            provider_id="provider-4", category="cat-plumbing", prefixes=["n", "no"],
            has_reviews=False, rating=None, price=30000,
        ),
        ("providerDiscoveryEntries", "provider-5_gov-giza"): _entry(
            provider_id="provider-5", category="cat-plumbing", prefixes=["a", "al", "ali"],
            has_reviews=True, rating=5.0, price=25000, governorate="gov-giza",
        ),
    }
    codec = DiscoveryCursorCodec(b"s" * 32)
    return FirestoreDiscoveryStore(FakeFirestore(docs), codec)


def test_combined_filters_use_and_semantics_and_all_query_modes(discovery_store):
    for category in (None, "cat-plumbing"):
        for prefix in (None, "ali"):
            for sort_by in ("rating", "startingPrice"):
                rows, pagination = discovery_store.search_providers(
                    governorate_id="gov-cairo",
                    service_category_id=category,
                    name_prefix=prefix,
                    sort_by=sort_by,
                    limit=20,
                    cursor=None,
                )
                assert pagination == {"nextCursor": None, "hasMore": False}
                assert all(row["governorateId"] == "gov-cairo" for row in rows)
                if category:
                    assert all(row["serviceCategoryId"] == category for row in rows)
                if prefix:
                    assert all(prefix in row["nameSearchPrefixes"] for row in rows)


def test_rating_puts_unreviewed_last_and_ties_use_document_id(discovery_store):
    rows, _ = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="rating",
        limit=20,
        cursor=None,
    )
    assert [row["_documentId"] for row in rows] == [
        "provider-10_gov-cairo",
        "provider-2_gov-cairo",
        "provider-3_gov-cairo",
        "provider-4_gov-cairo",
    ]
    assert [row["hasReviews"] for row in rows] == [True, True, True, False]


def test_price_sort_and_cursor_pages_are_stable_and_context_bound(discovery_store):
    first, paging = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="startingPrice",
        limit=2,
        cursor=None,
    )
    first_cursor = paging["nextCursor"]
    second, final_paging = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="startingPrice",
        limit=2,
        cursor=first_cursor,
    )
    ids = [row["_documentId"] for row in first + second]
    assert ids == [
        "provider-3_gov-cairo",
        "provider-4_gov-cairo",
        "provider-10_gov-cairo",
        "provider-2_gov-cairo",
    ]
    assert len(ids) == len(set(ids))
    assert final_paging == {"nextCursor": None, "hasMore": False}

    with pytest.raises(DiscoveryQueryError, match="invalid_cursor"):
        discovery_store.search_providers(
            governorate_id="gov-cairo",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=2,
            cursor=first_cursor,
        )


def test_name_search_prefixes_cover_every_word_and_full_name():
    prefixes = name_search_prefixes("  Ahmed   Mohamed ")
    assert "ahmed" in prefixes
    assert "mohamed" in prefixes
    assert "moh" in prefixes
    assert "ahmed mohamed" in prefixes
    assert "ahmed mo" in prefixes
    assert len(prefixes) == len(set(prefixes))


def test_search_matches_second_word_of_provider_name():
    docs = {
        ("providerDiscoveryEntries", "provider-1_gov-cairo"): _entry(
            provider_id="provider-1", category="cat-plumbing",
            prefixes=name_search_prefixes("Ahmed Mohamed"),
            has_reviews=True, rating=5.0, price=45000,
        ),
    }
    store = FirestoreDiscoveryStore(FakeFirestore(docs), DiscoveryCursorCodec(b"s" * 32))
    for prefix in ("ahmed", "mohamed", "moh", "ahmed mo"):
        rows, _ = store.search_providers(
            governorate_id="gov-cairo",
            service_category_id=None,
            name_prefix=prefix,
            sort_by="rating",
            limit=20,
            cursor=None,
        )
        assert [row["providerId"] for row in rows] == ["provider-1"], prefix


def test_cursor_page_survives_deleted_cursor_document(discovery_store):
    first, paging = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="startingPrice",
        limit=2,
        cursor=None,
    )
    cursor = paging["nextCursor"]
    # Delete the last document of the first page before requesting page two.
    del discovery_store._db.documents[
        ("providerDiscoveryEntries", first[-1]["_documentId"])
    ]
    second, final_paging = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="startingPrice",
        limit=2,
        cursor=cursor,
    )
    assert [row["_documentId"] for row in second] == [
        "provider-10_gov-cairo",
        "provider-2_gov-cairo",
    ]
    assert final_paging == {"nextCursor": None, "hasMore": False}


def test_rating_cursor_page_survives_deleted_cursor_document(discovery_store):
    first, paging = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="rating",
        limit=2,
        cursor=None,
    )
    cursor = paging["nextCursor"]
    del discovery_store._db.documents[
        ("providerDiscoveryEntries", first[-1]["_documentId"])
    ]
    second, _ = discovery_store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="rating",
        limit=2,
        cursor=cursor,
    )
    assert [row["_documentId"] for row in second] == [
        "provider-3_gov-cairo",
        "provider-4_gov-cairo",
    ]


def test_rating_cursor_page_survives_deleted_unreviewed_cursor_document():
    docs = {
        ("providerDiscoveryEntries", "provider-1_gov-cairo"): _entry(
            provider_id="provider-1", category="cat-plumbing", prefixes=["a"],
            has_reviews=True, rating=4.5, price=35000,
        ),
        ("providerDiscoveryEntries", "provider-2_gov-cairo"): _entry(
            provider_id="provider-2", category="cat-plumbing", prefixes=["b"],
            has_reviews=False, rating=None, price=30000,
        ),
        ("providerDiscoveryEntries", "provider-3_gov-cairo"): _entry(
            provider_id="provider-3", category="cat-plumbing", prefixes=["c"],
            has_reviews=False, rating=None, price=40000,
        ),
    }
    store = FirestoreDiscoveryStore(FakeFirestore(docs), DiscoveryCursorCodec(b"s" * 32))
    first, paging = store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="rating",
        limit=2,
        cursor=None,
    )
    assert [row["_documentId"] for row in first] == [
        "provider-1_gov-cairo",
        "provider-2_gov-cairo",
    ]
    del store._db.documents[("providerDiscoveryEntries", "provider-2_gov-cairo")]
    second, final_paging = store.search_providers(
        governorate_id="gov-cairo",
        service_category_id=None,
        name_prefix=None,
        sort_by="rating",
        limit=2,
        cursor=paging["nextCursor"],
    )
    assert [row["_documentId"] for row in second] == ["provider-3_gov-cairo"]
    assert final_paging == {"nextCursor": None, "hasMore": False}


@pytest.mark.parametrize("bad_rating", [float("nan"), float("inf"), float("-inf")])
def test_cursor_rejects_non_finite_rating_sort_value(discovery_store, bad_rating):
    context = {
        "kind": "provider-search",
        "governorateId": "gov-cairo",
        "serviceCategoryId": None,
        "namePrefix": None,
        "sortBy": "rating",
    }
    bad_cursor = discovery_store._cursor_codec.encode_search(
        "provider-10_gov-cairo", [True, bad_rating], context
    )
    with pytest.raises(DiscoveryQueryError, match="invalid_cursor"):
        discovery_store.search_providers(
            governorate_id="gov-cairo",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=2,
            cursor=bad_cursor,
        )
