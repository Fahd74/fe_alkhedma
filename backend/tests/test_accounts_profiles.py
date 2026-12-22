from copy import deepcopy
from datetime import datetime, timezone
import json
from pathlib import Path

import pytest
from jsonschema import Draft202012Validator, FormatChecker

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService, ProfilePictureNotUsable
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    FirestoreAccountProfileStore,
    ProfileInvariantViolation,
)
from alkhedma_backend.modules.discovery.cursor import DiscoveryCursorCodec
from alkhedma_backend.modules.discovery.projection import MAX_PROVIDER_DISCOVERY_ENTRIES
from alkhedma_backend.modules.discovery.firestore_store import FirestoreDiscoveryStore
from alkhedma_backend.modules.identity_access.service import (
    FirestoreIdentityAccessService,
    IdentityAccessError,
)
from fake_firestore import FakeFirestore, install_transactional_fake


NOW = datetime(2026, 12, 13, 10, 0, tzinfo=timezone.utc)
CUSTOMER_ADDRESS = {
    "governorateId": "gov-cairo",
    "cityArea": "Nasr City",
    "street": "Example Street",
    "buildingNumber": "12",
}
DISCOVERY_CURSOR_KEY = b"discovery-cursor-key-used-by-account-profile-tests"


class IdentityProvider:
    def verify_id_token(self, token):
        if token != "valid-token":
            from alkhedma_backend.infrastructure.firebase import FirebaseTokenError
            raise FirebaseTokenError("invalid")
        return {"uid": "firebase-customer", "role": "provider"}


class CallerStub:
    account_id = "customer-1"
    role = "customer"
    status = "active"
    firebase_uid = "firebase-customer"


class IdentityAccessStub:
    def resolve(self, token):
        if token != "valid-token":
            raise IdentityAccessError(401)
        return CallerStub()


class ProfilePictureValidator:
    def __init__(self, allowed=True):
        self.allowed = allowed
        self.calls = []

    def assert_usable(self, account_id, asset_id, role):
        self.calls.append((account_id, asset_id, role))
        if not self.allowed:
            raise ProfilePictureNotUsable()


@pytest.fixture(autouse=True)
def fake_firestore_transactions(monkeypatch):
    install_transactional_fake(monkeypatch)


def account(role="customer"):
    return {
        "accountId": "customer-1",
        "firebaseUid": "firebase-customer",
        "fullName": "Mona Hassan",
        "email": "mona@example.test",
        "role": role,
        "status": "active",
        "createdAt": NOW,
        "updatedAt": NOW,
        "phoneNumber": "01000000000",
    }


def documents_for(role="customer"):
    profile_collection = "customerProfiles" if role == "customer" else "providerProfiles"
    profile = {"defaultAddress": CUSTOMER_ADDRESS} if role == "customer" else {}
    return {
        ("firebaseUidMappings", "firebase-customer"): {"accountId": "customer-1"},
        ("userAccounts", "customer-1"): account(role),
        (profile_collection, "customer-1"): profile,
    }


AUTH_HEADERS = {"Authorization": "Bearer valid-token"}
MONA_HASSAN_PREFIXES = [
    "m", "mo", "mon", "mona", "mona ", "mona h",
    "mona ha", "mona has", "mona hass", "mona hassa", "mona hassan",
    "h", "ha", "has", "hass", "hassa", "hassan",
]
MONA_UPDATED_PREFIXES = [
    "m", "mo", "mon", "mona", "mona ", "mona u", "mona up",
    "mona upd", "mona upda", "mona updat", "mona update", "mona updated",
    "u", "up", "upd", "upda", "updat", "update", "updated",
]


def discovery_entry(provider_id, governorate_id, **overrides):
    entry = {
        "providerId": provider_id,
        "governorateId": governorate_id,
        "serviceCategoryId": "cat-plumbing",
        "providerName": "Mona Hassan",
        "nameSearchPrefixes": list(MONA_HASSAN_PREFIXES),
        "profilePictureMediaAssetId": "media-old",
        "startingPricePiastres": 30000,
        "averageRating": 4.5,
        "reviewCount": 3,
        "hasReviews": True,
        "updatedAt": NOW,
    }
    entry.update(overrides)
    return entry


