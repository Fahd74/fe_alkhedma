"""Firestore persistence for UserAccount and its single role profile."""

from __future__ import annotations

from datetime import datetime, timezone

from firebase_admin import firestore


USER_ACCOUNTS = "userAccounts"
CUSTOMER_PROFILES = "customerProfiles"
PROVIDER_PROFILES = "providerProfiles"


class AccountNotFound(Exception):
    """The authenticated account no longer exists."""


class AccountNotAuthorized(Exception):
    """The account is not active or has an invalid role."""


class ProfileNotFound(Exception):
    """The account is missing its matching role profile."""


class ProfileInvariantViolation(Exception):
    """Both role profiles exist for one UserAccount."""


class FirestoreAccountProfileStore:
    def __init__(self, db) -> None:
        self._db = db

    def get_account(self, account_id: str) -> dict | None:
        snapshot = self._db.collection(USER_ACCOUNTS).document(account_id).get()
        if not snapshot.exists:
            return None
        data = snapshot.to_dict() or {}
        _require_active_account(data, account_id)
        self._assert_profile_pair(account_id, data["role"])
        return _account_response(data, account_id)

    def patch_account(self, account_id: str, fields: dict) -> dict:
        return self._patch_account(account_id, fields, media_validator=None)

    def patch_account_with_picture_validator(self, account_id: str, fields: dict, media_validator) -> dict:
        return self._patch_account(account_id, fields, media_validator=media_validator)

    def _patch_account(self, account_id: str, fields: dict, media_validator=None) -> dict:
        account_ref = self._db.collection(USER_ACCOUNTS).document(account_id)
        transaction = self._db.transaction()

        @firestore.transactional
        def patch(tx):
            snapshot = account_ref.get(transaction=tx)
            if not snapshot.exists:
                raise AccountNotFound()
            account = snapshot.to_dict() or {}
            _require_active_account(account, account_id)
            profile_collection, other_collection = _profile_collections(account["role"])
            profile_snapshot = self._db.collection(profile_collection).document(account_id).get(transaction=tx)
            other_snapshot = self._db.collection(other_collection).document(account_id).get(transaction=tx)
            if other_snapshot.exists:
                raise ProfileInvariantViolation()
            if not profile_snapshot.exists:
                raise ProfileNotFound()
            picture_id = fields.get("profilePictureMediaAssetId")
            if picture_id is not None and media_validator is not None:
                media_validator(tx, account_id, picture_id)
            changes = dict(fields)
            for field in ("phoneNumber", "profilePictureMediaAssetId"):
                if changes.get(field, object()) is None:
                    changes[field] = firestore.DELETE_FIELD
            updated_at = datetime.now(timezone.utc)
            changes["updatedAt"] = updated_at
            tx.update(account_ref, changes)
            updated = dict(account)
            for key, value in fields.items():
                if value is None:
                    updated.pop(key, None)
                else:
                    updated[key] = value
            updated["updatedAt"] = updated_at
            return _account_response(updated, account_id)

        return patch(transaction)

    def get_profile(self, account_id: str, role: str) -> dict:
        account, profile, other_profile = self._read_profile_pair(account_id, role)
        _require_active_account(account, account_id, role)
        if other_profile.exists:
            raise ProfileInvariantViolation()
        if not profile.exists:
            raise ProfileNotFound()
        return _profile_response(profile.to_dict() or {}, role)

    def patch_profile(self, account_id: str, role: str, fields: dict) -> dict:
        profile_collection, other_collection = _profile_collections(role)
        account_ref = self._db.collection(USER_ACCOUNTS).document(account_id)
        profile_ref = self._db.collection(profile_collection).document(account_id)
        other_profile_ref = self._db.collection(other_collection).document(account_id)
        transaction = self._db.transaction()

        @firestore.transactional
        def patch(tx):
            account_snapshot = account_ref.get(transaction=tx)
            profile_snapshot = profile_ref.get(transaction=tx)
            other_snapshot = other_profile_ref.get(transaction=tx)
            if not account_snapshot.exists:
                raise AccountNotFound()
            account = account_snapshot.to_dict() or {}
            _require_active_account(account, account_id, role)
            if other_snapshot.exists:
                raise ProfileInvariantViolation()
            if not profile_snapshot.exists:
                raise ProfileNotFound()
            changes = {}
            for key, value in fields.items():
                if role == "provider" and value is None:
                    changes[key] = firestore.DELETE_FIELD
                else:
                    changes[key] = value
            tx.update(profile_ref, changes)
            tx.update(account_ref, {"updatedAt": datetime.now(timezone.utc)})
            updated = profile_snapshot.to_dict() or {}
            for key, value in fields.items():
                if role == "provider" and value is None:
                    updated.pop(key, None)
                else:
                    updated[key] = value
            return _profile_response(updated, role)

        return patch(transaction)

    def _read_profile_pair(self, account_id: str, role: str):
        profile_collection, other_collection = _profile_collections(role)
        account = self._db.collection(USER_ACCOUNTS).document(account_id).get()
        profile = self._db.collection(profile_collection).document(account_id).get()
        other_profile = self._db.collection(other_collection).document(account_id).get()
        if not account.exists:
            raise AccountNotFound()
        return account.to_dict() or {}, profile, other_profile

    def _assert_profile_pair(self, account_id: str, role: str) -> None:
        profile_collection, other_collection = _profile_collections(role)
        profile = self._db.collection(profile_collection).document(account_id).get()
        other_profile = self._db.collection(other_collection).document(account_id).get()
        if other_profile.exists:
            raise ProfileInvariantViolation()
        if not profile.exists:
            raise ProfileNotFound()


def _profile_collections(role: str) -> tuple[str, str]:
    if role == "customer":
        return CUSTOMER_PROFILES, PROVIDER_PROFILES
    if role == "provider":
        return PROVIDER_PROFILES, CUSTOMER_PROFILES
    raise AccountNotAuthorized()


def _require_active_account(account: dict, account_id: str, role: str | None = None) -> None:
    if account.get("accountId") != account_id or account.get("status") != "active":
        raise AccountNotAuthorized()
    stored_role = account.get("role")
    if stored_role not in {"customer", "provider"} or (role is not None and stored_role != role):
        raise AccountNotAuthorized()


def _account_response(account: dict, account_id: str) -> dict:
    response = {
        "accountId": account_id,
        "fullName": account["fullName"],
        "email": account["email"],
        "role": account["role"],
        "status": account["status"],
        "createdAt": _timestamp(account["createdAt"]),
        "updatedAt": _timestamp(account["updatedAt"]),
    }
    for field in ("phoneNumber", "profilePictureMediaAssetId"):
        if account.get(field) is not None:
            response[field] = account[field]
    return response


def _profile_response(profile: dict, role: str) -> dict:
    if role == "customer":
        value = profile.get("defaultAddress")
        return {"defaultAddress": _address_response(value) if isinstance(value, dict) else None}
    return {key: profile[key] for key in ("bio", "yearsOfExperience") if key in profile}


def _address_response(address: dict) -> dict:
    allowed = ("governorateId", "cityArea", "street", "buildingNumber", "floorApartment", "landmark")
    return {key: address[key] for key in allowed if key in address}


def _timestamp(value) -> str:
    if isinstance(value, datetime):
        if value.tzinfo is None:
            value = value.replace(tzinfo=timezone.utc)
        return value.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")
    if hasattr(value, "isoformat"):
        return value.isoformat().replace("+00:00", "Z")
    raise ValueError("Account timestamp is invalid")
