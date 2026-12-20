"""INT-DISC-01 integration tests: representative seed through real Flask routes.

The seed documents are written into the in-memory Firestore fake and read
back through the real DiscoveryService, FirestoreDiscoveryStore (query
building, ordering, signed cursors), account/provider stores and Flask
routes. Only identity verification is stubbed. Live Firestore indexes and
the device journey remain Not Verified (Firestore gRPC is blocked in the
agent environment); emulator tests cover real query semantics when run.
"""

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService
from alkhedma_backend.application.discovery import DiscoveryService
from alkhedma_backend.application.provider_management import (
    ProviderManagementService,
)
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    FirestoreAccountProfileStore,
)
from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.firestore_store import (
    FirestoreDiscoveryStore,
)
from alkhedma_backend.modules.discovery.seed import apply_seed, seed_documents
from alkhedma_backend.modules.identity_access.service import (
    Caller,
    IdentityAccessError,
)
from alkhedma_backend.modules.provider_management.firestore_store import (
    FirestoreProviderManagementStore,
)
from alkhedma_backend.reference_data import load_reference_catalogue
from fake_firestore import FakeFirestore

HEADERS = {"Authorization": "Bearer valid-token"}


class IdentityAccessStub:
    def resolve(self, token):
        if token != "valid-token":
            raise IdentityAccessError(401)
        return Caller(
            "int-disc-seed-customer", "customer", "active", "seed-customer-uid"
        )


def build_app():
    db = FakeFirestore()
    stats = apply_seed(db, apply=True)
    assert stats["written"] == len(seed_documents())
    codec = DiscoveryCursorCodec(b"i" * 32)
    service = DiscoveryService(
        FirestoreDiscoveryStore(db, codec),
        load_reference_catalogue(),
        AccountProfileService(FirestoreAccountProfileStore(db)),
        ProviderManagementService(FirestoreProviderManagementStore(db)),
        codec,
    )

    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "CRITICAL"
        SECRET_KEY = "test-only"
        IDENTITY_ACCESS_SERVICE = IdentityAccessStub()
        ACCOUNT_PROFILE_SERVICE = AccountProfileService(
            FirestoreAccountProfileStore(db)
        )
        PROVIDER_MANAGEMENT_SERVICE = ProviderManagementService(
            FirestoreProviderManagementStore(db)
        )
        DISCOVERY_SERVICE = service
        NOTIFICATION_SERVICE = object()

    return create_app(TestConfig), db


def _search(client, query):
    response = client.get(
        f"/api/v1/discovery/providers?{query}", headers=HEADERS
    )
    assert response.status_code == 200, response.get_json()
    return response.get_json()


def test_seed_dry_run_writes_nothing_and_cleanup_removes_namespace():
    db = FakeFirestore()
    dry = apply_seed(db, apply=False)
    assert dry["written"] == 0
    assert db.documents == {}

    apply_seed(db, apply=True)
    assert db.documents
    assert all(
        document_id.startswith("int-disc-seed-")
        or "int-disc-seed-" in document_id
        for _, document_id in db.documents
    )

    cleaned = apply_seed(db, apply=True, cleanup=True)
    assert cleaned["deleted"] == dry["documents"]
    assert db.documents == {}


def test_governorate_category_name_filters_combine_with_and():
    app, _ = build_app()
    client = app.test_client()

    cairo_plumbing = _search(
        client, "governorateId=gov-cairo&serviceCategoryId=cat-plumbing&limit=50"
    )
    assert len(cairo_plumbing["data"]) == 23
    assert all(
        card["serviceCategory"]["id"] == "cat-plumbing"
        for card in cairo_plumbing["data"]
    )

    cairo_electrical = _search(
        client,
        "governorateId=gov-cairo&serviceCategoryId=cat-electrical&limit=50",
    )
    assert len(cairo_electrical["data"]) == 2

    giza_plumbing = _search(
        client, "governorateId=gov-giza&serviceCategoryId=cat-plumbing&limit=50"
    )
    # Seeded Giza provider plus the multi-coverage Cairo provider.
    assert len(giza_plumbing["data"]) == 2

    # Any-word name search: second word alone finds the provider, combined
    # with governorate AND category.
    by_second_word = _search(
        client,
        "governorateId=gov-cairo&serviceCategoryId=cat-plumbing"
        "&name=%D9%85%D8%AD%D9%85%D8%AF&limit=50",
    )
    names = [card["providerName"] for card in by_second_word["data"]]
    assert "أحمد محمد" in names
    assert "محمد علي" in names


