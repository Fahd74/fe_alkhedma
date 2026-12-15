"""Firestore Emulator verification for Discovery filters, indexes, ordering, and cursors."""

import os
import uuid

import firebase_admin
import pytest
from firebase_admin import credentials, firestore
from google.auth.credentials import AnonymousCredentials

from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.firestore_store import (
    DiscoveryQueryError,
    FirestoreDiscoveryStore,
)


pytestmark = pytest.mark.skipif(
    not os.environ.get("FIRESTORE_EMULATOR_HOST"),
    reason="Set FIRESTORE_EMULATOR_HOST to run Firestore Discovery query checks",
)


class _AnonymousEmulatorCredential(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


def test_discovery_query_combinations_sorting_and_cursor_pages_in_emulator():
    project_id = os.environ.get("GOOGLE_CLOUD_PROJECT", "alkhedma-test")
    app = firebase_admin.initialize_app(
        credential=_AnonymousEmulatorCredential(),
        options={"projectId": project_id},
        name=f"discovery-test-{uuid.uuid4().hex}",
    )
    db = firestore.client(app=app)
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
