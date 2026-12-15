"""Signed opaque cursors shared by Discovery's Firestore and reference lists."""

from __future__ import annotations

import base64
import hashlib
import hmac
import json


class DiscoveryCursorCodec:
    def __init__(self, key: bytes) -> None:
        if not isinstance(key, bytes) or len(key) < 32:
            raise ValueError("Discovery cursor key must contain at least 32 bytes")
        self._key = key

    def encode(self, last_id: str, context: dict) -> str:
        payload = json.dumps(
            {"lastId": last_id, "contextHash": _context_hash(context)},
            sort_keys=True,
            separators=(",", ":"),
        ).encode("utf-8")
        signature = hmac.new(self._key, payload, hashlib.sha256).digest()
        return base64.urlsafe_b64encode(payload + signature).rstrip(b"=").decode("ascii")

    def decode(self, cursor: str, context: dict) -> str:
        try:
            if not isinstance(cursor, str) or not cursor:
                raise ValueError
            packed = base64.b64decode(
                cursor.encode("ascii") + b"=" * (-len(cursor) % 4),
                altchars=b"-_",
                validate=True,
            )
            if len(packed) <= hashlib.sha256().digest_size:
                raise ValueError
            payload, signature = packed[:-32], packed[-32:]
            expected = hmac.new(self._key, payload, hashlib.sha256).digest()
            if not hmac.compare_digest(signature, expected):
                raise ValueError
            value = json.loads(payload.decode("utf-8"))
            last_id = value.get("lastId")
            if value.get("contextHash") != _context_hash(context):
                raise ValueError
            if not isinstance(last_id, str) or not last_id:
                raise ValueError
            return last_id
        except (ValueError, UnicodeDecodeError, json.JSONDecodeError, TypeError):
            raise ValueError("invalid_cursor") from None


def _context_hash(context: dict) -> str:
    encoded = json.dumps(context, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()
