import pytest

from alkhedma_backend.application.identity_access import (
    ApplicationIdentityResolver,
    AuthorizationDenied,
    ProtectedIdentityError,
    require_booking_participant,
    require_booking_status,
    require_owner,
    require_role,
)


class Snapshot:
    def __init__(self, data):
        self.exists = data is not None
        self._data = data

    def to_dict(self):
        return self._data


class Document:
    def __init__(self, db, key):
        self._db = db
        self._key = key

    def get(self):
        return Snapshot(self._db.documents.get(self._key))


class Collection:
    def __init__(self, db, name):
        self._db = db
        self._name = name

    def document(self, document_id):
        return Document(self._db, (self._name, document_id))


class FakeFirestore:
    def __init__(self, documents):
        self.documents = documents

    def collection(self, name):
        return Collection(self, name)


class TokenVerifier:
    def __init__(self, claims):
        self.claims = claims
        self.tokens = []

    def verify_id_token(self, token):
        self.tokens.append(token)
        return self.claims


def make_resolver(*, uid="firebase-provider", account=None, mapping=None, claims=None):
    account = account if account is not None else {
        "accountId": "provider-1",
        "firebaseUid": uid,
        "role": "provider",
        "status": "active",
    }
    mapping = mapping if mapping is not None else {"accountId": "provider-1"}
    documents = {
        ("firebaseUidMappings", uid): mapping,
        ("userAccounts", mapping.get("accountId", "provider-1")): account,
    }
    verifier = TokenVerifier(claims or {"uid": uid, "role": "customer", "accountId": "attacker-id"})
    return ApplicationIdentityResolver(verifier, FakeFirestore(documents)), verifier


def test_resolves_role_and_account_from_firestore_not_client_claims():
    resolver, verifier = make_resolver()

    identity = resolver.authenticate("verified-id-token")

    assert identity.firebase_uid == "firebase-provider"
    assert identity.account_id == "provider-1"
    assert identity.role == "provider"
    assert verifier.tokens == ["verified-id-token"]


@pytest.mark.parametrize(
    "account, mapping, claims",
    [
        ({"accountId": "provider-1", "firebaseUid": "firebase-provider", "role": "provider", "status": "pendingVerification"}, {"accountId": "provider-1"}, {"uid": "firebase-provider"}),
        ({"accountId": "provider-1", "firebaseUid": "another-uid", "role": "provider", "status": "active"}, {"accountId": "provider-1"}, {"uid": "firebase-provider"}),
        ({"accountId": "provider-1", "firebaseUid": "firebase-provider", "role": "admin", "status": "active"}, {"accountId": "provider-1"}, {"uid": "firebase-provider"}),
        ({"accountId": "provider-1", "firebaseUid": "firebase-provider", "role": ["provider"], "status": "active"}, {"accountId": "provider-1"}, {"uid": "firebase-provider"}),
        ({"accountId": "other-account", "firebaseUid": "firebase-provider", "role": "provider", "status": "active"}, {"accountId": "provider-1"}, {"uid": "firebase-provider"}),
        ({"accountId": "provider-1", "firebaseUid": "firebase-provider", "role": "provider", "status": "active"}, {"accountId": "provider-1"}, {"uid": ""}),
    ],
)
def test_rejects_pending_mismatched_unsupported_and_invalid_identity(account, mapping, claims):
    resolver, _ = make_resolver(account=account, mapping=mapping, claims=claims)

    with pytest.raises(ProtectedIdentityError):
        resolver.authenticate("verified-id-token")


def test_rejects_missing_uid_mapping_or_user_account():
    resolver, _ = make_resolver(mapping={})
    with pytest.raises(ProtectedIdentityError):
        resolver.authenticate("verified-id-token")

    resolver, _ = make_resolver()
    resolver._db.documents.pop(("userAccounts", "provider-1"))
    with pytest.raises(ProtectedIdentityError):
        resolver.authenticate("verified-id-token")


def test_role_and_owner_checks_reject_wrong_role_and_account():
    resolver, _ = make_resolver()
    identity = resolver.authenticate("verified-id-token")

    require_role(identity, "provider")
    require_owner(identity, "provider-1")
    with pytest.raises(AuthorizationDenied):
        require_role(identity, "customer")
    with pytest.raises(AuthorizationDenied):
        require_owner(identity, "provider-2")


def test_booking_participation_requires_matching_role_owner_and_participant_list():
    resolver, _ = make_resolver()
    identity = resolver.authenticate("verified-id-token")
    booking = {
        "customerAccountId": "customer-1",
        "providerAccountId": "provider-1",
        "participantAccountIds": ["customer-1", "provider-1"],
    }

    require_booking_participant(identity, booking)
    with pytest.raises(AuthorizationDenied):
        require_booking_participant(identity, {**booking, "participantAccountIds": ["customer-1"]})
    with pytest.raises(AuthorizationDenied):
        require_booking_participant(identity, {**booking, "providerAccountId": "provider-2"})


def test_customer_booking_participation_requires_customer_owner_and_participant_list():
    resolver, _ = make_resolver(
        uid="firebase-customer",
        account={
            "accountId": "customer-1",
            "firebaseUid": "firebase-customer",
            "role": "customer",
            "status": "active",
        },
        mapping={"accountId": "customer-1"},
    )
    identity = resolver.authenticate("verified-id-token")
    booking = {
        "customerAccountId": "customer-1",
        "providerAccountId": "provider-1",
        "participantAccountIds": ["customer-1", "provider-1"],
    }

    require_booking_participant(identity, booking)
    with pytest.raises(AuthorizationDenied):
        require_booking_participant(identity, {**booking, "participantAccountIds": ["provider-1"]})
    with pytest.raises(AuthorizationDenied):
        require_booking_participant(identity, {**booking, "customerAccountId": "customer-2"})


def test_booking_status_check_uses_the_owning_module_allowlist():
    booking = {"status": "Accepted"}

    require_booking_status(booking, "Accepted", "On The Way", "In Progress")
    with pytest.raises(AuthorizationDenied):
        require_booking_status(booking, "Pending", "Clarification")
    with pytest.raises(AuthorizationDenied):
        require_booking_status(booking)
