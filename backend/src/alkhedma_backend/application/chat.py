"""Chat message command validation and application-level errors."""

from __future__ import annotations

import logging


MAX_MESSAGE_LENGTH = 1000


class ChatError(Exception):
    """Base class for safe Chat application errors."""


class ChatNotFound(ChatError):
    pass


class ChatForbidden(ChatError):
    pass


class ChatConflict(ChatError):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


class ChatValidationError(ChatError):
    def __init__(self, field_errors: dict[str, list[str]]):
        self.field_errors = field_errors
        super().__init__("Chat request validation failed")


class ChatService:
    """Expose participant-scoped Chat commands and reads to the API layer.

    Identity is resolved by the shared identity-access service before this
    capability is reached, so the caller arrives with a trusted account ID and
    fixed role. Chat never dispatches push notifications for regular messages.
    """

    def __init__(self, repository, logger=None) -> None:
        self._repository = repository
        self._logger = logger or logging.getLogger(__name__)

    def send(self, *, caller, booking_id: str, key: str, payload: dict) -> dict:
        return self._repository.send_message(
            firebase_uid=caller.firebase_uid,
            account_id=caller.account_id,
            role=caller.role,
            booking_id=booking_id,
            key=key,
            payload=payload,
        )

    def list_messages(self, *, caller, booking_id: str, limit: int, cursor: str | None):
        return self._repository.list_messages(
            account_id=caller.account_id,
            booking_id=booking_id,
            limit=limit,
            cursor=cursor,
        )


def validate_message_create(body: object) -> dict:
    """Validate the frozen ``MessageCreate`` DTO without altering the text.

    Messages are immutable once sent, so the accepted text is persisted exactly
    as received. The frozen contract is ``text`` only, a string of 1-1,000
    characters, and no additional properties.
    """
    if not isinstance(body, dict):
        raise ChatValidationError({"body": ["invalid_object"]})

    errors: dict[str, list[str]] = {}
    if set(body) - {"text"}:
        errors["body"] = ["unexpected_field"]
    if "text" not in body:
        errors["text"] = ["required"]
    else:
        text = body["text"]
        if not isinstance(text, str):
            errors["text"] = ["invalid_type"]
        elif not 1 <= len(text) <= MAX_MESSAGE_LENGTH:
            errors["text"] = ["invalid_length"]

    if errors:
        raise ChatValidationError(errors)
    return {"text": body["text"]}
