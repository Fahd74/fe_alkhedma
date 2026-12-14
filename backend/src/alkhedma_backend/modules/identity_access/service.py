"""Resolve Firebase identities to active application accounts."""

from __future__ import annotations

from dataclasses import dataclass

from alkhedma_backend.infrastructure.firebase import FirebaseTokenError


@dataclass(frozen=True)
class Caller:
    account_id: str
    role: str
    status: str
    firebase_uid: str


class IdentityAccessError(Exception):
    def __init__(self, status_code: int) -> None:
        super().__init__("Identity access denied")
        self.status_code = status_code


class FirestoreIdentityAccessService:
    """Verifies the Firebase token and derives app role/state from Firestore."""

    def __init__(self, db, identity_provider) -> None:
        self._db = db
        self._identity_provider = identity_provider

    def resolve(self, token: str) -> Caller:
        try:
            claims = self._identity_provider.verify_id_token(token)
        except FirebaseTokenError:
            raise IdentityAccessError(401) from None
        except Exception:
            raise IdentityAccessError(503) from None

        uid = claims.get("uid") if isinstance(claims, dict) else None
        if not isinstance(uid, str) or not uid:
            raise IdentityAccessError(401)

        try:
            mapping_snapshot = self._db.collection("firebaseUidMappings").document(uid).get()
            mapping = mapping_snapshot.to_dict() or {}
            account_id = mapping.get("accountId")
            if not isinstance(account_id, str) or not account_id:
                raise IdentityAccessError(403)
            account_snapshot = self._db.collection("userAccounts").document(account_id).get()
            account = account_snapshot.to_dict() or {}
        except IdentityAccessError:
            raise
        except Exception:
            raise IdentityAccessError(503) from None

        role = account.get("role")
        if (
            not account_snapshot.exists
            or account.get("accountId") != account_id
            or account.get("firebaseUid") != uid
            or account.get("status") != "active"
            or role not in {"customer", "provider"}
        ):
            raise IdentityAccessError(403)

        return Caller(account_id, role, "active", uid)
