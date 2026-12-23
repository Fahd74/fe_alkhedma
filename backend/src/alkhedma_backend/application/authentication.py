"""Application orchestration for email/password account registration."""

from __future__ import annotations

from datetime import datetime
from typing import Protocol

from alkhedma_backend.modules.authentication.errors import AccountAlreadyExists
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState


def normalize_email(value: str) -> str:
    return value.strip().casefold()


class IdempotencyRepository(Protocol):
    def payload_hash(self, payload: dict) -> str: ...
    def begin(self, *, scope: str, principal: str, key: str, payload: dict,
              now: datetime | None = None): ...
    def complete(self, *, scope: str, principal: str, key: str, payload: dict,
                 response: dict, now: datetime | None = None) -> None: ...


class RegistrationIdentity(Protocol):
    def verify_registration_identity(self, token: str) -> tuple[str, str]: ...


class RegistrationStore(Protocol):
    def create_account(
        self, *, firebase_uid: str, email: str, full_name: str, role: str,
        phone_number: str | None = None, default_address: dict | None = None,
    ) -> dict: ...


class RegistrationConflict(Exception):
    """Safe conflict for an already-bound application account or key reuse."""

    def __init__(self, code: str = "STATE_CONFLICT") -> None:
        self.code = code
        super().__init__("Registration request conflicts with current state")


class RegistrationService:
    SCOPE = "auth.register"

    def __init__(
        self,
        idempotency: IdempotencyRepository,
        identity: RegistrationIdentity,
        accounts: RegistrationStore,
    ) -> None:
        self._idempotency = idempotency
        self._identity = identity
        self._accounts = accounts

    def register(
        self,
        *,
        token: str,
        full_name: str,
        role: str,
        phone_number: str | None = None,
        default_address: dict | None = None,
        key: str,
    ) -> dict:
        uid, token_email = self._identity.verify_registration_identity(token)
        email = normalize_email(token_email)
        payload = {
            "fullName": full_name,
            "role": role,
            "phoneNumber": phone_number,
            "defaultAddress": default_address,
        }
        state, replay = self._idempotency.begin(
            scope=self.SCOPE, principal=uid, key=key, payload=payload
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise RegistrationConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.REPLAY:
            if replay == {"conflict": True}:
                raise RegistrationConflict()
            return replay

        try:
            account = self._accounts.create_account(
                firebase_uid=uid,
                email=email,
                full_name=full_name,
                role=role,
                phone_number=phone_number,
                default_address=default_address,
            )
        except AccountAlreadyExists:
            self._idempotency.complete(
                scope=self.SCOPE,
                principal=uid,
                key=key,
                payload=payload,
                response={"conflict": True},
            )
            raise RegistrationConflict() from None

        self._idempotency.complete(
            scope=self.SCOPE, principal=uid, key=key, payload=payload,
            response=account,
        )
        return account