def test_rating_sort_puts_unreviewed_last_and_price_sort_ascends():
    app, _ = build_app()
    client = app.test_client()

    by_rating = _search(
        client,
        "governorateId=gov-cairo&serviceCategoryId=cat-plumbing"
        "&sortBy=rating&limit=50",
    )["data"]
    reviewed = [card for card in by_rating if card["hasReviews"]]
    unreviewed = [card for card in by_rating if not card["hasReviews"]]
    assert len(unreviewed) == 3
    assert by_rating == reviewed + unreviewed
    ratings = [card["averageRating"] for card in reviewed]
    assert ratings == sorted(ratings, reverse=True)
    assert all(card["averageRating"] is None for card in unreviewed)

    by_price = _search(
        client,
        "governorateId=gov-cairo&serviceCategoryId=cat-plumbing"
        "&sortBy=startingPrice&limit=50",
    )["data"]
    prices = [card["startingPricePiastres"] for card in by_price]
    assert prices == sorted(prices)


def test_cursor_pagination_walks_all_pages_without_duplicates():
    app, _ = build_app()
    client = app.test_client()

    seen = []
    cursor = None
    pages = 0
    while True:
        query = (
            "governorateId=gov-cairo&serviceCategoryId=cat-plumbing"
            "&sortBy=rating&limit=10"
        )
        if cursor:
            query += f"&cursor={cursor}"
        payload = _search(client, query)
        pages += 1
        seen.extend(card["providerId"] for card in payload["data"])
        if not payload["pagination"]["hasMore"]:
            assert payload["pagination"]["nextCursor"] is None
            break
        cursor = payload["pagination"]["nextCursor"]
        assert cursor
        assert pages < 10

    assert pages == 3
    assert len(seen) == 23
    assert len(set(seen)) == 23


def test_provider_details_journey_from_seeded_data():
    app, _ = build_app()
    client = app.test_client()
    provider_id = "int-disc-seed-provider-01"

    response = client.get(
        f"/api/v1/discovery/providers/{provider_id}", headers=HEADERS
    )
    assert response.status_code == 200, response.get_json()
    data = response.get_json()["data"]
    assert data["providerName"] == "أحمد محمد"
    assert data["service"]["serviceCategoryId"] == "cat-plumbing"
    assert {item["id"] for item in data["governorates"]} == {
        "gov-cairo",
        "gov-giza",
    }
    assert data["workingDays"]
    assert data["averageRating"] == 5.0
    assert "email" not in data
    assert "phoneNumber" not in data

    missing = client.get(
        "/api/v1/discovery/providers/int-disc-seed-gone", headers=HEADERS
    )
    assert missing.status_code == 404


def test_unknown_governorate_is_422_and_no_geographic_filter_exposed():
    app, _ = build_app()
    client = app.test_client()
    response = client.get(
        "/api/v1/discovery/providers?governorateId=gov-nowhere",
        headers=HEADERS,
    )
    assert response.status_code == 422

    # City/distance/GPS parameters are not part of the contract and must
    # not change results.
    plain = _search(client, "governorateId=gov-cairo&limit=5")
    with_geo = _search(
        client, "governorateId=gov-cairo&limit=5&city=nasr&distanceKm=2"
    )
    assert [c["providerId"] for c in plain["data"]] == [
        c["providerId"] for c in with_geo["data"]
    ]
