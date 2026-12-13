"""Atomic UserAccount, Firebase UID mapping, and role-profile creation."""

from __future__ import annotations

import uuid
from datetime import datetime, timezone

from firebase_admin import firestore

from alkhedma_backend.modules.authentication.errors import AccountAlreadyExists


USER_ACCOUNTS = "userAccounts"
FIREBASE_UID_MAPPINGS = "firebaseUidMappings"
CUSTOMER_PROFILES = "customerProfiles"
PROVIDER_PROFILES = "providerProfiles"


class FirestoreRegistrationStore:
    def __init__(self, db) -> None:
        self._db = db

    def create_account(
        self,
        *,
        firebase_uid: str,
        email: str,
        full_name: str,
        role: str,
        phone_number: str | None = None,
        default_address: dict | None = None,
        now: datetime | None = None,
    ) -> dict:
        created_at = _utc(now)
        account_id = str(uuid.uuid4())
        account_ref = self._db.collection(USER_ACCOUNTS).document(account_id)
        mapping_ref = self._db.collection(FIREBASE_UID_MAPPINGS).document(firebase_uid)
        profile_collection = CUSTOMER_PROFILES if role == "customer" else PROVIDER_PROFILES
        profile_ref = self._db.collection(profile_collection).document(account_id)
        account = {
            "accountId": account_id,
            "firebaseUid": firebase_uid,
            "email": email,
            "fullName": full_name,
            "role": role,
            "status": "active",
            "createdAt": created_at,
            "updatedAt": created_at,
        }
        if phone_number is not None:
            account["phoneNumber"] = phone_number
        profile = {}
        if role == "customer":
            profile["defaultAddress"] = dict(default_address or {})

        transaction = self._db.transaction()

        @firestore.transactional
        def create(tx):
            mapping_snapshot = mapping_ref.get(transaction=tx)
            if mapping_snapshot.exists:
                mapped_id = (mapping_snapshot.to_dict() or {}).get("accountId")
                if not isinstance(mapped_id, str) or not mapped_id:
                    raise AccountAlreadyExists()
                existing_ref = self._db.collection(USER_ACCOUNTS).document(mapped_id)
                existing_snapshot = existing_ref.get(transaction=tx)
                existing = existing_snapshot.to_dict() or {}
                existing_profile_ref = self._db.collection(profile_collection).document(mapped_id)
                profile_snapshot = existing_profile_ref.get(transaction=tx)
                existing_profile = profile_snapshot.to_dict() or {}
                if (
                    not existing_snapshot.exists
                    or not profile_snapshot.exists
                    or existing.get("firebaseUid") != firebase_uid
                    or existing.get("email") != email
                    or existing.get("role") != role
                    or existing.get("fullName") != full_name
                    or existing.get("phoneNumber") != phone_number
                ):
                    raise AccountAlreadyExists()
                if role == "customer" and existing_profile.get("defaultAddress") != default_address:
                    raise AccountAlreadyExists()
                return _account_response(existing, mapped_id)

            tx.create(account_ref, account)
            tx.create(profile_ref, profile)
            tx.create(mapping_ref, {
                "accountId": account_id,
                "createdAt": created_at,
            })
            return _account_response(account, account_id)

        return create(transaction)


def _account_response(account: dict, account_id: str) -> dict:
    response = {
        "accountId": account_id,
        "fullName": account["fullName"],
        "email": account["email"],
        "role": account["role"],
        "status": account["status"],
        "createdAt": _utc(account["createdAt"]).isoformat().replace("+00:00", "Z"),
        "updatedAt": _utc(account["updatedAt"]).isoformat().replace("+00:00", "Z"),
    }
    if account.get("phoneNumber") is not None:
        response["phoneNumber"] = account["phoneNumber"]
    return response


def _utc(value: datetime | None) -> datetime:
    result = value or datetime.now(timezone.utc)
    if result.tzinfo is None:
        raise ValueError("Account timestamps must include a timezone")
    return result.astimezone(timezone.utc)
