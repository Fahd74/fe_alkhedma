"""Trusted application identity and common authorization checks."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Protocol


class IdTokenVerifier(Protocol):
    def verify_id_token(self, token: str) -> dict: ...


class ProtectedIdentityError(Exception):
    """The token is valid, but it has no eligible application account."""


class AuthorizationDenied(Exception):
    """The authenticated application account is not allowed for the resource."""


@dataclass(frozen=True)
class ApplicationIdentity:
    firebase_uid: str
    account_id: str
    role: str


class ApplicationIdentityResolver:
    """Resolve a verified Firebase UID to its authoritative active UserAccount."""

    def __init__(self, token_verifier: IdTokenVerifier, firestore_client) -> None:
        self._token_verifier = token_verifier
        self._db = firestore_client

    def authenticate(self, token: str) -> ApplicationIdentity:
        claims = self._token_verifier.verify_id_token(token)
        if not isinstance(claims, dict):
            raise ProtectedIdentityError("Application account is unavailable")
        firebase_uid = claims.get("uid")
        if not isinstance(firebase_uid, str) or not firebase_uid:
            raise ProtectedIdentityError("Application account is unavailable")

        mapping = self._document("firebaseUidMappings", firebase_uid)
        account_id = mapping.get("accountId")
        if not isinstance(account_id, str) or not account_id:
            raise ProtectedIdentityError("Application account is unavailable")

        account = self._document("userAccounts", account_id)
        role = account.get("role")
        if (
            account.get("accountId") != account_id
            or account.get("firebaseUid") != firebase_uid
            or account.get("status") != "active"
            or not isinstance(role, str)
            or role not in {"customer", "provider"}
        ):
            raise ProtectedIdentityError("Application account is unavailable")

        return ApplicationIdentity(
            firebase_uid=firebase_uid,
            account_id=account_id,
            role=role,
        )

    def _document(self, collection: str, document_id: str) -> dict:
        snapshot = self._db.collection(collection).document(document_id).get()
        if not snapshot.exists:
            raise ProtectedIdentityError("Application account is unavailable")
        data = snapshot.to_dict() or {}
        if not isinstance(data, dict):
            raise ProtectedIdentityError("Application account is unavailable")
        return data


def require_role(identity: ApplicationIdentity, *allowed_roles: str) -> None:
    if identity.role not in allowed_roles:
        raise AuthorizationDenied("Operation is not permitted")


def require_owner(identity: ApplicationIdentity, owner_account_id: str) -> None:
    if identity.account_id != owner_account_id:
        raise AuthorizationDenied("Operation is not permitted")


def require_booking_participant(identity: ApplicationIdentity, booking: dict) -> None:
    """Require both role-specific ownership and the persisted participant list."""
    owner_field = {
        "customer": "customerAccountId",
        "provider": "providerAccountId",
    }.get(identity.role)
    participants = booking.get("participantAccountIds")
    if (
        owner_field is None
        or booking.get(owner_field) != identity.account_id
        or not isinstance(participants, list)
        or identity.account_id not in participants
    ):
        raise AuthorizationDenied("Operation is not permitted")


def require_booking_status(booking: dict, *allowed_statuses: str) -> None:
    """Check a caller-supplied Booking-owned state allowlist without defining transitions."""
    if not allowed_statuses or booking.get("status") not in allowed_statuses:
        raise AuthorizationDenied("Operation is not permitted")
