"""Firestore persistence for the ProviderProfile owned by Accounts & Profiles."""

from __future__ import annotations

from firebase_admin import firestore


class FirestoreProviderProfileStore:
    def __init__(self, db) -> None:
        self._db = db

    def get_provider_profile(self, account_id: str) -> dict | None:
        snapshot = self._db.collection("providerProfiles").document(account_id).get()
        if not snapshot.exists:
            return None
        return _profile_fields(snapshot.to_dict() or {})

    def patch_provider_profile(self, account_id: str, fields: dict) -> dict:
        profile_ref = self._db.collection("providerProfiles").document(account_id)
        account_ref = self._db.collection("userAccounts").document(account_id)
        transaction = self._db.transaction()
        changes = {
            name: firestore.DELETE_FIELD if value is None else value
            for name, value in fields.items()
        }

        @firestore.transactional
        def patch(tx):
            account = account_ref.get(transaction=tx)
            profile = profile_ref.get(transaction=tx)
            account_data = account.to_dict() or {}
            if (
                not account.exists
                or account_data.get("accountId") != account_id
                or account_data.get("role") != "provider"
                or account_data.get("status") != "active"
            ):
                raise ProfileAccountNotAuthorized()
            if not profile.exists:
                raise ProfileMissingInStore()
            tx.update(profile_ref, changes)
            current = profile.to_dict() or {}
            for name, value in fields.items():
                if value is None:
                    current.pop(name, None)
                else:
                    current[name] = value
            return _profile_fields(current)

        return patch(transaction)


class ProfileMissingInStore(Exception):
    """Raised when a ProviderProfile was deleted after authorization."""


class ProfileAccountNotAuthorized(Exception):
    """Raised if the account is no longer an active Provider during the write."""


def _profile_fields(value: dict) -> dict:
    return {key: value[key] for key in ("bio", "yearsOfExperience") if key in value}
