"""Firestore-backed OTP challenges and atomic email/purpose send limits."""

from __future__ import annotations

import hashlib
import hmac
import uuid
from datetime import datetime, timedelta, timezone

from firebase_admin import firestore

from alkhedma_backend.modules.authentication.otp import (
    OTP_MAX_ATTEMPTS,
    OTP_MAX_SENDS_PER_HOUR,
    OTP_VALIDITY,
    OtpIssueDecision,
    OtpPurpose,
    OtpVerificationResult,
    can_issue_otp,
    digest_otp,
    normalize_email,
    otp_retry_after_seconds,
)


# Use stable, purpose-scoped HMAC keys so these technical records contain no email address.
OTP_CHALLENGES_COLLECTION = "otpChallenges"
OTP_SEND_LIMITS_COLLECTION = "otpSendLimits"


class FirestoreOtpChallengeStore:
    """Persist one current challenge per email/purpose and atomically enforce limits.

    Challenge documents are overwritten on reissue. Send-limit documents retain only
    the rolling one-hour timestamps and are pruned on the next issue. This bounds the
    store without a scheduled cleanup job or a guessed provider TTL configuration.
    """

    def __init__(self, db, pepper: str) -> None:
        if not pepper:
            raise ValueError("OTP pepper is required")
        self._db = db
        self._pepper = pepper

    def _key(self, email: str, purpose: OtpPurpose) -> str:
        message = "\0".join((purpose.value, normalize_email(email))).encode("utf-8")
        return hmac.new(self._pepper.encode("utf-8"), message, hashlib.sha256).hexdigest()

    def issue(
        self,
        email: str,
        purpose: OtpPurpose,
        code: str,
        *,
        eligible: bool = True,
        now: datetime | None = None,
    ) -> tuple[OtpIssueDecision, str | None, int | None]:
        issued_at = _utc(now)
        key = self._key(email, purpose)
        challenge_id = str(uuid.uuid4())
        challenge_ref = self._db.collection(OTP_CHALLENGES_COLLECTION).document(key)
        limit_ref = self._db.collection(OTP_SEND_LIMITS_COLLECTION).document(key)
        transaction = self._db.transaction()

        @firestore.transactional
        def reserve(tx):
            limit_snapshot = limit_ref.get(transaction=tx)
            limit_data = limit_snapshot.to_dict() or {}
            sent_at = [_from_firestore_time(value) for value in limit_data.get("sentAt", [])]
            decision = can_issue_otp(sent_at, now=issued_at)
            if decision is not OtpIssueDecision.ALLOWED:
                return decision, otp_retry_after_seconds(
                    sent_at, decision, now=issued_at
                )

            rolling_sends = [
                value for value in sent_at
                if issued_at - timedelta(hours=1) < value <= issued_at
            ]
            rolling_sends.append(issued_at)
            tx.set(limit_ref, {"sentAt": rolling_sends, "updatedAt": issued_at})
            if not eligible:
                return OtpIssueDecision.ALLOWED, None
            tx.set(challenge_ref, {
                "challengeId": challenge_id,
                "purpose": purpose.value,
                "codeDigest": digest_otp(code, email, purpose, self._pepper),
                "issuedAt": issued_at,
                "expiresAt": issued_at + OTP_VALIDITY,
                "attempts": 0,
                "state": "active",
            })
            return OtpIssueDecision.ALLOWED, None

        decision, retry_after_seconds = reserve(transaction)
        return (
            decision,
            challenge_id if decision is OtpIssueDecision.ALLOWED else None,
            retry_after_seconds,
        )

    def invalidate_if_current(
        self, email: str, purpose: OtpPurpose, challenge_id: str
    ) -> None:
        key = self._key(email, purpose)
        ref = self._db.collection(OTP_CHALLENGES_COLLECTION).document(key)
        transaction = self._db.transaction()

        @firestore.transactional
        def invalidate(tx):
            snapshot = ref.get(transaction=tx)
            data = snapshot.to_dict() or {}
            if data.get("challengeId") == challenge_id and data.get("state") == "active":
                tx.update(ref, {"state": "invalidated"})

        invalidate(transaction)

    def verify(
        self, email: str, purpose: OtpPurpose, code: str, *, now: datetime | None = None
    ) -> OtpVerificationResult:
        current_time = _utc(now)
        key = self._key(email, purpose)
        ref = self._db.collection(OTP_CHALLENGES_COLLECTION).document(key)
        transaction = self._db.transaction()

        @firestore.transactional
        def consume(tx):
            snapshot = ref.get(transaction=tx)
            if not snapshot.exists:
                return OtpVerificationResult.INVALID
            data = snapshot.to_dict() or {}
            if data.get("purpose") != purpose.value:
                return OtpVerificationResult.INVALID
            state = data.get("state")
            if state == "exhausted":
                return OtpVerificationResult.EXHAUSTED
            if state == "expired":
                return OtpVerificationResult.EXPIRED
            if state != "active":
                return OtpVerificationResult.USED
            if current_time >= _from_firestore_time(data["expiresAt"]):
                tx.update(ref, {"state": "expired"})
                return OtpVerificationResult.EXPIRED
            attempts = int(data.get("attempts", 0))
            if attempts >= OTP_MAX_ATTEMPTS:
                tx.update(ref, {"state": "exhausted"})
                return OtpVerificationResult.EXHAUSTED

            supplied = digest_otp(code, email, purpose, self._pepper)
            if hmac.compare_digest(data["codeDigest"], supplied):
                tx.update(ref, {"state": "consumed", "consumedAt": current_time})
                return OtpVerificationResult.VALID

            attempts += 1
            tx.update(ref, {
                "attempts": attempts,
                "state": "exhausted" if attempts >= OTP_MAX_ATTEMPTS else "active",
            })
            return (
                OtpVerificationResult.EXHAUSTED
                if attempts >= OTP_MAX_ATTEMPTS
                else OtpVerificationResult.INVALID
            )

        return consume(transaction)

    def reserve_for_action(
        self,
        email: str,
        purpose: OtpPurpose,
        code: str,
        *,
        action_id: str,
        payload_hash: str,
        now: datetime | None = None,
    ) -> OtpVerificationResult:
        """Atomically validate a code and bind it to one retryable external action."""
        current_time = _utc(now)
        ref = self._db.collection(OTP_CHALLENGES_COLLECTION).document(self._key(email, purpose))
        transaction = self._db.transaction()

        @firestore.transactional
        def reserve(tx):
            snapshot = ref.get(transaction=tx)
            if not snapshot.exists:
                return OtpVerificationResult.INVALID
            data = snapshot.to_dict() or {}
            if data.get("purpose") != purpose.value:
                return OtpVerificationResult.INVALID

            state = data.get("state")
            if state == "processing":
                if data.get("actionId") == action_id and data.get("actionPayloadHash") == payload_hash:
                    return OtpVerificationResult.VALID
                return OtpVerificationResult.USED
            if state == "consumed":
                if data.get("actionId") == action_id and data.get("actionPayloadHash") == payload_hash:
                    return OtpVerificationResult.VALID
                return OtpVerificationResult.USED
            if state == "exhausted":
                return OtpVerificationResult.EXHAUSTED
            if state == "expired":
                return OtpVerificationResult.EXPIRED
            if state != "active":
                return OtpVerificationResult.USED
            if current_time >= _from_firestore_time(data["expiresAt"]):
                tx.update(ref, {"state": "expired"})
                return OtpVerificationResult.EXPIRED

            supplied = digest_otp(code, email, purpose, self._pepper)
            if not hmac.compare_digest(data["codeDigest"], supplied):
                attempts = int(data.get("attempts", 0)) + 1
                tx.update(ref, {
                    "attempts": attempts,
                    "state": "exhausted" if attempts >= OTP_MAX_ATTEMPTS else "active",
                })
                return (
                    OtpVerificationResult.EXHAUSTED
                    if attempts >= OTP_MAX_ATTEMPTS
                    else OtpVerificationResult.INVALID
                )

            tx.update(ref, {
                "state": "processing",
                "actionId": action_id,
                "actionPayloadHash": payload_hash,
                "processingAt": current_time,
            })
            return OtpVerificationResult.VALID

        return reserve(transaction)

    def complete_action(
        self,
        email: str,
        purpose: OtpPurpose,
        *,
        action_id: str,
        payload_hash: str,
        now: datetime | None = None,
    ) -> bool:
        current_time = _utc(now)
        ref = self._db.collection(OTP_CHALLENGES_COLLECTION).document(self._key(email, purpose))
        transaction = self._db.transaction()

        @firestore.transactional
        def complete(tx):
            snapshot = ref.get(transaction=tx)
            data = snapshot.to_dict() or {}
            if data.get("state") == "consumed" and data.get("actionId") == action_id:
                return True
            if (
                data.get("state") != "processing"
                or data.get("actionId") != action_id
                or data.get("actionPayloadHash") != payload_hash
            ):
                return False
            tx.update(ref, {"state": "consumed", "consumedAt": current_time})
            return True

        return complete(transaction)


def _utc(value: datetime | None) -> datetime:
    result = value or datetime.now(timezone.utc)
    if result.tzinfo is None:
        raise ValueError("OTP timestamps must include a timezone")
    return result.astimezone(timezone.utc)


def _from_firestore_time(value) -> datetime:
    if isinstance(value, datetime):
        return _utc(value)
    return _utc(value.to_datetime())
