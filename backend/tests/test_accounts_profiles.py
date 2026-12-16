from copy import deepcopy
from datetime import datetime, timezone
import json
from pathlib import Path

import pytest
from jsonschema import Draft202012Validator, FormatChecker
from firebase_admin import firestore

from alkhedma_backend import create_app
from alkhedma_backend.application.accounts_profiles import AccountProfileService, ProfilePictureNotUsable
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    FirestoreAccountProfileStore,
    ProfileInvariantViolation,
)
from alkhedma_backend.modules.identity_access.service import (
    FirestoreIdentityAccessService,
    IdentityAccessError,
)


NOW = datetime(2026, 12, 13, 10, 0, tzinfo=timezone.utc)
CUSTOMER_ADDRESS = {
    "governorateId": "gov-cairo",
    "cityArea": "Nasr City",
    "street": "Example Street",
    "buildingNumber": "12",
}


class Snapshot:
    def __init__(self, data):
        self._data = deepcopy(data)
        self.exists = data is not None

    def to_dict(self):
        return deepcopy(self._data)


class Ref:
    def __init__(self, db, key):
        self.db = db
        self.key = key

    def get(self, transaction=None):
        return Snapshot(self.db.documents.get(self.key))


class Collection:
    def __init__(self, db, name):
        self.db = db
        self.name = name

    def document(self, document_id):
        return Ref(self.db, (self.name, document_id))


class Transaction:
    def __init__(self, db):
        self.db = db

    def update(self, ref, fields):
        document = self.db.documents[ref.key]
        for key, value in fields.items():
            if value is firestore.DELETE_FIELD:
                document.pop(key, None)
            else:
                document[key] = deepcopy(value)


class FakeFirestore:
    def __init__(self, documents=None):
        self.documents = deepcopy(documents or {})

    def collection(self, name):
        return Collection(self, name)

    def transaction(self):
        return Transaction(self)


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

    def assert_usable(self, account_id, asset_id):
        self.calls.append((account_id, asset_id))
        if not self.allowed:
            raise ProfilePictureNotUsable()


@pytest.fixture(autouse=True)
def fake_firestore_transactions(monkeypatch):
    monkeypatch.setattr(firestore, "transactional", lambda callback: callback)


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
    assert validator.calls == [("customer-1", "media-1")]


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
