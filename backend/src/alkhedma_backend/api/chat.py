"""Participant-only Booking Chat message endpoints."""

from __future__ import annotations

import uuid

from flask import Blueprint, current_app, g, jsonify, request

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.chat import (
    ChatConflict,
    ChatForbidden,
    ChatNotFound,
    ChatValidationError,
    validate_message_create,
)


chat_blueprint = Blueprint("chat", __name__, url_prefix="/api/v1/bookings")
_DEFAULT_LIMIT = 20
_MAXIMUM_LIMIT = 50


def _service():
    return current_app.extensions.get("chat_service")


def _invalid_booking_id(booking_id: str) -> bool:
    return not booking_id or len(booking_id) > 128


def _idempotency_key():
    value = request.headers.get("Idempotency-Key", "")
    try:
        parsed = uuid.UUID(value)
    except (ValueError, AttributeError, TypeError):
        return None
    return str(parsed) if str(parsed) == value.lower() else None


def _list_options():
    raw_limit = request.args.get("limit", str(_DEFAULT_LIMIT))
    try:
        limit = int(raw_limit)
    except (ValueError, TypeError):
        return None, error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"limit": ["invalid_integer"]}},
        )
    if limit < 1:
        return None, error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"limit": ["minimum_1"]}},
        )
    cursor = request.args.get("cursor")
    if cursor is not None and not cursor:
        return None, error_response(
            400, "INVALID_REQUEST", "The pagination cursor is invalid.",
            {"fieldErrors": {"cursor": ["invalid_cursor"]}},
        )
    return {"limit": min(limit, _MAXIMUM_LIMIT), "cursor": cursor}, None


def _invoke(callback):
    service = _service()
    if service is None:
        return None, _unavailable()
    try:
        return callback(service), None
    except ChatNotFound:
        return None, error_response(404, "NOT_FOUND", "The Booking Chat was not found.")
    except ChatForbidden:
        return None, error_response(
            403, "FORBIDDEN", "The account is not permitted to access this Booking Chat."
        )
    except ChatValidationError as exc:
        if set(exc.field_errors) == {"cursor"}:
            return None, error_response(
                400, "INVALID_REQUEST", "The pagination cursor is invalid.",
                {"fieldErrors": exc.field_errors},
            )
        return None, error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except ChatConflict as exc:
        return None, error_response(
            409, exc.code, "The Chat request conflicts with current server state."
        )
    except Exception:
        current_app.logger.warning("chat_operation_failed")
        return None, _unavailable()


def _unavailable():
    return error_response(503, "SERVICE_UNAVAILABLE", "Chat service is unavailable.")


@chat_blueprint.get("/<booking_id>/chat/messages")
def list_chat_messages(booking_id: str):
    caller, error = current_caller()
    if error:
        return error
    if _invalid_booking_id(booking_id):
        return error_response(400, "INVALID_REQUEST", "The Booking ID is invalid.")
    options, error = _list_options()
    if error:
        return error
    result, error = _invoke(
        lambda service: service.list_messages(caller=caller, booking_id=booking_id, **options)
    )
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


@chat_blueprint.post("/<booking_id>/chat/messages")
def send_chat_message(booking_id: str):
    caller, error = current_caller()
    if error:
        return error
    if _invalid_booking_id(booking_id):
        return error_response(400, "INVALID_REQUEST", "The Booking ID is invalid.")
    body, error = json_body()
    if error:
        return error
    try:
        command = validate_message_create(body)
    except ChatValidationError as exc:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    key = _idempotency_key()
    if key is None:
        return error_response(
            400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required."
        )
    result, error = _invoke(
        lambda service: service.send(
            caller=caller, booking_id=booking_id, key=key, payload=command
        )
    )
    if error:
        return error
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 201