def provider_documents(*, projections=()):
    documents = documents_for("provider")
    documents[("userAccounts", "customer-1")]["profilePictureMediaAssetId"] = "media-old"
    for entry in projections:
        documents[("providerDiscoveryEntries", f"{entry['providerId']}_{entry['governorateId']}")] = entry
    return documents


def discovery_card(db, provider_id):
    store = FirestoreDiscoveryStore(db, DiscoveryCursorCodec(DISCOVERY_CURSOR_KEY))
    return store.get_provider_entry(provider_id)


def build_client(db, *, validator=None):
    class TestConfig:
        APP_ENV = "test"
        LOG_LEVEL = "ERROR"
        SECRET_KEY = "test-only"
        IDENTITY_ACCESS_SERVICE = FirestoreIdentityAccessService(db, IdentityProvider())
        ACCOUNT_PROFILE_SERVICE = AccountProfileService(
            FirestoreAccountProfileStore(db), profile_picture_validator=validator
        )
        PROVIDER_MANAGEMENT_SERVICE = object()
        NOTIFICATION_SERVICE = object()

    return create_app(TestConfig).test_client()


def _resolve_openapi_schema(value, document):
    if isinstance(value, list):
        return [_resolve_openapi_schema(item, document) for item in value]
    if not isinstance(value, dict):
        return value
    reference = value.get("$ref")
    if reference is not None:
        if not reference.startswith("#/"):
            raise AssertionError(f"Unexpected non-local OpenAPI reference: {reference}")
        target = document
        for part in reference[2:].split("/"):
            target = target[part]
        return _resolve_openapi_schema(target, document)
    return {key: _resolve_openapi_schema(child, document) for key, child in value.items()}


def test_identity_access_uses_firebase_uid_mapping_and_firestore_role():
    db = FakeFirestore(documents_for("customer"))
    caller = FirestoreIdentityAccessService(db, IdentityProvider()).resolve("valid-token")

    assert caller.account_id == "customer-1"
    assert caller.role == "customer"
    assert caller.firebase_uid == "firebase-customer"


def test_identity_access_rejects_invalid_token_and_unmapped_uid():
    db = FakeFirestore(documents_for())
    service = FirestoreIdentityAccessService(db, IdentityProvider())
    with pytest.raises(IdentityAccessError) as invalid:
        service.resolve("bad-token")
    assert invalid.value.status_code == 401

    del db.documents[("firebaseUidMappings", "firebase-customer")]
    with pytest.raises(IdentityAccessError) as unmapped:
        service.resolve("valid-token")
    assert unmapped.value.status_code == 403

    db.documents[("firebaseUidMappings", "firebase-customer")] = {"accountId": "someone-else"}
    db.documents[("userAccounts", "someone-else")] = {
        **account(), "accountId": "someone-else", "firebaseUid": "different-firebase-uid"
    }
    with pytest.raises(IdentityAccessError) as wrong_owner:
        service.resolve("valid-token")
    assert wrong_owner.value.status_code == 403


def test_current_account_read_returns_only_contract_fields_and_own_private_phone():
    client = build_client(FakeFirestore(documents_for()))
    response = client.get("/api/v1/accounts/me", headers={"Authorization": "Bearer valid-token"})

    assert response.status_code == 200
    assert response.get_json()["data"] == {
        "accountId": "customer-1",
        "fullName": "Mona Hassan",
        "email": "mona@example.test",
        "phoneNumber": "01000000000",
        "role": "customer",
        "status": "active",
        "createdAt": "2026-12-13T10:00:00Z",
        "updatedAt": "2026-12-13T10:00:00Z",
    }
    assert "firebaseUid" not in response.get_json()["data"]
    assert response.get_json()["meta"]["requestId"]


