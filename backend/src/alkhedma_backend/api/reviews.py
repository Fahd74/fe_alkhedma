"""Protected Reviews & Ratings API endpoints."""

from __future__ import annotations

import uuid

from flask import Blueprint, current_app, g, jsonify, request

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.reviews import (
    ReviewConflict,
    ReviewForbidden,
    ReviewNotFound,
    ReviewValidationError,
)
from alkhedma_backend.modules.reviews.firestore_store import ReviewQueryError


reviews_blueprint = Blueprint("reviews", __name__, url_prefix="/api/v1")


def _service():
    return current_app.extensions.get("reviews_service")


def _key():
    value = request.headers.get("Idempotency-Key", "")
    try:
        parsed = uuid.UUID(value)
    except (ValueError, AttributeError):
        return None
    return str(parsed) if str(parsed) == value.lower() else None


def _list_options():
    value = request.args.get("limit", "20")
    try:
        limit = int(value)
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
    return {"limit": min(limit, 50), "cursor": cursor}, None


def _run(callback, *, caller=None, role=None):
    if caller is None:
        caller, error = current_caller(role)
        if error:
            return error
    service = _service()
    if service is None:
        return error_response(503, "SERVICE_UNAVAILABLE", "Reviews are unavailable.")
    try:
        response, status = callback(service, caller)
        return jsonify({"data": response, "meta": {"requestId": g.request_id}}), status
    except ReviewValidationError as exc:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except ReviewForbidden:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this Review operation.")
    except ReviewNotFound:
        return error_response(404, "NOT_FOUND", "The requested Review resource was not found.")
    except ReviewConflict as exc:
        return error_response(409, exc.code, "The Review operation conflicts with current server state.")
    except ReviewQueryError:
        return error_response(
            400, "INVALID_REQUEST", "The pagination cursor is invalid.",
            {"fieldErrors": {"cursor": ["invalid_cursor"]}},
        )
    except Exception:
        current_app.logger.warning("review_operation_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Reviews are unavailable.")


@reviews_blueprint.get("/providers/<provider_id>/reviews")
def list_provider_reviews(provider_id: str):
    caller, error = current_caller()
    if error:
        return error
    options, error = _list_options()
    if error:
        return error
    service = _service()
    if service is None:
        return error_response(503, "SERVICE_UNAVAILABLE", "Reviews are unavailable.")
    try:
        reviews, pagination = service.list_provider_reviews(
            provider_id=provider_id, **options
        )
    except ReviewValidationError as exc:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except ReviewNotFound:
        return error_response(404, "NOT_FOUND", "The Provider was not found.")
    except ReviewQueryError:
        return error_response(
            400, "INVALID_REQUEST", "The pagination cursor is invalid.",
            {"fieldErrors": {"cursor": ["invalid_cursor"]}},
        )
    except Exception:
        current_app.logger.warning("review_list_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Reviews are unavailable.")
    return jsonify({
        "data": reviews,
        "pagination": pagination,
        "meta": {"requestId": g.request_id},
    }), 200
@reviews_blueprint.post("/bookings/<booking_id>/review")
def publish_review(booking_id: str):
    caller, error = current_caller("customer")
    if error:
        return error
    key = _key()
    if key is None:
        return error_response(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    body, error = json_body()
    if error:
        return error
    return _run(
        lambda service, caller: (service.publish_review(caller, booking_id, key, body), 201),
        caller=caller,
    )


@reviews_blueprint.post("/reviews/<review_id>/reply")
def publish_review_reply(review_id: str):
    caller, error = current_caller("provider")
    if error:
        return error
    key = _key()
    if key is None:
        return error_response(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    body, error = json_body()
    if error:
        return error
    return _run(
        lambda service, caller: (service.publish_reply(caller, review_id, key, body), 200),
        caller=caller,
    )
