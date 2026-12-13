"""Idempotency records for public authentication mutations."""

from __future__ import annotations

import hashlib
import hmac
import json
from datetime import datetime, timedelta, timezone
from enum import Enum

from firebase_admin import firestore


IDEMPOTENCY_COLLECTION = "idempotencyRecords"
IDEMPOTENCY_RETENTION = timedelta(hours=24)


class IdempotencyState(str, Enum):
    STARTED = "started"
    REPLAY = "replay"
    IN_PROGRESS = "inProgress"
    PAYLOAD_MISMATCH = "payloadMismatch"


class FirestoreIdempotencyStore:
    def __init__(self, db, pepper: str) -> None:
        if not pepper:
            raise ValueError("Idempotency key pepper is required")
        self._db = db
        self._pepper = pepper.encode("utf-8")

    def _record_id(self, scope: str, principal: str, key: str) -> str:
        value = "\0".join((scope, principal, key)).encode("utf-8")
        return hmac.new(self._pepper, value, hashlib.sha256).hexdigest()

    def payload_hash(self, payload: dict) -> str:
        encoded = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        # Payloads can contain passwords (password reset). A keyed digest prevents
        # an offline dictionary attack against the stored payload fingerprint.
        return hmac.new(self._pepper, encoded, hashlib.sha256).hexdigest()

    def begin(
        self,
        *,
        scope: str,
        principal: str,
        key: str,
        payload: dict,
        now: datetime | None = None,
    ) -> tuple[IdempotencyState, dict | None]:
        current = _utc(now)
        ref = self._db.collection(IDEMPOTENCY_COLLECTION).document(
            self._record_id(scope, principal, key)
        )
        digest = self.payload_hash(payload)
        transaction = self._db.transaction()

        @firestore.transactional
        def reserve(tx):
            snapshot = ref.get(transaction=tx)
            data = snapshot.to_dict() or {}
            expires_at = data.get("expiresAt")
            if snapshot.exists and expires_at and _utc(expires_at) > current:
                if data.get("payloadHash") != digest:
                    return IdempotencyState.PAYLOAD_MISMATCH, None
                if data.get("state") == "completed":
                    return IdempotencyState.REPLAY, data.get("response")
                return IdempotencyState.IN_PROGRESS, None

            tx.set(ref, {
                "scope": scope,
                "payloadHash": digest,
                "state": "inProgress",
                "createdAt": current,
                "expiresAt": current + IDEMPOTENCY_RETENTION,
            })
            return IdempotencyState.STARTED, None

        return reserve(transaction)

    def complete(
        self,
        *,
        scope: str,
        principal: str,
        key: str,
        payload: dict,
        response: dict,
        now: datetime | None = None,
    ) -> None:
        current = _utc(now)
        ref = self._db.collection(IDEMPOTENCY_COLLECTION).document(
            self._record_id(scope, principal, key)
        )
        digest = self.payload_hash(payload)
        transaction = self._db.transaction()

        @firestore.transactional
        def finish(tx):
            snapshot = ref.get(transaction=tx)
            data = snapshot.to_dict() or {}
            if not snapshot.exists or data.get("payloadHash") != digest:
                raise ValueError("Idempotency reservation is missing or mismatched")
            tx.update(ref, {"state": "completed", "response": response, "completedAt": current})

        finish(transaction)


def _utc(value: datetime | None) -> datetime:
    result = value or datetime.now(timezone.utc)
    if result.tzinfo is None:
        raise ValueError("Idempotency timestamps must include a timezone")
    return result.astimezone(timezone.utc)