def test_account_and_role_profile_responses_match_openapi_dtos():
    document = json.loads((Path(__file__).parents[2] / "docs/api/openapi.json").read_text())
    client = build_client(FakeFirestore(documents_for()))
    headers = {"Authorization": "Bearer valid-token"}
    account_response = client.get("/api/v1/accounts/me", headers=headers).get_json()
    account_patch_response = client.patch(
        "/api/v1/accounts/me", json={"fullName": "Mona Updated"}, headers=headers
    ).get_json()
    profile_response = client.get("/api/v1/accounts/me/profile", headers=headers).get_json()
    profile_patch_response = client.patch(
        "/api/v1/accounts/me/profile",
        json={"defaultAddress": CUSTOMER_ADDRESS},
        headers=headers,
    ).get_json()

    for name, response in (
        ("getMyAccountResponse", account_response),
        ("patchMyAccountResponse", account_patch_response),
        ("getMyProfileResponse", profile_response),
        ("patchMyProfileResponse", profile_patch_response),
    ):
        schema = _resolve_openapi_schema(document["components"]["schemas"][name], document)
        Draft202012Validator(schema, format_checker=FormatChecker()).validate(response)


def test_shared_account_patch_rejects_role_email_and_unknown_fields():
    db = FakeFirestore(documents_for())
    client = build_client(db)
    response = client.patch(
        "/api/v1/accounts/me",
        json={"role": "provider", "email": "other@example.test"},
        headers={"Authorization": "Bearer valid-token"},
    )

    assert response.status_code == 422
    assert db.documents[("userAccounts", "customer-1")] == account()


def test_account_routes_fail_closed_when_role_profile_invariant_is_broken():
    documents = documents_for()
    documents[("providerProfiles", "customer-1")] = {"bio": "unexpected"}
    db = FakeFirestore(documents)
    client = build_client(db)
    headers = {"Authorization": "Bearer valid-token"}

    read = client.get("/api/v1/accounts/me", headers=headers)
    update = client.patch("/api/v1/accounts/me", json={"fullName": "Changed"}, headers=headers)

    assert read.status_code == 403
    assert update.status_code == 403
    assert db.documents[("userAccounts", "customer-1")]["fullName"] == "Mona Hassan"


def test_shared_account_patch_updates_owned_fields_and_clears_optional_phone():
    db = FakeFirestore(documents_for())
    client = build_client(db)
    response = client.patch(
        "/api/v1/accounts/me",
        json={"fullName": "Mona Ali", "phoneNumber": None},
        headers={"Authorization": "Bearer valid-token"},
    )

    assert response.status_code == 200
    assert response.get_json()["data"]["fullName"] == "Mona Ali"
    assert "phoneNumber" not in response.get_json()["data"]
    stored = db.documents[("userAccounts", "customer-1")]
    assert stored["fullName"] == "Mona Ali"
    assert "phoneNumber" not in stored
    assert stored["updatedAt"] > NOW


def test_customer_profile_read_patch_and_delete_default_address():
    db = FakeFirestore(documents_for())
    client = build_client(db)
    headers = {"Authorization": "Bearer valid-token"}
    read = client.get("/api/v1/accounts/me/profile", headers=headers)
    assert read.status_code == 200
    assert read.get_json()["data"] == {"defaultAddress": CUSTOMER_ADDRESS}

    changed = {**CUSTOMER_ADDRESS, "floorApartment": "4/7"}
    updated = client.patch("/api/v1/accounts/me/profile", json={"defaultAddress": changed}, headers=headers)
    assert updated.status_code == 200
    assert updated.get_json()["data"] == {"defaultAddress": changed}

    deleted = client.patch("/api/v1/accounts/me/profile", json={"defaultAddress": None}, headers=headers)
    assert deleted.status_code == 200
    assert deleted.get_json()["data"] == {"defaultAddress": None}
    assert db.documents[("customerProfiles", "customer-1")]["defaultAddress"] is None


