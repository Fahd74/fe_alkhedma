"""Discovery API contract, authorization, pagination, and privacy checks."""

import json
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker

from alkhedma_backend import create_app
from alkhedma_backend.application.discovery import DiscoveryService
from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.identity_access.service import Caller, IdentityAccessError
from alkhedma_backend.reference_data import load_reference_catalogue


class IdentityAccessStub:
    def resolve(self, token):
        if token != "valid-token":
            raise IdentityAccessError(401)
        return Caller("customer-1", "customer", "active", "firebase-customer")


class DiscoveryRepositoryStub:
    def __init__(self):
        self.rows = [
            {
                "providerId": "provider-1",
                "providerName": "Ali Hassan",
                "serviceCategoryId": "cat-plumbing",
                "startingPricePiastres": 35000,
                "averageRating": None,
                "reviewCount": 0,
                "hasReviews": False,
                "profilePictureMediaAssetId": "media-profile-1",
            }
        ]
        self.last_query = None

    def search_providers(self, **kwargs):
        self.last_query = kwargs
        return self.rows, {"nextCursor": None, "hasMore": False}

    def get_provider_entry(self, provider_id):
        if provider_id != "provider-1":
            return None
        return {
            "providerId": provider_id,
            "averageRating": None,
            "reviewCount": 0,
            "hasReviews": False,
        }


class AccountsStub:
    def get_account(self, account_id):
        return {
            "accountId": account_id,
            "role": "provider",
            "fullName": "Ali Hassan",
            "email": "private@example.test",
            "phoneNumber": "01000000000",
            "profilePictureMediaAssetId": "media-profile-1",
        }

    def get_profile(self, account_id, role):
        return {"bio": "Licensed plumber", "yearsOfExperience": 8}


class ProviderManagementStub:
    def get_service(self, provider_id):
        return {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 35000}

    def get_coverage(self, provider_id):
        return {"governorateIds": ["gov-cairo", "gov-giza"]}

    def get_schedule(self, provider_id):
        return {"workingDays": [{
            "weekday": 1,
            "periods": [{"startTime": "09:00", "endTime": "17:00"}],
        }]}


def build_app(accounts=None):
    repository = DiscoveryRepositoryStub()
    codec = DiscoveryCursorCodec(b"d" * 32)
    service = DiscoveryService(
        repository,
        load_reference_catalogue(),
        accounts or AccountsStub(),
        ProviderManagementStub(),
        codec,
    )

    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "CRITICAL"
        SECRET_KEY = "test-only"
        IDENTITY_ACCESS_SERVICE = IdentityAccessStub()
        ACCOUNT_PROFILE_SERVICE = AccountsStub()
        PROVIDER_MANAGEMENT_SERVICE = ProviderManagementStub()
        DISCOVERY_SERVICE = service
        NOTIFICATION_SERVICE = object()

    return create_app(TestConfig), repository


def _resolve_schema(value, document):
    if isinstance(value, list):
        return [_resolve_schema(item, document) for item in value]
    if not isinstance(value, dict):
        return value
    reference = value.get("$ref")
    if reference is not None:
        target = document
        for part in reference[2:].split("/"):
            target = target[part]
        return _resolve_schema(target, document)
    return {key: _resolve_schema(child, document) for key, child in value.items()}


def _assert_response_matches(document, response, name):
    schema = _resolve_schema(document["components"]["schemas"][name], document)
    validator = Draft202012Validator(schema, format_checker=FormatChecker())
    assert list(validator.iter_errors(response)) == []


def test_provider_search_follows_openapi_and_combines_approved_filters():
    app, repository = build_app()
    response = app.test_client().get(
        "/api/v1/discovery/providers?governorateId=gov-cairo&serviceCategoryId=cat-plumbing"
        "&name=%20ALI%20&sortBy=startingPrice&limit=10",
        headers={"Authorization": "Bearer valid-token", "X-Request-ID": "discovery-search-1"},
    )

    assert response.status_code == 200
    assert repository.last_query == {
        "governorate_id": "gov-cairo",
        "service_category_id": "cat-plumbing",
        "name_prefix": "ali",
        "sort_by": "startingPrice",
        "limit": 10,
        "cursor": None,
    }
    payload = response.get_json()
    assert payload["meta"]["requestId"] == "discovery-search-1"
    assert payload["pagination"] == {"nextCursor": None, "hasMore": False}
    assert payload["data"][0] == {
        "providerId": "provider-1",
        "providerName": "Ali Hassan",
        "profilePictureMediaAssetId": "media-profile-1",
        "serviceCategory": {"id": "cat-plumbing", "name": "Plumbing"},
        "startingPricePiastres": 35000,
        "averageRating": None,
        "reviewCount": 0,
        "hasReviews": False,
    }
    assert "phoneNumber" not in payload["data"][0]
    assert "email" not in payload["data"][0]

    document = json.loads((Path(__file__).parents[2] / "docs/api/openapi.json").read_text())
    _assert_response_matches(document, payload, "searchProvidersResponse")


