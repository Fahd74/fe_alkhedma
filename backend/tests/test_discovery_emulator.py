"""Firestore Emulator verification for Discovery filters, indexes, ordering, and cursors."""

import os
import uuid

import firebase_admin
import pytest
from firebase_admin import credentials, firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend.modules.discovery.backfill import backfill_name_search_prefixes
from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.firestore_store import (
    DiscoveryQueryError,
    FirestoreDiscoveryStore,
)
from alkhedma_backend.modules.discovery.projection import name_search_prefixes


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="Set FIRESTORE_EMULATOR_HOST to run Firestore Discovery query checks",
)


class _AnonymousEmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


def _emulator_app_and_db(prefix: str):
    project_id = os.environ.get("GOOGLE_CLOUD_PROJECT", "alkhedma-test")
    app = firebase_admin.initialize_app(
        credential=_AnonymousEmulatorCredential(),
        options={"projectId": project_id},
        name=f"{prefix}-{uuid.uuid4().hex}",
    )
    return app, firestore.client(app=app)


def test_discovery_query_combinations_sorting_and_cursor_pages_in_emulator():
    app, db = _emulator_app_and_db("discovery-test")
    store = FirestoreDiscoveryStore(db, DiscoveryCursorCodec(b"e" * 32))
    namespace = f"discovery-test-{uuid.uuid4().hex}"
    documents = [
        {
            "label": "ali-five-a",
            "providerId": f"{namespace}-ali-five-a",
            "serviceCategoryId": "cat-plumbing",
            "nameSearchPrefixes": ["a", "al", "ali", "ali a"],
            "hasReviews": True,
            "averageRating": 5.0,
            "reviewCount": 2,
            "startingPricePiastres": 45000,
        },
        {
            "label": "ali-five-b",
            "providerId": f"{namespace}-ali-five-b",
            "serviceCategoryId": "cat-plumbing",
            "nameSearchPrefixes": ["a", "al", "ali", "ali b"],
            "hasReviews": True,
            "averageRating": 5.0,
            "reviewCount": 1,
            "startingPricePiastres": 45000,
        },
        {
            "label": "ali-four",
            "providerId": f"{namespace}-ali-four",
            "serviceCategoryId": "cat-electrical",
            "nameSearchPrefixes": ["a", "al", "ali", "ali f"],
            "hasReviews": True,
            "averageRating": 4.0,
            "reviewCount": 3,
            "startingPricePiastres": 30000,
        },
        {
            "label": "no-reviews",
            "providerId": f"{namespace}-no-reviews",
            "serviceCategoryId": "cat-plumbing",
            "nameSearchPrefixes": ["n", "no"],
            "hasReviews": False,
            "averageRating": None,
            "reviewCount": 0,
            "startingPricePiastres": 30000,
        },
    ]
    refs = []
    for item in documents:
        document_id = f"{item['providerId']}_gov-cairo"
        ref = db.collection("providerDiscoveryEntries").document(document_id)
        ref.set({
            "providerId": item["providerId"],
            "governorateId": "gov-cairo",
            "serviceCategoryId": item["serviceCategoryId"],
            "providerName": item["label"],
            "nameSearchPrefixes": item["nameSearchPrefixes"],
            "profilePictureMediaAssetId": None,
            "startingPricePiastres": item["startingPricePiastres"],
            "averageRating": item["averageRating"],
            "reviewCount": item["reviewCount"],
            "hasReviews": item["hasReviews"],
        })
        refs.append(ref)

    try:
        for category in (None, "cat-plumbing"):
            for name_prefix in (None, "ali"):
                for sort_by in ("rating", "startingPrice"):
                    rows, _ = store.search_providers(
                        governorate_id="gov-cairo",
                        service_category_id=category,
                        name_prefix=name_prefix,
                        sort_by=sort_by,
                        limit=50,
                        cursor=None,
                    )
                    filtered = [
                        item for item in documents
                        if (category is None or item["serviceCategoryId"] == category)
                        and (name_prefix is None or name_prefix in item["nameSearchPrefixes"])
                    ]
                    if sort_by == "rating":
                        filtered.sort(key=lambda item: (
                            not item["hasReviews"],
                            -(item["averageRating"] or 0),
                            f"{item['providerId']}_gov-cairo",
                        ))
                    else:
                        filtered.sort(key=lambda item: (
                            item["startingPricePiastres"],
                            f"{item['providerId']}_gov-cairo",
                        ))
                    assert [row["providerName"] for row in rows] == [item["label"] for item in filtered]

        full_rating, _ = store.search_providers(
            governorate_id="gov-cairo",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=50,
            cursor=None,
        )
        assert [row["hasReviews"] for row in full_rating] == [True, True, True, False]
        assert [row["averageRating"] for row in full_rating[:2]] == [5.0, 5.0]

        first_page, pagination = store.search_providers(
            governorate_id="gov-cairo",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=1,
            cursor=None,
        )
        all_pages = [first_page]
        cursor = pagination["nextCursor"]
        while cursor:
            page, next_page = store.search_providers(
                governorate_id="gov-cairo",
                service_category_id=None,
                name_prefix=None,
                sort_by="rating",
                limit=1,
                cursor=cursor,
            )
            all_pages.append(page)
            cursor = next_page["nextCursor"]
        ids = [page[0]["providerId"] for page in all_pages]
        assert len(ids) == len(set(ids)) == len(documents)
        with pytest.raises(DiscoveryQueryError):
            store.search_providers(
                governorate_id="gov-cairo",
                service_category_id=None,
                name_prefix=None,
                sort_by="startingPrice",
                limit=1,
                cursor=pagination["nextCursor"],
            )
    finally:
        for ref in refs:
            ref.delete()
        firebase_admin.delete_app(app)