def test_profile_patch_requires_complete_address_and_rejects_provider_fields_for_customer():
    client = build_client(FakeFirestore(documents_for()))
    headers = {"Authorization": "Bearer valid-token"}
    partial = client.patch("/api/v1/accounts/me/profile", json={"defaultAddress": {"cityArea": "Nasr City"}}, headers=headers)
    wrong_role_field = client.patch("/api/v1/accounts/me/profile", json={"bio": "Not writable by Customer"}, headers=headers)

    assert partial.status_code == 422
    assert "defaultAddress.governorateId" in partial.get_json()["error"]["details"]["fieldErrors"]
    assert wrong_role_field.status_code == 422


def test_provider_profile_patch_updates_only_provider_profile_fields():
    db = FakeFirestore(documents_for("provider"))
    client = build_client(db)
    response = client.patch(
        "/api/v1/accounts/me/profile",
        json={"bio": "Licensed plumber", "yearsOfExperience": 8},
        headers={"Authorization": "Bearer valid-token"},
    )

    assert response.status_code == 200
    assert response.get_json()["data"] == {"bio": "Licensed plumber", "yearsOfExperience": 8}
    assert db.documents[("providerProfiles", "customer-1")] == {
        "bio": "Licensed plumber", "yearsOfExperience": 8
    }
    assert "bio" not in db.documents[("userAccounts", "customer-1")]


def test_provider_profile_rejects_customer_address_and_invalid_experience():
    client = build_client(FakeFirestore(documents_for("provider")))
    headers = {"Authorization": "Bearer valid-token"}
    address = client.patch("/api/v1/accounts/me/profile", json={"defaultAddress": CUSTOMER_ADDRESS}, headers=headers)
    experience = client.patch("/api/v1/accounts/me/profile", json={"yearsOfExperience": True}, headers=headers)

    assert address.status_code == 422
    assert experience.status_code == 422


def test_profile_photo_requires_authorized_media_reference_and_does_not_store_unverified_id():
    db = FakeFirestore(documents_for())
    unconfigured = build_client(db).patch(
        "/api/v1/accounts/me",
        json={"profilePictureMediaAssetId": "media-1"},
        headers={"Authorization": "Bearer valid-token"},
    )
    assert unconfigured.status_code == 503

    denied = build_client(db, validator=ProfilePictureValidator(allowed=False)).patch(
        "/api/v1/accounts/me",
        json={"profilePictureMediaAssetId": "media-1"},
        headers={"Authorization": "Bearer valid-token"},
    )

    assert denied.status_code == 404
    assert "profilePictureMediaAssetId" not in db.documents[("userAccounts", "customer-1")]

    validator = ProfilePictureValidator()
    allowed = build_client(db, validator=validator).patch(
        "/api/v1/accounts/me",
        json={"profilePictureMediaAssetId": "media-1"},
        headers={"Authorization": "Bearer valid-token"},
    )
    assert allowed.status_code == 200
    assert db.documents[("userAccounts", "customer-1")]["profilePictureMediaAssetId"] == "media-1"
    assert validator.calls == [("customer-1", "media-1", "customer")]