def test_provider_details_returns_only_contract_fields_and_owner_data():
    app, _ = build_app()
    response = app.test_client().get(
        "/api/v1/discovery/providers/provider-1",
        headers={"Authorization": "Bearer valid-token"},
    )

    assert response.status_code == 200
    payload = response.get_json()
    assert payload["data"] == {
        "providerId": "provider-1",
        "providerName": "Ali Hassan",
        "profilePictureMediaAssetId": "media-profile-1",
        "bio": "Licensed plumber",
        "yearsOfExperience": 8,
        "service": {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 35000},
        "governorates": [
            {"id": "gov-cairo", "name": "Cairo"},
            {"id": "gov-giza", "name": "Giza"},
        ],
        "workingDays": [{
            "weekday": 1,
            "periods": [{"startTime": "09:00", "endTime": "17:00"}],
        }],
        "averageRating": None,
        "reviewCount": 0,
        "hasReviews": False,
    }
    assert "email" not in payload["data"]
    assert "phoneNumber" not in payload["data"]
    assert "address" not in payload["data"]

    document = json.loads((Path(__file__).parents[2] / "docs/api/openapi.json").read_text())
    _assert_response_matches(document, payload, "getProviderDetailsResponse")


def test_reference_lists_are_paginated_and_keep_opaque_cursor():
    app, _ = build_app()
    client = app.test_client()
    headers = {"Authorization": "Bearer valid-token"}
    first = client.get("/api/v1/discovery/governorates?limit=10", headers=headers).get_json()
    cursor = first["pagination"]["nextCursor"]
    assert cursor
    assert "gov-cairo" not in cursor

    second = client.get(
        f"/api/v1/discovery/governorates?limit=10&cursor={cursor}", headers=headers
    ).get_json()
    first_ids = {item["id"] for item in first["data"]}
    second_ids = {item["id"] for item in second["data"]}
    assert len(first["data"]) == 10
    assert len(second["data"]) == 10
    assert not first_ids.intersection(second_ids)

    categories = client.get(
        "/api/v1/discovery/service-categories?limit=50", headers=headers
    ).get_json()
    assert len(categories["data"]) == 10
    assert categories["pagination"] == {"nextCursor": None, "hasMore": False}

    document = json.loads((Path(__file__).parents[2] / "docs/api/openapi.json").read_text())
    _assert_response_matches(document, first, "listGovernoratesResponse")
    _assert_response_matches(document, categories, "listServiceCategoriesResponse")


def test_discovery_requires_auth_and_rejects_invalid_filters():
    app, _ = build_app()
    client = app.test_client()

    assert client.get("/api/v1/discovery/providers?governorateId=gov-cairo").status_code == 401
    assert client.get(
        "/api/v1/discovery/providers?governorateId=gov-cairo",
        headers={"Authorization": "Bearer invalid-token"},
    ).status_code == 401

    headers = {"Authorization": "Bearer valid-token"}
    missing_governorate = client.get("/api/v1/discovery/providers", headers=headers)
    assert missing_governorate.status_code == 422
    assert missing_governorate.get_json()["error"]["details"]["fieldErrors"]["governorateId"] == ["required"]

    invalid_category = client.get(
        "/api/v1/discovery/providers?governorateId=gov-cairo&serviceCategoryId=unknown",
        headers=headers,
    )
    assert invalid_category.status_code == 422
    assert invalid_category.get_json()["error"]["details"]["fieldErrors"]["serviceCategoryId"] == ["unknown_reference"]

    invalid_sort = client.get(
        "/api/v1/discovery/providers?governorateId=gov-cairo&sortBy=distance",
        headers=headers,
    )
    assert invalid_sort.status_code == 422
    assert "requestId" in invalid_sort.get_json()["meta"]


def test_missing_or_incomplete_provider_details_return_not_found():
    app, _ = build_app()
    client = app.test_client()
    headers = {"Authorization": "Bearer valid-token"}
    assert client.get("/api/v1/discovery/providers/unknown", headers=headers).status_code == 404


def test_provider_details_with_deleted_account_return_not_found():
    class DeletedAccountStub(AccountsStub):
        def get_account(self, account_id):
            return None

    app, _ = build_app(accounts=DeletedAccountStub())
    response = app.test_client().get(
        "/api/v1/discovery/providers/provider-1",
        headers={"Authorization": "Bearer valid-token"},
    )
    assert response.status_code == 404
    assert response.get_json()["error"]["code"] == "NOT_FOUND"


def test_discovery_search_invalid_cursor_is_400_but_unknown_governorate_is_422():
    # The repository raises DiscoveryQueryError for a tampered cursor and
    # for a cursor minted for a different query; the service maps both to a
    # cursor-only validation error, which the contract answers with 400.
    from alkhedma_backend.modules.discovery.firestore_store import DiscoveryQueryError

    app, repository = build_app()
    client = app.test_client()
    headers = {"Authorization": "Bearer valid-token"}

    def reject_cursor(**kwargs):
        raise DiscoveryQueryError("invalid_cursor")

    repository.search_providers = reject_cursor
    for cursor in ("tampered", "minted-for-another-query"):
        response = client.get(
            f"/api/v1/discovery/providers?governorateId=gov-cairo&cursor={cursor}",
            headers=headers,
        )
        assert response.status_code == 400
        assert response.get_json()["error"]["code"] == "INVALID_REQUEST"
        assert response.get_json()["error"]["details"]["fieldErrors"] == {
            "cursor": ["invalid_cursor"]
        }

    unknown = client.get(
        "/api/v1/discovery/providers?governorateId=gov-unknown", headers=headers
    )
    assert unknown.status_code == 422
    assert unknown.get_json()["error"]["code"] == "VALIDATION_ERROR"

    # Reference-list cursors keep the same 400 contract.
    bad_list_cursor = client.get(
        "/api/v1/discovery/governorates?cursor=tampered", headers=headers
    )
    assert bad_list_cursor.status_code == 400
    assert bad_list_cursor.get_json()["error"]["code"] == "INVALID_REQUEST"