def test_discovery_deleted_cursor_any_word_search_and_backfill_in_emulator():
    app, db = _emulator_app_and_db("discovery-fixes")
    store = FirestoreDiscoveryStore(db, DiscoveryCursorCodec(b"e" * 32))
    namespace = f"discovery-fixes-{uuid.uuid4().hex}"
    docs = [
        {
            "id": f"{namespace}-p1_gov-alexandria",
            "providerId": f"{namespace}-p1",
            "providerName": "Ahmed Mohamed",
            "serviceCategoryId": "cat-plumbing",
            # Old full-name-only tokens to prove backfill refreshes them.
            "nameSearchPrefixes": ["a", "ah", "ahm", "ahmed"],
            "hasReviews": True,
            "averageRating": 5.0,
            "reviewCount": 2,
            "startingPricePiastres": 30000,
        },
        {
            "id": f"{namespace}-p2_gov-alexandria",
            "providerId": f"{namespace}-p2",
            "providerName": "Mona Hassan",
            "serviceCategoryId": "cat-plumbing",
            "nameSearchPrefixes": name_search_prefixes("Mona Hassan"),
            "hasReviews": True,
            "averageRating": 4.0,
            "reviewCount": 1,
            "startingPricePiastres": 35000,
        },
        {
            "id": f"{namespace}-p3_gov-alexandria",
            "providerId": f"{namespace}-p3",
            "providerName": "Karim Adel",
            "serviceCategoryId": "cat-plumbing",
            "nameSearchPrefixes": name_search_prefixes("Karim Adel"),
            "hasReviews": False,
            "averageRating": None,
            "reviewCount": 0,
            "startingPricePiastres": 40000,
        },
        {
            "id": f"{namespace}-p4_gov-alexandria",
            "providerId": f"{namespace}-p4",
            "providerName": "Sara Nabil",
            "serviceCategoryId": "cat-plumbing",
            "nameSearchPrefixes": name_search_prefixes("Sara Nabil"),
            "hasReviews": False,
            "averageRating": None,
            "reviewCount": 0,
            "startingPricePiastres": 45000,
        },
    ]
    refs = {}
    for item in docs:
        ref = db.collection("providerDiscoveryEntries").document(item["id"])
        ref.set({
            "providerId": item["providerId"],
            "governorateId": "gov-alexandria",
            "serviceCategoryId": item["serviceCategoryId"],
            "providerName": item["providerName"],
            "nameSearchPrefixes": item["nameSearchPrefixes"],
            "profilePictureMediaAssetId": None,
            "startingPricePiastres": item["startingPricePiastres"],
            "averageRating": item["averageRating"],
            "reviewCount": item["reviewCount"],
            "hasReviews": item["hasReviews"],
        })
        refs[item["id"]] = ref

    try:
        # Before backfill: second word does not match the stale projection.
        before_rows, _ = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix="mohamed",
            sort_by="rating",
            limit=10,
            cursor=None,
        )
        assert before_rows == []

        # Dry-run reports stale without writing.
        dry_stats = backfill_name_search_prefixes(db, apply=False)
        assert dry_stats["stale"] >= 1
        assert dry_stats["updated"] == 0
        assert dry_stats["conflicts"] == 0

        # Apply refreshes stale projection; second run is a no-op.
        apply_stats = backfill_name_search_prefixes(db, apply=True)
        assert apply_stats["updated"] >= 1
        assert apply_stats["conflicts"] == 0
        rerun_stats = backfill_name_search_prefixes(db, apply=True)
        assert rerun_stats["stale"] == 0
        assert rerun_stats["updated"] == 0

        # After backfill: second-word prefix matches.
        after_rows, _ = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix="moh",
            sort_by="rating",
            limit=10,
            cursor=None,
        )
        assert [row["providerId"] for row in after_rows] == [f"{namespace}-p1"]

        # Concurrent rename/delete during backfill triggers precondition conflict
        # without overwriting the newer rename or aborting.
        p1_ref = refs[f"{namespace}-p1_gov-alexandria"]
        p1_ref.update({"nameSearchPrefixes": ["a"]})
        p2_ref = refs[f"{namespace}-p2_gov-alexandria"]
        p2_ref.update({"nameSearchPrefixes": ["m"]})
        real_stream = db.collection("providerDiscoveryEntries").stream()
        snapshots = list(real_stream)
        p1_ref.update({
            "providerName": "Omar Fathi",
            "nameSearchPrefixes": name_search_prefixes("Omar Fathi"),
        })
        p2_ref.delete()
        del refs[f"{namespace}-p2_gov-alexandria"]

        class _StaticCollection:
            def stream(self):
                return iter(snapshots)

        class _StaticDb:
            def collection(self, name):
                return _StaticCollection()

            def write_option(self, **kwargs):
                return db.write_option(**kwargs)

        conflict_stats = backfill_name_search_prefixes(_StaticDb(), apply=True)
        assert conflict_stats["stale"] == 2
        assert conflict_stats["updated"] == 0
        assert conflict_stats["conflicts"] == 2
        assert p1_ref.get().to_dict()["providerName"] == "Omar Fathi"
        assert "fathi" in p1_ref.get().to_dict()["nameSearchPrefixes"]
        assert not p2_ref.get().exists

        # Re-create p2 for deleted-cursor pagination checks.
        p2_data = {
            "providerId": docs[1]["providerId"],
            "governorateId": "gov-alexandria",
            "serviceCategoryId": docs[1]["serviceCategoryId"],
            "providerName": docs[1]["providerName"],
            "nameSearchPrefixes": docs[1]["nameSearchPrefixes"],
            "profilePictureMediaAssetId": None,
            "startingPricePiastres": docs[1]["startingPricePiastres"],
            "averageRating": docs[1]["averageRating"],
            "reviewCount": docs[1]["reviewCount"],
            "hasReviews": docs[1]["hasReviews"],
        }
        p2_ref.set(p2_data)
        refs[docs[1]["id"]] = p2_ref

        # Price sort: deleting last doc of page 1 still yields page 2 intact.
        price_p1, price_paging = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix=None,
            sort_by="startingPrice",
            limit=2,
            cursor=None,
        )
        assert len(price_p1) == 2
        refs[price_p1[-1]["_documentId"]].delete()
        del refs[price_p1[-1]["_documentId"]]
        price_p2, price_final = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix=None,
            sort_by="startingPrice",
            limit=2,
            cursor=price_paging["nextCursor"],
        )
        assert [row["_documentId"] for row in price_p2] == [
            f"{namespace}-p3_gov-alexandria",
            f"{namespace}-p4_gov-alexandria",
        ]
        assert price_final == {"nextCursor": None, "hasMore": False}

        # Re-create p2 before rating-sort deleted-cursor checks.
        p2_ref.set(p2_data)
        refs[docs[1]["id"]] = p2_ref

        # Rating sort: deleting a reviewed cursor doc, then an unreviewed
        # (null averageRating) cursor doc, still advances cleanly.
        rating_p1, rating_paging_1 = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=2,
            cursor=None,
        )
        assert [row["_documentId"] for row in rating_p1] == [
            f"{namespace}-p1_gov-alexandria",
            f"{namespace}-p2_gov-alexandria",
        ]
        assert rating_p1[-1]["hasReviews"] is True
        refs[rating_p1[-1]["_documentId"]].delete()
        del refs[rating_p1[-1]["_documentId"]]
        rating_p2, rating_paging_2 = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=1,
            cursor=rating_paging_1["nextCursor"],
        )
        assert [row["_documentId"] for row in rating_p2] == [
            f"{namespace}-p3_gov-alexandria",
        ]
        assert rating_p2[-1]["hasReviews"] is False
        assert rating_p2[-1]["averageRating"] is None
        assert rating_paging_2["hasMore"] is True
        refs[rating_p2[-1]["_documentId"]].delete()
        del refs[rating_p2[-1]["_documentId"]]
        rating_p3, rating_final = store.search_providers(
            governorate_id="gov-alexandria",
            service_category_id=None,
            name_prefix=None,
            sort_by="rating",
            limit=2,
            cursor=rating_paging_2["nextCursor"],
        )
        assert [row["_documentId"] for row in rating_p3] == [
            f"{namespace}-p4_gov-alexandria",
        ]
        assert rating_final == {"nextCursor": None, "hasMore": False}
    finally:
        for ref in refs.values():
            ref.delete()
        firebase_admin.delete_app(app)