@pytest.mark.parametrize(
    ("fields", "expected_name", "expected_picture", "expected_prefixes"),
    [
        (
            {"fullName": "Mona Updated"},
            "Mona Updated",
            "media-old",
            MONA_UPDATED_PREFIXES,
        ),
        (
            {"profilePictureMediaAssetId": "media-new"},
            "Mona Hassan",
            "media-new",
            MONA_HASSAN_PREFIXES,
        ),
    ],
    ids=("provider-name", "provider-profile-picture"),
)
def test_provider_account_patch_refreshes_all_discovery_cards_in_same_transaction(
    fields, expected_name, expected_picture, expected_prefixes
):
    projections = [
        discovery_entry("customer-1", "gov-cairo"),
        discovery_entry("customer-1", "gov-giza", providerName="Mona Hassan"),
    ]
    db = FakeFirestore(provider_documents(projections=projections))
    validator = ProfilePictureValidator()
    client = build_client(db, validator=validator)

    response = client.patch(
        "/api/v1/accounts/me",
        json=fields,
        headers=AUTH_HEADERS,
    )

    assert response.status_code == 200
    source = db.documents[("userAccounts", "customer-1")]
    assert source["fullName"] == expected_name
    if "profilePictureMediaAssetId" in fields:
        assert source["profilePictureMediaAssetId"] == expected_picture
        assert validator.calls == [("customer-1", "media-new", "provider")]

    for governorate_id in ("gov-cairo", "gov-giza"):
        projection = db.documents[("providerDiscoveryEntries", f"customer-1_{governorate_id}")]
        assert projection["providerName"] == expected_name
        assert projection["nameSearchPrefixes"] == expected_prefixes
        assert projection["profilePictureMediaAssetId"] == expected_picture
        assert projection["serviceCategoryId"] == "cat-plumbing"
        assert projection["startingPricePiastres"] == 30000
        assert projection["averageRating"] == 4.5
        assert projection["reviewCount"] == 3

    # Exercise the Discovery read path after the account transaction committed.
    card = discovery_card(db, "customer-1")
    assert card["providerName"] == expected_name
    assert card["nameSearchPrefixes"] == expected_prefixes
    assert card["profilePictureMediaAssetId"] == expected_picture

    # The source account and each covered card are writes in the same Firestore transaction.
    assert len(db.transactions) == 1
    written_keys = {key for operation, key, _value in db.transactions[0]._writes if operation == "update"}
    assert written_keys == {
        ("userAccounts", "customer-1"),
        ("providerDiscoveryEntries", "customer-1_gov-cairo"),
        ("providerDiscoveryEntries", "customer-1_gov-giza"),
    }


def test_provider_name_update_succeeds_when_no_discovery_cards_exist():
    db = FakeFirestore(provider_documents())
    client = build_client(db)

    response = client.patch(
        "/api/v1/accounts/me",
        json={"fullName": "Mona Updated"},
        headers=AUTH_HEADERS,
    )

    assert response.status_code == 200
    assert db.documents[("userAccounts", "customer-1")]["fullName"] == "Mona Updated"
    assert not any(key[0] == "providerDiscoveryEntries" for key in db.documents)
    assert [(operation, key) for operation, key, _ in db.transactions[0]._writes] == [
        ("update", ("userAccounts", "customer-1"))
    ]


def test_provider_picture_clear_removes_source_and_clears_discovery_card():
    db = FakeFirestore(provider_documents(projections=[discovery_entry("customer-1", "gov-cairo")]))
    client = build_client(db)

    response = client.patch(
        "/api/v1/accounts/me",
        json={"profilePictureMediaAssetId": None},
        headers=AUTH_HEADERS,
    )

    assert response.status_code == 200
    source = db.documents[("userAccounts", "customer-1")]
    assert "profilePictureMediaAssetId" not in source
    projection = db.documents[("providerDiscoveryEntries", "customer-1_gov-cairo")]
    assert projection["profilePictureMediaAssetId"] is None
    assert discovery_card(db, "customer-1")["profilePictureMediaAssetId"] is None


def test_provider_discovery_query_is_bounded_and_fails_closed_on_invalid_fanout():
    projections = [
        discovery_entry("customer-1", f"gov-{index}")
        for index in range(MAX_PROVIDER_DISCOVERY_ENTRIES + 1)
    ]
    db = FakeFirestore(provider_documents(projections=projections))
    client = build_client(db)

    response = client.patch(
        "/api/v1/accounts/me",
        json={"fullName": "Mona Updated"},
        headers=AUTH_HEADERS,
    )

    assert response.status_code == 503
    assert db.documents[("userAccounts", "customer-1")]["fullName"] == "Mona Hassan"
    assert len(db.transactions[0]._writes) == 0


