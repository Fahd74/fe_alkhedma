"""Idempotency records for public authentication mutations."""

from __future__ import annotations

import hashlib
import hmac
import json
from datetime import datetime, timedelta, timezone
from enum import Enum
import time
from typing import Callable

from firebase_admin import firestore
from google.api_core.exceptions import Aborted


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

    def derive_key(self, purpose: str) -> bytes:
        """Derive a purpose-specific key without exposing the configured pepper."""
        return hmac.new(self._pepper, purpose.encode("utf-8"), hashlib.sha256).digest()

    def lookup(
        self,
        *,
        scope: str,
        principal: str,
        key: str,
        payload: dict,
        now: datetime | None = None,
    ) -> tuple[IdempotencyState, dict | None]:
        """Read an existing outcome before a caller performs an external lookup.

        This is advisory only: the final mutation must still use
        ``run_atomically`` to handle concurrent requests safely.
        """
        current = _utc(now)
        ref = self._db.collection(IDEMPOTENCY_COLLECTION).document(
            self._record_id(scope, principal, key)
        )
        snapshot = ref.get()
        if not snapshot.exists:
            return IdempotencyState.STARTED, None
        data = snapshot.to_dict() or {}
        expires_at = data.get("expiresAt")
        if not expires_at or _utc(expires_at) <= current:
            return IdempotencyState.STARTED, None
        if data.get("payloadHash") != self.payload_hash(payload):
            return IdempotencyState.PAYLOAD_MISMATCH, None
        if data.get("state") == "completed":
            return IdempotencyState.REPLAY, data.get("response")
        return IdempotencyState.IN_PROGRESS, None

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

    def run_atomically(
        self,
        *,
        scope: str,
        principal: str,
        key: str,
        payload: dict,
        operation: Callable,
        now: datetime | None = None,
    ) -> tuple[IdempotencyState, dict | None]:
        """Commit a business operation and its replay result in one transaction.

        ``operation`` must perform all reads before its first write and must not
        perform external side effects because Firestore may invoke it again.
        """
        current = _utc(now)
        ref = self._db.collection(IDEMPOTENCY_COLLECTION).document(
            self._record_id(scope, principal, key)
        )
        digest = self.payload_hash(payload)
        @firestore.transactional
        def execute(tx):
            snapshot = ref.get(transaction=tx)
            data = snapshot.to_dict() or {}
            expires_at = data.get("expiresAt")
            if snapshot.exists and expires_at and _utc(expires_at) > current:
                if data.get("payloadHash") != digest:
                    return IdempotencyState.PAYLOAD_MISMATCH, None
                if data.get("state") == "completed":
                    return IdempotencyState.REPLAY, data.get("response")
                return IdempotencyState.IN_PROGRESS, None

            # The operation's reads and writes and the idempotency result share
            # the same transaction. Concurrent retries observe the completed
            # record and return the original response without repeating writes.
            response = operation(tx)
            tx.set(ref, {
                "scope": scope,
                "payloadHash": digest,
                "state": "completed",
                "response": response,
                "createdAt": current,
                "completedAt": current,
                "expiresAt": current + IDEMPOTENCY_RETENTION,
            })
            return IdempotencyState.STARTED, response

        for attempt in range(3):
            transaction = self._db.transaction(max_attempts=10)
            try:
                return execute(transaction)
            except ValueError as error:
                if not isinstance(error.__cause__, Aborted) or attempt == 2:
                    raise
                # Start a fresh transaction after Firestore exhausts retries for
                # this transaction ID. The idempotency record makes replay safe.
                time.sleep(0.05 * (2**attempt))


def _utc(value: datetime | None) -> datetime:
    result = value or datetime.now(timezone.utc)
    if result.tzinfo is None:
        raise ValueError("Idempotency timestamps must include a timezone")
    return result.astimezone(timezone.utc)
