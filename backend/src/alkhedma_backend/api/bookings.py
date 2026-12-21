"""Booking create and participant read endpoints."""

from __future__ import annotations

import re
import uuid

from flask import Blueprint, current_app, g, jsonify, request

from alkhedma_backend.application.booking import (
    BookingConflict,
    BookingDependenciesUnavailable,
    BookingForbidden,
    BookingNotFound,
    BookingUnauthenticated,
    BookingValidationError,
    validate_booking_create,
    validate_booking_lifecycle_command,
    validate_booking_request_patch,
    validate_negotiation_command,
    validate_party_display_batch,
)
from alkhedma_backend.infrastructure.firebase import FirebaseTokenError


booking_blueprint = Blueprint("bookings", __name__, url_prefix="/api/v1/bookings")
_HISTORY_STATUSES = {"completed", "cancelled", "rejected"}
_MONTH = re.compile(r"^[0-9]{4}-(0[1-9]|1[0-2])$")


def _error(status: int, code: str, message: str, details=None):
    error = {"code": code, "message": message}
    if details:
        error["details"] = details
    return jsonify({"error": error, "meta": {"requestId": g.request_id}}), status


def _token():
    header = request.headers.get("Authorization", "")
    scheme, _, value = header.partition(" ")
    if scheme.casefold() != "bearer" or not value.strip():
        return None
    return value.strip()


def _key():
    value = request.headers.get("Idempotency-Key", "")
    try:
        parsed = uuid.UUID(value)
        return str(parsed) if str(parsed) == value.lower() else None
    except (ValueError, AttributeError):
        return None


def _service():
    return current_app.extensions.get("booking_service")


def _invoke(callback):
    token = _token()
    if token is None:
        return None, _error(401, "UNAUTHENTICATED", "A valid Firebase ID Token is required.")
    service = _service()
    if service is None:
        return None, _error(503, "SERVICE_UNAVAILABLE", "Booking service is unavailable.")
    try:
        return callback(service, token), None
    except (FirebaseTokenError, BookingUnauthenticated):
        return None, _error(401, "UNAUTHENTICATED", "The Firebase identity could not be verified.")
    except BookingForbidden:
        return None, _error(403, "FORBIDDEN", "The account is not permitted to access this Booking operation.")
    except BookingNotFound:
        return None, _error(404, "NOT_FOUND", "The Booking was not found.")
    except BookingValidationError as error:
        if set(error.field_errors) == {"cursor"}:
            return None, _error(400, "INVALID_REQUEST", "The pagination cursor is invalid.", {"fieldErrors": error.field_errors})
        return None, _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": error.field_errors})
    except BookingConflict as error:
        return None, _error(409, error.code, "The Booking request conflicts with current server state.")
    except BookingDependenciesUnavailable:
        return None, _error(503, "SERVICE_UNAVAILABLE", "A required Booking dependency is unavailable.")
    except Exception:
        current_app.logger.warning("booking_operation_failed")
        return None, _error(503, "SERVICE_UNAVAILABLE", "Booking service is unavailable.")


def _list_options(*, require_month=False):
    limit_value = request.args.get("limit", "20")
    try:
        limit = int(limit_value)
    except (ValueError, TypeError):
        return None, _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": {"limit": ["invalid_integer"]}})
    if limit < 1:
        return None, _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": {"limit": ["minimum_1"]}})
    limit = min(limit, 50)
    cursor = request.args.get("cursor")
    if cursor is not None and not cursor:
        return None, _error(400, "INVALID_REQUEST", "The pagination cursor is invalid.", {"fieldErrors": {"cursor": ["invalid_cursor"]}})
    month = request.args.get("month") if require_month else None
    if require_month and (not isinstance(month, str) or not _MONTH.fullmatch(month)):
        return None, _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": {"month": ["invalid_month"]}})
    options = {"limit": limit, "cursor": cursor}
    if require_month:
        options["month"] = month
    return options, None


