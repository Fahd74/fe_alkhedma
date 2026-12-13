"""Provider API authorization, status codes, and Accounts & Profiles integration."""

import pytest

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService
from alkhedma_backend.application.provider_management import ProviderManagementService
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import FirestoreProviderProfileStore
from alkhedma_backend.modules.identity_access.service import Caller, IdentityAccessError
from alkhedma_backend.modules.provider_management.firestore_store import FirestoreProviderManagementStore
from fake_firestore import FakeFirestore, install_transactional_fake


class TestIdentityAccess:
    def resolve(self, token):
        if token == "provider-token":
            return Caller("provider-1", "provider", "active", "uid-1")
        if token == "customer-token":
            return Caller("customer-1", "customer", "active", "uid-2")
        if token == "other-provider-token":
            return Caller("provider-2", "provider", "active", "uid-3")
        raise IdentityAccessError("UNAUTHENTICATED", 401)


def build_app(monkeypatch):
    install_transactional_fake(monkeypatch)
    db = FakeFirestore({
        ("userAccounts", "provider-1"): {
            "accountId": "provider-1",
            "firebaseUid": "uid-1",
            "role": "provider",
            "status": "active",
            "fullName": "Amir Hassan",
        },
        ("providerProfiles", "provider-1"): {},
        ("userAccounts", "provider-2"): {
            "accountId": "provider-2",
            "firebaseUid": "uid-3",
            "role": "provider",
            "status": "active",
            "fullName": "Other Provider",
        },
        ("providerProfiles", "provider-2"): {},
    })

    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "CRITICAL"
        SECRET_KEY = "test-only"
        IDENTITY_ACCESS_SERVICE = TestIdentityAccess()
        PROVIDER_MANAGEMENT_SERVICE = ProviderManagementService(
            FirestoreProviderManagementStore(db)
        )
        ACCOUNT_PROFILE_SERVICE = AccountProfileService(FirestoreProviderProfileStore(db))

    return create_app(TestConfig), db


def test_provider_service_coverage_and_schedule_routes_follow_openapi_shapes(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    auth = {"Authorization": "Bearer provider-token", "X-Request-ID": "provider-api-1"}

    service_response = client.put(
        "/api/v1/provider-services/me",
        json={"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000},
        headers=auth,
    )
    coverage_response = client.put(
        "/api/v1/provider-coverage/me",
        json={"governorateIds": ["gov-cairo"]},
        headers=auth,
    )
    schedule_response = client.put(
        "/api/v1/provider-schedule/me",
        json={"workingDays": [{"weekday": 1, "periods": [
            {"startTime": "09:00", "endTime": "17:00"},
        ]}]},
        headers=auth,
    )

    assert service_response.status_code == 200
    assert service_response.get_json() == {
        "data": {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000},
        "meta": {"requestId": "provider-api-1"},
    }
    assert coverage_response.get_json()["data"] == {"governorateIds": ["gov-cairo"]}
    assert schedule_response.get_json()["data"] == {"workingDays": [{
        "weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}],
    }]}
    assert client.get("/api/v1/provider-services/me", headers=auth).get_json()["data"] == service_response.get_json()["data"]
    assert db.documents[("providerDiscoveryEntries", "provider-1_gov-cairo")]["providerName"] == "Amir Hassan"


def test_provider_schedule_rejects_different_periods_with_validation_error(monkeypatch):
    app, _ = build_app(monkeypatch)
    response = app.test_client().put(
        "/api/v1/provider-schedule/me",
        json={"workingDays": [
            {"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "12:00"}]},
            {"weekday": 2, "periods": [{"startTime": "10:00", "endTime": "12:00"}]},
        ]},
        headers={"Authorization": "Bearer provider-token"},
    )
    assert response.status_code == 422
    assert response.get_json()["error"]["code"] == "VALIDATION_ERROR"
    assert "periods_must_match_all_working_days" in response.get_json()["error"]["details"]["fieldErrors"]["workingDays[1].periods"]


def test_profile_patch_uses_accounts_route_and_clears_nullable_fields(monkeypatch):
    app, db = build_app(monkeypatch)
    client = app.test_client()
    headers = {"Authorization": "Bearer provider-token"}

    patch = client.patch(
        "/api/v1/accounts/me/profile",
        json={"bio": "Experienced plumber", "yearsOfExperience": 12},
        headers=headers,
    )
    assert patch.status_code == 200
    assert patch.get_json()["data"] == {"bio": "Experienced plumber", "yearsOfExperience": 12}
    assert db.documents[("providerProfiles", "provider-1")] == {
        "bio": "Experienced plumber", "yearsOfExperience": 12,
    }

    no_change = client.patch("/api/v1/accounts/me/profile", json={}, headers=headers)
    assert no_change.status_code == 200
    assert no_change.get_json()["data"] == patch.get_json()["data"]

    cleared = client.patch(
        "/api/v1/accounts/me/profile", json={"bio": None}, headers=headers
    )
    assert cleared.status_code == 200
    assert cleared.get_json()["data"] == {"yearsOfExperience": 12}
    assert "bio" not in db.documents[("providerProfiles", "provider-1")]
    assert client.get("/api/v1/accounts/me/profile", headers=headers).get_json()["data"] == {
        "yearsOfExperience": 12,
    }


def test_profile_patch_rejects_fields_outside_provider_profile_contract(monkeypatch):
    app, db = build_app(monkeypatch)
    before = dict(db.documents[("providerProfiles", "provider-1")])
    response = app.test_client().patch(
        "/api/v1/accounts/me/profile",
        json={"role": "provider", "phoneNumber": "01000000000"},
        headers={"Authorization": "Bearer provider-token"},
    )
    assert response.status_code == 422
    assert response.get_json()["error"]["code"] == "VALIDATION_ERROR"
    assert db.documents[("providerProfiles", "provider-1")] == before


@pytest.mark.parametrize("headers, expected", [({}, 401), ({"Authorization": "Bearer customer-token"}, 403)])
def test_provider_write_rejects_missing_auth_and_wrong_role(monkeypatch, headers, expected):
    app, db = build_app(monkeypatch)
    response = app.test_client().put(
        "/api/v1/provider-services/me",
        json={"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000},
        headers=headers,
    )
    assert response.status_code == expected
    assert not any(collection == "providerServices" for collection, _ in db.documents)


def test_provider_endpoint_only_changes_records_owned_by_the_authenticated_account(monkeypatch):
    app, db = build_app(monkeypatch)
    response = app.test_client().put(
        "/api/v1/provider-services/me",
        json={"serviceCategoryId": "cat-electrical", "startingPricePiastres": 50000},
        headers={"Authorization": "Bearer other-provider-token"},
    )
    assert response.status_code == 200
    assert ("providerServices", "provider-2") in db.documents
    assert ("providerServices", "provider-1") not in db.documents
