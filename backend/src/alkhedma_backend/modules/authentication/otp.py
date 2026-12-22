"""Pure OTP rules shared by registration verification and password reset."""

from __future__ import annotations

import hashlib
import hmac
import math
import secrets
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from enum import Enum


OTP_LENGTH = 6
OTP_VALIDITY = timedelta(minutes=5)
OTP_RESEND_DELAY = timedelta(seconds=60)
OTP_MAX_SENDS_PER_HOUR = 5
OTP_MAX_ATTEMPTS = 5


class OtpPurpose(str, Enum):
    EMAIL_VERIFICATION = "emailVerification"
    PASSWORD_RESET = "passwordReset"


class OtpVerificationResult(str, Enum):
    VALID = "valid"
    INVALID = "invalid"
    EXPIRED = "expired"
    USED = "used"
    EXHAUSTED = "exhausted"


class OtpIssueDecision(str, Enum):
    ALLOWED = "allowed"
    RESEND_TOO_SOON = "resendTooSoon"
    HOURLY_LIMIT_REACHED = "hourlyLimitReached"


@dataclass
class OtpChallenge:
    """Logical challenge state; persistence and physical schema belong to an adapter."""

    email: str
    purpose: OtpPurpose
    digest: str
    issued_at: datetime
    expires_at: datetime
    attempts: int = 0
    consumed_at: datetime | None = None

    @classmethod
    def issue(
        cls,
        *,
        email: str,
        purpose: OtpPurpose,
        otp: str,
        pepper: str,
        now: datetime | None = None,
    ) -> "OtpChallenge":
        issued_at = _utc(now)
        normalized_email = normalize_email(email)
        return cls(
            email=normalized_email,
            purpose=purpose,
            digest=digest_otp(otp, normalized_email, purpose, pepper),
            issued_at=issued_at,
            expires_at=issued_at + OTP_VALIDITY,
        )

    def verify(
        self,
        otp: str,
        *,
        pepper: str,
        now: datetime | None = None,
    ) -> OtpVerificationResult:
        """Consume a valid code or count a failed attempt in this logical record."""
        current_time = _utc(now)
        if self.consumed_at is not None:
            return OtpVerificationResult.USED
        if current_time >= self.expires_at:
            return OtpVerificationResult.EXPIRED
        if self.attempts >= OTP_MAX_ATTEMPTS:
            return OtpVerificationResult.EXHAUSTED

        supplied_digest = digest_otp(otp, self.email, self.purpose, pepper)
        if hmac.compare_digest(self.digest, supplied_digest):
            self.consumed_at = current_time
            return OtpVerificationResult.VALID

        self.attempts += 1
        return (
            OtpVerificationResult.EXHAUSTED
            if self.attempts >= OTP_MAX_ATTEMPTS
            else OtpVerificationResult.INVALID
        )


def create_otp() -> str:
    """Return a uniformly generated six-digit decimal OTP, including leading zeroes."""
    return f"{secrets.randbelow(10**OTP_LENGTH):0{OTP_LENGTH}d}"


def digest_otp(otp: str, email: str, purpose: OtpPurpose, pepper: str) -> str:
    """Return a purpose- and email-bound HMAC digest; never persist the plain code."""
    if not pepper:
        raise ValueError("OTP pepper is required")
    message = "\0".join((purpose.value, normalize_email(email), otp)).encode("utf-8")
    return hmac.new(pepper.encode("utf-8"), message, hashlib.sha256).hexdigest()


def can_issue_otp(
    issued_at: list[datetime], *, now: datetime | None = None
) -> OtpIssueDecision:
    """Apply send limits to timestamps already scoped by email and purpose."""
    current_time = _utc(now)
    normalized = [_utc(item) for item in issued_at]
    if normalized and current_time - max(normalized) < OTP_RESEND_DELAY:
        return OtpIssueDecision.RESEND_TOO_SOON

    recent = [item for item in normalized if current_time - timedelta(hours=1) < item <= current_time]
    if len(recent) >= OTP_MAX_SENDS_PER_HOUR:
        return OtpIssueDecision.HOURLY_LIMIT_REACHED
    return OtpIssueDecision.ALLOWED


def otp_retry_after_seconds(
    issued_at: list[datetime],
    decision: OtpIssueDecision,
    *,
    now: datetime | None = None,
) -> int | None:
    """Return the remaining wait for a denied OTP send, rounded up to seconds."""
    current_time = _utc(now)
    normalized = [_utc(item) for item in issued_at]
    if decision is OtpIssueDecision.RESEND_TOO_SOON:
        if not normalized:
            return None
        deadline = max(normalized) + OTP_RESEND_DELAY
    elif decision is OtpIssueDecision.HOURLY_LIMIT_REACHED:
        recent = [
            item
            for item in normalized
            if current_time - timedelta(hours=1) < item <= current_time
        ]
        if len(recent) < OTP_MAX_SENDS_PER_HOUR:
            return None
        deadline = min(recent) + timedelta(hours=1)
    else:
        return None
    return max(1, math.ceil((deadline - current_time).total_seconds()))


def normalize_email(email: str) -> str:
    return email.strip().casefold()


def _utc(value: datetime | None) -> datetime:
    current = value or datetime.now(timezone.utc)
    if current.tzinfo is None:
        raise ValueError("OTP timestamps must include a timezone")
    return current.astimezone(timezone.utc)
