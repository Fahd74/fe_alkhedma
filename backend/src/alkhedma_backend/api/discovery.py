"""Protected read-only Provider Discovery endpoints."""

from __future__ import annotations

from flask import Blueprint, current_app, g, jsonify, request

from alkhedma_backend.api.protected import current_caller, error_response
from alkhedma_backend.application.discovery import DiscoveryNotFound, DiscoveryValidationError


discovery_blueprint = Blueprint("discovery", __name__, url_prefix="/api/v1/discovery")


def _service():
    return current_app.extensions.get("discovery_service")


def _authorized_service():
    _, error = current_caller()
    if error:
        return None, error
    service = _service()
    if service is None:
        return None, error_response(503, "SERVICE_UNAVAILABLE", "Discovery is unavailable.")
    return service, None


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


def _run_authorized(service, callback):
    try:
        return callback(service), None
    except DiscoveryNotFound:
        return None, error_response(404, "NOT_FOUND", "The Provider was not found.")
    except DiscoveryValidationError as exc:
        if set(exc.field_errors) == {"cursor"}:
            return None, error_response(
                400,
                "INVALID_REQUEST",
                "The pagination cursor is invalid.",
                {"fieldErrors": exc.field_errors},
            )
        return None, error_response(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except Exception:
        current_app.logger.warning("discovery_read_failed")
        return None, error_response(503, "SERVICE_UNAVAILABLE", "Discovery is unavailable.")


def _run(callback):
    service, error = _authorized_service()
    if error:
        return None, error
    return _run_authorized(service, callback)


@discovery_blueprint.get("/providers")
def search_providers():
    service, error = _authorized_service()
    if error:
        return error
    governorate_id = request.args.get("governorateId")
    if governorate_id is None or not governorate_id:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"governorateId": ["required"]}},
        )
    if len(governorate_id) > 128:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"governorateId": ["invalid_length"]}},
        )
    options, error = _list_options()
    if error:
        return error
    service_category_id = request.args.get("serviceCategoryId")
    if service_category_id is not None and (not service_category_id or len(service_category_id) > 128):
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"serviceCategoryId": ["invalid_length"]}},
        )
    name = request.args.get("name")
    if name is not None and not 1 <= len(name) <= 100:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"name": ["invalid_length"]}},
        )
    sort_by = request.args.get("sortBy")
    if sort_by is not None and sort_by not in {"rating", "startingPrice"}:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": {"sortBy": ["invalid_value"]}},
        )
    try:
        rows, pagination = service.search_providers(
            governorate_id=governorate_id,
            service_category_id=service_category_id,
            name=name,
            sort_by=sort_by,
            **options,
        )
    except DiscoveryValidationError as exc:
        return error_response(
            422, "VALIDATION_ERROR", "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except Exception:
        current_app.logger.warning("discovery_search_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Discovery is unavailable.")
    return jsonify({"data": rows, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


@discovery_blueprint.get("/providers/<provider_id>")
def get_provider_details(provider_id: str):
    result, error = _run(lambda service: service.get_provider_details(provider_id))
    if error:
        return error
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 200


@discovery_blueprint.get("/service-categories")
def list_service_categories():
    service, error = _authorized_service()
    if error:
        return error
    options, error = _list_options()
    if error:
        return error
    result, error = _run_authorized(service, lambda service: service.list_service_categories(**options))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200


@discovery_blueprint.get("/governorates")
def list_governorates():
    service, error = _authorized_service()
    if error:
        return error
    options, error = _list_options()
    if error:
        return error
    result, error = _run_authorized(service, lambda service: service.list_governorates(**options))
    if error:
        return error
    data, pagination = result
    return jsonify({"data": data, "pagination": pagination, "meta": {"requestId": g.request_id}}), 200
