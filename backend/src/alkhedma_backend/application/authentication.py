"""Application orchestration for email OTP delivery and verification."""

from __future__ import annotations

import logging
import hashlib
from dataclasses import dataclass
from datetime import datetime
from typing import Protocol

from alkhedma_backend.infrastructure.email import EmailDeliveryError
from alkhedma_backend.modules.authentication.otp import (
    OtpIssueDecision,
    OtpPurpose,
    OtpVerificationResult,
    create_otp,
    normalize_email,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState
from alkhedma_backend.modules.authentication.errors import AccountAlreadyExists


logger = logging.getLogger(__name__)


class ActionOtpChallengeRepository(Protocol):
    def reserve_for_action(
        self, email: str, purpose: OtpPurpose, code: str, *, action_id: str,
        payload_hash: str, now: datetime | None = None,
    ) -> OtpVerificationResult: ...

    def complete_action(
        self, email: str, purpose: OtpPurpose, *, action_id: str,
        payload_hash: str, now: datetime | None = None,
    ) -> bool: ...


class IdempotencyRepository(Protocol):
    def begin(self, *, scope: str, principal: str, key: str, payload: dict,
              now: datetime | None = None): ...
    def complete(self, *, scope: str, principal: str, key: str, payload: dict,
                 response: dict, now: datetime | None = None) -> None: ...


class AccountLookup(Protocol):
    def active_firebase_uid(self, email: str) -> str | None: ...


class PasswordUpdater(Protocol):
    def update_password(self, uid: str, password: str) -> None: ...


class RegistrationIdentity(Protocol):
    def verify_registration_identity(self, token: str) -> tuple[str, str]: ...
    def mark_email_verified(self, uid: str) -> None: ...


class RegistrationStore(Protocol):
    def create_account(
        self, *, firebase_uid: str, email: str, full_name: str, role: str,
        phone_number: str | None = None, default_address: dict | None = None,
    ) -> dict: ...


class PasswordResetConflict(Exception):
    """Safe conflict for invalid, expired, reused, or ineligible reset requests."""

    def __init__(self, code: str = "STATE_CONFLICT") -> None:
        self.code = code
        super().__init__("Password reset request conflicts with current state")


class PasswordResetService:
    SCOPE = "auth.password-reset"

    def __init__(self, challenges: ActionOtpChallengeRepository,
                 idempotency: IdempotencyRepository, accounts: AccountLookup,
                 identity: PasswordUpdater) -> None:
        self._challenges = challenges
        self._idempotency = idempotency
        self._accounts = accounts
        self._identity = identity

    def reset(self, *, email: str, code: str, new_password: str, key: str) -> dict:
        recipient = normalize_email(email)
        payload = {"email": recipient, "verificationCode": code, "newPassword": new_password}
        payload_hash = self._idempotency.payload_hash(payload)
        state, replay = self._idempotency.begin(
            scope=self.SCOPE, principal=recipient, key=key, payload=payload
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise PasswordResetConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.REPLAY:
            if replay == {"accepted": True}:
                return replay
            raise PasswordResetConflict()
        # In-progress same-payload retries resume the same challenge reservation.
        # Firebase's set-password operation is safe to repeat with the same payload.

        action_id = hashlib.sha256(f"{recipient}\0{key}".encode("utf-8")).hexdigest()
        result = self._challenges.reserve_for_action(
            recipient, OtpPurpose.PASSWORD_RESET, code,
            action_id=action_id, payload_hash=payload_hash,
        )
        if result is not OtpVerificationResult.VALID:
            self._idempotency.complete(
                scope=self.SCOPE, principal=recipient, key=key, payload=payload,
                response={"accepted": False},
            )
            raise PasswordResetConflict()

        uid = self._accounts.active_firebase_uid(recipient)
        if uid is None:
            self._challenges.complete_action(
                recipient, OtpPurpose.PASSWORD_RESET,
                action_id=action_id, payload_hash=payload_hash,
            )
            self._idempotency.complete(
                scope=self.SCOPE, principal=recipient, key=key, payload=payload,
                response={"accepted": False},
            )
            raise PasswordResetConflict()

        # If Firebase times out after applying the change, same-key retry repeats
        # the same password update while the OTP remains reserved for this action.
        self._identity.update_password(uid, new_password)
        if not self._challenges.complete_action(
            recipient, OtpPurpose.PASSWORD_RESET,
            action_id=action_id, payload_hash=payload_hash,
        ):
            raise RuntimeError("Password reset challenge reservation was lost")
        response = {"accepted": True}
        self._idempotency.complete(
            scope=self.SCOPE, principal=recipient, key=key, payload=payload,
            response=response,
        )
        return response


class RegistrationConflict(Exception):
    """Safe conflict for invalid OTP or an already-bound application account."""

    def __init__(self, code: str = "STATE_CONFLICT") -> None:
        self.code = code
        super().__init__("Registration request conflicts with current state")


class RegistrationService:
    SCOPE = "auth.register"

    def __init__(self, challenges: ActionOtpChallengeRepository,
                 idempotency: IdempotencyRepository, identity: RegistrationIdentity,
                 accounts: RegistrationStore) -> None:
        self._challenges = challenges
        self._idempotency = idempotency
        self._identity = identity
        self._accounts = accounts

    def register(self, *, token: str, code: str, full_name: str, role: str,
                 phone_number: str | None = None,
                 default_address: dict | None = None, key: str) -> dict:
        uid, token_email = self._identity.verify_registration_identity(token)
        email = normalize_email(token_email)
        payload = {
            "verificationCode": code,
            "fullName": full_name,
            "role": role,
            "phoneNumber": phone_number,
            "defaultAddress": default_address,
        }
        payload_hash = self._idempotency.payload_hash(payload)
        state, replay = self._idempotency.begin(
            scope=self.SCOPE, principal=uid, key=key, payload=payload
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise RegistrationConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.REPLAY:
            if replay == {"conflict": True}:
                raise RegistrationConflict()
            return replay

        action_id = hashlib.sha256(f"{uid}\0{key}".encode("utf-8")).hexdigest()
        result = self._challenges.reserve_for_action(
            email, OtpPurpose.EMAIL_VERIFICATION, code,
            action_id=action_id, payload_hash=payload_hash,
        )
        if result is not OtpVerificationResult.VALID:
            self._idempotency.complete(
                scope=self.SCOPE, principal=uid, key=key, payload=payload,
                response={"conflict": True},
            )
            raise RegistrationConflict()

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
            raise RegistrationConflict() from None
        # Firebase Auth owns the password and identity. Mark email verified only
        # after OTP verification and application account creation both succeed.
        self._identity.mark_email_verified(uid)
        if not self._challenges.complete_action(
            email, OtpPurpose.EMAIL_VERIFICATION,
            action_id=action_id, payload_hash=payload_hash,
        ):
            raise RuntimeError("Registration challenge reservation was lost")
        self._idempotency.complete(
            scope=self.SCOPE, principal=uid, key=key, payload=payload,
            response=account,
        )
        return account


class OtpChallengeRepository(Protocol):
    def issue(
        self,
        email: str,
        purpose: OtpPurpose,
        code: str,
        *,
        eligible: bool = True,
        now: datetime | None = None,
    ) -> tuple[OtpIssueDecision, str | None, int | None]: ...

    def invalidate_if_current(
        self, email: str, purpose: OtpPurpose, challenge_id: str
    ) -> None: ...

    def verify(
        self, email: str, purpose: OtpPurpose, code: str, *, now: datetime | None = None
    ) -> OtpVerificationResult: ...


class OtpEmailSender(Protocol):
    def send_otp(self, recipient: str, code: str, purpose: OtpPurpose) -> str | None: ...


@dataclass(frozen=True)
class OtpRequestResult:
    accepted: bool
    rate_limit: OtpIssueDecision


class OtpRateLimitError(Exception):
    def __init__(
        self, decision: OtpIssueDecision, retry_after_seconds: int
    ) -> None:
        self.decision = decision
        self.retry_after_seconds = retry_after_seconds
        super().__init__("OTP request rate limit reached")


class AuthenticationOtpService:
    def __init__(self, repository: OtpChallengeRepository, email_sender: OtpEmailSender) -> None:
        self._repository = repository
        self._email_sender = email_sender

    def request_code(
        self,
        email: str,
        purpose: OtpPurpose,
        *,
        eligible: bool = True,
        now: datetime | None = None,
    ) -> OtpRequestResult:
        """Reserve limits, persist only a digest, then deliver outside Firestore."""
        recipient = normalize_email(email)
        code = create_otp()
        decision, challenge_id, retry_after_seconds = self._repository.issue(
            recipient, purpose, code, eligible=eligible, now=now
        )
        if decision is not OtpIssueDecision.ALLOWED:
            if retry_after_seconds is None:
                raise RuntimeError("OTP store denied a request without retry guidance")
            raise OtpRateLimitError(decision, retry_after_seconds)
        if not eligible:
            return OtpRequestResult(accepted=True, rate_limit=decision)

        if challenge_id is None:
            raise RuntimeError("OTP store accepted a request without a challenge")
        try:
            self._email_sender.send_otp(recipient, code, purpose)
        except EmailDeliveryError:
            self._repository.invalidate_if_current(recipient, purpose, challenge_id)
            logger.warning("OTP email delivery failed", extra={"purpose": purpose.value})
            # The public response remains generic to avoid account enumeration.
            return OtpRequestResult(accepted=True, rate_limit=decision)
        return OtpRequestResult(accepted=True, rate_limit=decision)

    def verify_code(
        self,
        email: str,
        purpose: OtpPurpose,
        code: str,
        *,
        now: datetime | None = None,
    ) -> OtpVerificationResult:
        return self._repository.verify(normalize_email(email), purpose, code, now=now)