def test_role_profile_invariant_rejects_account_with_both_profiles():
    documents = documents_for()
    documents[("providerProfiles", "customer-1")] = {"bio": "wrong profile"}
    store = FirestoreAccountProfileStore(FakeFirestore(documents))

    with pytest.raises(ProfileInvariantViolation):
        store.get_profile("customer-1", "customer")


def test_protected_account_route_requires_bearer_token():
    response = build_client(FakeFirestore(documents_for())).get("/api/v1/accounts/me")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "UNAUTHENTICATED"


def test_account_patch_rejects_whitespace_name_phone_and_empty_picture_id():
    client = build_client(FakeFirestore(documents_for()))
    response = client.patch(
        "/api/v1/accounts/me",
        json={
            "fullName": "   ",
            "phoneNumber": "   ",
            "profilePictureMediaAssetId": "",
        },
        headers=AUTH_HEADERS,
    )

    assert response.status_code == 422
    fields = response.get_json()["error"]["details"]["fieldErrors"]
    assert "fullName" in fields
    assert "phoneNumber" in fields
    assert "profilePictureMediaAssetId" in fields


def test_account_patch_stores_the_trimmed_values_it_validates():
    db = FakeFirestore(documents_for())
    validator = ProfilePictureValidator()
    client = build_client(db, validator=validator)
    response = client.patch(
        "/api/v1/accounts/me",
        json={
            "fullName": "  " + "a" * 96 + "  ",
            "phoneNumber": "  01012345678  ",
            "profilePictureMediaAssetId": "  media-1  ",
        },
        headers=AUTH_HEADERS,
    )

    assert response.status_code == 200
    stored = db.documents[("userAccounts", "customer-1")]
    assert stored["fullName"] == "a" * 96
    assert stored["phoneNumber"] == "01012345678"
    assert stored["profilePictureMediaAssetId"] == "media-1"
    assert validator.calls == [("customer-1", "media-1", "customer")]


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("fullName", "  " + "a" * 100 + "  "),
        ("phoneNumber", "  " + "1" * 32 + "  "),
        ("profilePictureMediaAssetId", "  " + "a" * 128 + "  "),
    ],
)
def test_account_patch_rejects_wire_values_over_openapi_max_length(field, value):
    db = FakeFirestore(documents_for())
    before = deepcopy(db.documents)
    validator = ProfilePictureValidator()
    client = build_client(db, validator=validator)
    payload = {field: value}
    contract = json.loads(
        (Path(__file__).resolve().parents[2] / "docs/api/openapi.json").read_text()
    )
    assert not Draft202012Validator(
        contract["components"]["schemas"]["AccountPatch"]
    ).is_valid(payload)

    response = client.patch("/api/v1/accounts/me", json=payload, headers=AUTH_HEADERS)

    assert response.status_code == 422
    assert response.get_json()["error"]["details"]["fieldErrors"][field] == [
        "invalid_length"
    ]
    assert db.documents == before
    assert validator.calls == []


def test_profile_picture_transactional_validator_rejects_false_return():
    from flask import Flask
    from alkhedma_backend import _ProfilePictureMediaValidator
    from alkhedma_backend.application.accounts_profiles import ProfilePictureNotUsable

    class FakeMediaService:
        def __init__(self, result):
            self._result = result

        def assert_usable_in_transaction(self, tx, media_asset_id, owner_account_id, role):
            assert media_asset_id == "media-1"
            assert owner_account_id == "customer-1"
            assert role == "customer"
            return self._result

    app = Flask(__name__)
    validator = _ProfilePictureMediaValidator(app)

    app.extensions["media_service"] = FakeMediaService(False)
    with pytest.raises(ProfilePictureNotUsable):
        validator.assert_usable_in_transaction(object(), "customer-1", "media-1", "customer")

    app.extensions["media_service"] = FakeMediaService(True)
    validator.assert_usable_in_transaction(object(), "customer-1", "media-1", "customer")
