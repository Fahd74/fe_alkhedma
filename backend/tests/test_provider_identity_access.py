"""Firebase UID to trusted active account and role enforcement."""

import pytest

from alkhedma_backend.infrastructure.firebase import FirebaseTokenError
from alkhedma_backend.modules.identity_access.service import (
    FirestoreIdentityAccessService,
    IdentityAccessError,
)
from fake_firestore import FakeFirestore


class IdentityProvider:
    def verify_id_token(self, token):
        if token == "invalid":
            raise FirebaseTokenError("invalid")
        return {"uid": token}


@pytest.fixture
def identity_db():
    return FakeFirestore({
        ("firebaseUidMappings", "provider-uid"): {"accountId": "provider-1"},
        ("userAccounts", "provider-1"): {
            "accountId": "provider-1", "firebaseUid": "provider-uid",
            "role": "provider", "status": "active",
        },
    })


def test_identity_resolves_internal_account_and_trusted_role(identity_db):
    caller = FirestoreIdentityAccessService(identity_db, IdentityProvider()).resolve("provider-uid")
    assert (caller.account_id, caller.role, caller.status) == ("provider-1", "provider", "active")


def test_invalid_token_is_unauthenticated(identity_db):
    with pytest.raises(IdentityAccessError) as error:
        FirestoreIdentityAccessService(identity_db, IdentityProvider()).resolve("invalid")
    assert error.value.status_code == 401


@pytest.mark.parametrize("account_update", [
    {"status": "pendingVerification"},
    {"firebaseUid": "another-uid"},
    {"role": "admin"},
])
def test_pending_mismatched_or_unknown_account_is_forbidden(identity_db, account_update):
    identity_db.documents[("userAccounts", "provider-1")].update(account_update)
    with pytest.raises(IdentityAccessError) as error:
        FirestoreIdentityAccessService(identity_db, IdentityProvider()).resolve("provider-uid")
    assert error.value.status_code == 403


def test_missing_uid_mapping_is_forbidden(identity_db):
    with pytest.raises(IdentityAccessError) as error:
        FirestoreIdentityAccessService(identity_db, IdentityProvider()).resolve("unknown-uid")
    assert error.value.status_code == 403


def test_provider_write_revalidation_denies_account_that_became_pending(identity_db, monkeypatch):
    from alkhedma_backend.modules.provider_management.firestore_store import (
        FirestoreProviderManagementStore,
        ProviderAccountNotAuthorized,
    )
    from fake_firestore import install_transactional_fake

    install_transactional_fake(monkeypatch)
    identity_db.documents[("userAccounts", "provider-1")]["status"] = "pendingVerification"
    with pytest.raises(ProviderAccountNotAuthorized):
        FirestoreProviderManagementStore(identity_db).replace_service(
            "provider-1", {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000}
        )
    assert not any(collection == "providerServices" for collection, _ in identity_db.documents)
