"""Authenticated Shared Media API endpoints."""

from __future__ import annotations

import uuid

from flask import Blueprint, current_app, g, jsonify
from flask import request

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.media import (
    MediaConflict,
    MediaDependenciesUnavailable,
    MediaForbidden,
    MediaNotFound,
    MediaService,
    MediaValidationError,
)


media_blueprint = Blueprint("media", __name__, url_prefix="/api/v1/media")


def _service():
    return current_app.extensions.get("media_service")


def _key():
    value = request.headers.get("Idempotency-Key", "")
    try:
        parsed = uuid.UUID(value)
    except (ValueError, AttributeError):
        return None
    return value if str(parsed) == value.lower() else None


def _authorized_service():
    caller, error = current_caller()
    if error:
        return None, None, error
    service = _service()
    if service is None:
        return None, None, error_response(503, "SERVICE_UNAVAILABLE", "Media service is unavailable.")
    return caller, service, None


def _run(callback):
    try:
        result = callback()
    except MediaValidationError as exc:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except MediaForbidden:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this Media operation.")
    except MediaNotFound:
        return error_response(404, "NOT_FOUND", "The Media resource was not found.")
    except MediaConflict as exc:
        code = "IDEMPOTENCY_KEY_REUSED" if exc.code == "IDEMPOTENCY_KEY_REUSED" else "CONFLICT"
        return error_response(409, code, "The Media operation conflicts with current server state.")
    except MediaDependenciesUnavailable:
        current_app.logger.warning("media_dependencies_unavailable")
        return error_response(503, "SERVICE_UNAVAILABLE", "Media service is unavailable.")
    except Exception:
        current_app.logger.warning("media_operation_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Media service is unavailable.")
    response = jsonify({"data": result, "meta": {"requestId": g.request_id}})
    response.headers["Cache-Control"] = "no-store"
    return response


@media_blueprint.post("/upload-sessions")
def create_upload_session():
    caller, service, error = _authorized_service()
    if error:
        return error
    key = _key()
    if key is None:
        return error_response(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    body, error = json_body()
    if error:
        return error
    response = _run(lambda: service.create_upload_session(caller, key, body))
    if isinstance(response, tuple):
        return response
    response.status_code = 201
    return response


@media_blueprint.post("/<media_asset_id>/complete")
def complete_upload(media_asset_id: str):
    caller, service, error = _authorized_service()
    if error:
        return error
    key = _key()
    if key is None:
        return error_response(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    body, error = json_body()
    if error:
        return error
    return _run(lambda: service.complete_upload(caller, media_asset_id, key, body))


@media_blueprint.get("/<media_asset_id>/download-url")
def get_download_url(media_asset_id: str):
    caller, service, error = _authorized_service()
    if error:
        return error
    return _run(lambda: service.get_download_url(caller, media_asset_id))


@media_blueprint.delete("/<media_asset_id>")
def delete_asset(media_asset_id: str):
    caller, service, error = _authorized_service()
    if error:
        return error

    def delete():
        service.delete_asset(caller, media_asset_id)
        return {"accepted": True}

    return _run(delete)
