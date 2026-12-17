"""Signed opaque cursor for provider Review listing."""

from __future__ import annotations

import base64
import hashlib
import hmac
import json


class ReviewCursorCodec:
    def __init__(self, key: bytes) -> None:
        if not isinstance(key, bytes) or len(key) < 32:
            raise ValueError("Review cursor key must contain at least 32 bytes")
        self._key = key

    def encode(self, review_id: str, provider_id: str) -> str:
        payload = json.dumps(
            {"reviewId": review_id, "providerId": provider_id},
            sort_keys=True,
            separators=(",", ":"),
        ).encode("utf-8")
        signature = hmac.new(self._key, payload, hashlib.sha256).digest()
        return base64.urlsafe_b64encode(payload + signature).rstrip(b"=").decode("ascii")

    def decode(self, cursor: str, provider_id: str) -> str:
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
            review_id = value.get("reviewId")
            if value.get("providerId") != provider_id:
                raise ValueError
            if not isinstance(review_id, str) or not review_id:
                raise ValueError
            return review_id
        except (ValueError, UnicodeDecodeError, json.JSONDecodeError, TypeError):
            raise ValueError("invalid_cursor") from None
