"""Firestore persistence for BookingChat messages.

The BookingChat aggregate root is created by Booking acceptance inside the
acceptance transaction. Chat owns message creation and the participant read
model only; it never changes Booking lifecycle state and never dispatches push
notifications for regular messages.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
from datetime import datetime, timezone

from firebase_admin import firestore

from alkhedma_backend.application.chat import (
    ChatConflict,
    ChatForbidden,
    ChatNotFound,
    ChatValidationError,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
    IdempotencyState,
)


BOOKINGS = "bookings"
BOOKING_CHATS = "bookingChats"
MESSAGES = "messages"

# Chat availability contract (decision 20 Dec 2026): writable while the
# Booking is active after acceptance, read-only after Completed/Cancelled.
# Rejected has no Chat at all: rejection is pre-acceptance and the chat root
# is created atomically on acceptance, so no legitimate messages can exist.
# This intentionally excludes Rejected despite SRS v2.1 FR-CHAT-005 wording;
# see docs/security/SH-SEC-01-authorization-matrix.md for the recorded
# conflict. Rules (chatIsReadable) and Flutter (ChatCubit) mirror this set.
WRITABLE_STATUSES = ("Accepted", "On The Way", "In Progress")
READABLE_STATUSES = WRITABLE_STATUSES + ("Completed", "Cancelled")
PARTICIPANT_FIELDS = {"customer": "customerAccountId", "provider": "providerAccountId"}


class FirestoreChatRepository:
    """Implements Chat's atomic message command and participant-scoped reads."""

    def __init__(self, db, idempotency: FirestoreIdempotencyStore) -> None:
        self._db = db
        self._idempotency = idempotency
        self._cursor_key = idempotency.derive_key("alkhedma.chat.cursor.v1")

    def send_message(
        self,
        *,
        firebase_uid: str,
        account_id: str,
        role: str,
        booking_id: str,
        key: str,
        payload: dict,
    ) -> dict:
        now = datetime.now(timezone.utc)
        state, response = self._idempotency.run_atomically(
            scope="chat.message.create",
            principal=firebase_uid,
            key=key,
            payload={"bookingId": booking_id, "text": payload["text"]},
            operation=lambda tx: self._create_in_transaction(
                tx,
                account_id=account_id,
                role=role,
                booking_id=booking_id,
                text=payload["text"],
                now=now,
            ),
            now=now,
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise ChatConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.IN_PROGRESS:
            raise ChatConflict("IDEMPOTENCY_IN_PROGRESS")
        if not isinstance(response, dict):
            raise RuntimeError("Chat idempotency record has no response")
        return response

    def _create_in_transaction(self, tx, *, account_id: str, role: str, booking_id: str,
                               text: str, now: datetime) -> dict:
        booking_ref = self._db.collection(BOOKINGS).document(booking_id)
        booking_snapshot = booking_ref.get(transaction=tx)
        if not booking_snapshot.exists:
            raise ChatNotFound()
        booking = booking_snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise ChatNotFound()
        participant_field = PARTICIPANT_FIELDS.get(role)
        if participant_field is None or booking.get(participant_field) != account_id:
            raise ChatForbidden()
        # Booking remains the single owner of eligibility. Revalidate the current
        # server state so a stale composer cannot write to a closed conversation.
        if booking.get("status") not in WRITABLE_STATUSES:
            raise ChatConflict("STATE_CONFLICT")

        chat_ref = self._db.collection(BOOKING_CHATS).document(booking_id)
        chat_snapshot = chat_ref.get(transaction=tx)
        message_ref = chat_ref.collection(MESSAGES).document()
        message = {
            "messageId": message_ref.id,
            "senderRole": role,
            "text": text,
            "createdAt": now,
        }
        if not chat_snapshot.exists:
            # Booking acceptance creates the root atomically; recreate it only to
            # keep the participant read path consistent with that contract.
            tx.create(chat_ref, {})
        tx.create(message_ref, message)
        # Architecture Section 18.6: message creation and Booking activity
        # ordering share one transaction. This is not a Booking lifecycle
        # mutation, so version and expectedVersion are untouched.
        tx.update(booking_ref, {"latestActivityAt": now})
        return _message_to_api(message_ref.id, message)

    def list_messages(self, *, account_id: str, booking_id: str, limit: int,
                      cursor: str | None):
        booking_snapshot = self._db.collection(BOOKINGS).document(booking_id).get()
        if not booking_snapshot.exists:
            raise ChatNotFound()
        booking = booking_snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise ChatNotFound()
        if booking.get("status") not in READABLE_STATUSES:
            raise ChatConflict("STATE_CONFLICT")

        chat_ref = self._db.collection(BOOKING_CHATS).document(booking_id)
        if not chat_ref.get().exists:
            raise ChatNotFound()

        context = {"kind": "chatMessages", "bookingId": booking_id, "accountId": account_id}
        collection = chat_ref.collection(MESSAGES)
        # Newest first with a message ID descending tie-break, as frozen by the
        # shared contract. Reversing the automatic single-field index preserves
        # that order while the signed cursor keeps pagination stable.
        query = collection.order_by(
            "createdAt", direction=firestore.Query.DESCENDING
        ).order_by("__name__", direction=firestore.Query.DESCENDING)
        if cursor:
            message_id = self._decode_cursor(cursor, context)
            snapshot = collection.document(message_id).get()
            if not snapshot.exists:
                raise ChatValidationError({"cursor": ["invalid_cursor"]})
            query = query.start_after(snapshot)
        documents = list(query.limit(limit + 1).stream())
        has_more = len(documents) > limit
        page = documents[:limit]
        next_cursor = self._encode_cursor(page[-1].id, context) if has_more and page else None
        return [_message_to_api(snapshot.id, snapshot.to_dict() or {}) for snapshot in page], {
            "nextCursor": next_cursor,
            "hasMore": has_more,
        }

    def _encode_cursor(self, message_id: str, context: dict) -> str:
        payload = json.dumps(
            {"documentId": message_id, "contextHash": _context_hash(context)},
            sort_keys=True,
            separators=(",", ":"),
        ).encode("utf-8")
        signature = hmac.new(self._cursor_key, payload, hashlib.sha256).digest()
        return base64.urlsafe_b64encode(payload + signature).rstrip(b"=").decode("ascii")

    def _decode_cursor(self, cursor: str, context: dict) -> str:
        try:
            packed = base64.b64decode(
                cursor.encode("ascii") + b"=" * (-len(cursor) % 4),
                altchars=b"-_",
                validate=True,
            )
            if len(packed) <= hashlib.sha256().digest_size:
                raise ValueError
            payload, signature = packed[:-32], packed[-32:]
            expected = hmac.new(self._cursor_key, payload, hashlib.sha256).digest()
            if not hmac.compare_digest(signature, expected):
                raise ValueError
            value = json.loads(payload.decode("utf-8"))
            if value.get("contextHash") != _context_hash(context):
                raise ValueError
            message_id = value.get("documentId")
            if not isinstance(message_id, str) or not message_id:
                raise ValueError
            return message_id
        except (ValueError, UnicodeDecodeError, json.JSONDecodeError, TypeError):
            raise ChatValidationError({"cursor": ["invalid_cursor"]}) from None


def _message_to_api(message_id: str, message: dict) -> dict:
    return {
        "messageId": message.get("messageId", message_id),
        "senderRole": message.get("senderRole"),
        "text": message.get("text"),
        "createdAt": _iso(message.get("createdAt")),
    }


def _iso(value: datetime | None) -> str | None:
    if not isinstance(value, datetime):
        return None
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def _context_hash(context: dict) -> str:
    encoded = json.dumps(context, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()