@booking_blueprint.post("")
def create_booking():
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if body is None:
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    try:
        command = validate_booking_create(body)
    except BookingValidationError as error:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": error.field_errors})
    key = _key()
    if key is None:
        return _error(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    result, error = _invoke(lambda service, token: service.create(token=token, key=key, payload=command))
    if error:
        return error
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 201


@booking_blueprint.get("/<booking_id>")
def get_booking(booking_id: str):
    if not booking_id or len(booking_id) > 128:
        return _error(400, "INVALID_REQUEST", "The Booking ID is invalid.")
    result, error = _invoke(lambda service, token: service.get(token=token, booking_id=booking_id))
    if error:
        return error
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 200


@booking_blueprint.post("/party-display/batch")
def get_booking_party_display_batch():
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if body is None:
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    try:
        booking_ids = validate_party_display_batch(body)
    except BookingValidationError as error:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": error.field_errors})
    result, error = _invoke(
        lambda service, token: service.get_party_display_batch(token=token, booking_ids=booking_ids)
    )
    if error:
        return error
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 200


@booking_blueprint.patch("/<booking_id>/request")
def edit_booking_request(booking_id: str):
    if not booking_id or len(booking_id) > 128:
        return _error(400, "INVALID_REQUEST", "The Booking ID is invalid.")
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if body is None:
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    try:
        command = validate_booking_request_patch(body)
    except BookingValidationError as error:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": error.field_errors})
    key = _key()
    if key is None:
        return _error(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    result, error = _invoke(
        lambda service, token: service.edit_request(
            token=token, booking_id=booking_id, key=key, payload=command
        )
    )
    if error:
        return error
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 200


@booking_blueprint.get("/me/active")
def list_active_bookings():
    options, error = _list_options()
    if error:
        return error
    result, error = _invoke(lambda service, token: service.list_active(token=token, **options))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


@booking_blueprint.get("/me/history")
def list_booking_history():
    options, error = _list_options()
    if error:
        return error
    status = request.args.get("status")
    if status is not None and status not in _HISTORY_STATUSES:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": {"status": ["invalid_status"]}})
    result, error = _invoke(lambda service, token: service.list_history(token=token, **options, status=status))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


@booking_blueprint.get("/me/schedule")
def list_provider_schedule():
    options, error = _list_options(require_month=True)
    if error:
        return error
    result, error = _invoke(lambda service, token: service.list_schedule(token=token, **options))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


def _negotiation_list(booking_id: str, *, proposals: bool):
    if not booking_id or len(booking_id) > 128:
        return _error(400, "INVALID_REQUEST", "The Booking ID is invalid.")
    options, error = _list_options()
    if error:
        return error
    method = "list_appointment_proposals" if proposals else "list_offers"
    result, error = _invoke(lambda service, token: getattr(service, method)(
        token=token, booking_id=booking_id, **options
    ))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


def _negotiation_command(booking_id: str, operation: str, *, kind: str, record_id: str | None = None):
    if not booking_id or len(booking_id) > 128 or (record_id is not None and (not record_id or len(record_id) > 128)):
        return _error(400, "INVALID_REQUEST", "The Booking or proposal ID is invalid.")
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if body is None:
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    try:
        command = validate_negotiation_command(kind, body)
    except BookingValidationError as error:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": error.field_errors})
    key = _key()
    if key is None:
        return _error(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    result, error = _invoke(lambda service, token: service.negotiate(
        token=token, operation=operation, booking_id=booking_id, record_id=record_id,
        key=key, payload=command,
    ))
    if error:
        return error
    status = 201 if operation.endswith("create") else 200
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), status


def _lifecycle_command(
    booking_id: str,
    operation: str,
    *,
    kind: str,
    clarification_id: str | None = None,
):
    if (
        not booking_id
        or len(booking_id) > 128
        or (clarification_id is not None and (not clarification_id or len(clarification_id) > 128))
    ):
        return _error(400, "INVALID_REQUEST", "The Booking or clarification ID is invalid.")
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if body is None:
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    try:
        command = validate_booking_lifecycle_command(kind, body)
    except BookingValidationError as error:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": error.field_errors})
    key = _key()
    if key is None:
        return _error(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    result, error = _invoke(lambda service, token: service.mutate(
        token=token,
        operation=operation,
        booking_id=booking_id,
        clarification_id=clarification_id,
        key=key,
        payload=command,
    ))
    if error:
        return error
    status = 201 if operation == "clarification_create" else 200
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), status


@booking_blueprint.get("/<booking_id>/clarifications")
def list_booking_clarifications(booking_id: str):
    if not booking_id or len(booking_id) > 128:
        return _error(400, "INVALID_REQUEST", "The Booking ID is invalid.")
    options, error = _list_options()
    if error:
        return error
    result, error = _invoke(lambda service, token: service.list_clarifications(
        token=token, booking_id=booking_id, **options
    ))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


@booking_blueprint.post("/<booking_id>/clarifications")
def create_booking_clarification(booking_id: str):
    return _lifecycle_command(booking_id, "clarification_create", kind="clarification_create")


@booking_blueprint.post("/<booking_id>/clarifications/<clarification_id>/response")
def respond_to_booking_clarification(booking_id: str, clarification_id: str):
    return _lifecycle_command(
        booking_id,
        "clarification_respond",
        kind="clarification_response",
        clarification_id=clarification_id,
    )


@booking_blueprint.post("/<booking_id>/reject")
def reject_booking(booking_id: str):
    return _lifecycle_command(booking_id, "reject", kind="reject")


@booking_blueprint.post("/<booking_id>/cancel")
def cancel_booking(booking_id: str):
    return _lifecycle_command(booking_id, "cancel", kind="cancel")


@booking_blueprint.post("/<booking_id>/status-transitions")
def transition_booking_status(booking_id: str):
    return _lifecycle_command(booking_id, "status_transition", kind="status")


@booking_blueprint.get("/<booking_id>/offers")
def list_booking_offers(booking_id: str):
    return _negotiation_list(booking_id, proposals=False)


@booking_blueprint.post("/<booking_id>/offers")
def create_booking_offer(booking_id: str):
    return _negotiation_command(booking_id, "offer_create", kind="offer_create")


@booking_blueprint.post("/<booking_id>/offers/<offer_id>/accept")
def accept_booking_offer(booking_id: str, offer_id: str):
    return _negotiation_command(booking_id, "offer_accept", kind="decision", record_id=offer_id)


@booking_blueprint.post("/<booking_id>/offers/<offer_id>/reject")
def reject_booking_offer(booking_id: str, offer_id: str):
    return _negotiation_command(booking_id, "offer_reject", kind="decision", record_id=offer_id)


@booking_blueprint.get("/<booking_id>/appointment-proposals")
def list_booking_appointment_proposals(booking_id: str):
    return _negotiation_list(booking_id, proposals=True)


@booking_blueprint.post("/<booking_id>/appointment-proposals")
def create_booking_appointment_proposal(booking_id: str):
    return _negotiation_command(booking_id, "appointment_create", kind="appointment_create")


@booking_blueprint.post("/<booking_id>/appointment-proposals/<proposal_id>/accept")
def accept_booking_appointment_proposal(booking_id: str, proposal_id: str):
    return _negotiation_command(booking_id, "appointment_accept", kind="decision", record_id=proposal_id)


@booking_blueprint.post("/<booking_id>/appointment-proposals/<proposal_id>/decline")
def decline_booking_appointment_proposal(booking_id: str, proposal_id: str):
    return _negotiation_command(booking_id, "appointment_decline", kind="decision", record_id=proposal_id)
