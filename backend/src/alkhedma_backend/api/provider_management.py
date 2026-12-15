"""Protected Provider Management API endpoints."""

from flask import Blueprint, current_app, g, jsonify

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.provider_management import ProviderResourceNotFound
from alkhedma_backend.modules.provider_management.firestore_store import (
    ProviderAccountMissing,
    ProviderAccountNotAuthorized,
)
from alkhedma_backend.modules.provider_management.validation import ProviderValidationError


provider_management_blueprint = Blueprint("provider_management", __name__, url_prefix="/api/v1")


def _service():
    return current_app.extensions.get("provider_management_service")


def _run_read(method):
    caller, error = current_caller("provider")
    if error:
        return error
    service = _service()
    if service is None:
        return error_response(503, "SERVICE_UNAVAILABLE", "Provider Management is unavailable.")
    try:
        data = method(service, caller.account_id)
    except ProviderResourceNotFound:
        return error_response(404, "NOT_FOUND", "The requested provider resource was not found.")
    except Exception:
        current_app.logger.warning("provider_management_read_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Provider Management is unavailable.")
    return jsonify({"data": data, "meta": {"requestId": g.request_id}}), 200


def _run_replace(method):
    caller, error = current_caller("provider")
    if error:
        return error
    body, error = json_body()
    if error:
        return error
    service = _service()
    if service is None:
        return error_response(503, "SERVICE_UNAVAILABLE", "Provider Management is unavailable.")
    try:
        data = method(service, caller.account_id, body)
    except ProviderValidationError as exc:
        return error_response(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except ProviderAccountNotAuthorized:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except ProviderAccountMissing:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except Exception:
        current_app.logger.warning("provider_management_update_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Provider Management is unavailable.")
    return jsonify({"data": data, "meta": {"requestId": g.request_id}}), 200


@provider_management_blueprint.get("/provider-services/me")
def get_my_service():
    return _run_read(lambda service, account_id: service.get_service(account_id))


@provider_management_blueprint.put("/provider-services/me")
def replace_my_service():
    return _run_replace(lambda service, account_id, body: service.replace_service(account_id, body))


@provider_management_blueprint.get("/provider-coverage/me")
def get_my_coverage():
    return _run_read(lambda service, account_id: service.get_coverage(account_id))


@provider_management_blueprint.put("/provider-coverage/me")
def replace_my_coverage():
    return _run_replace(lambda service, account_id, body: service.replace_coverage(account_id, body))


@provider_management_blueprint.get("/provider-schedule/me")
def get_my_schedule():
    return _run_read(lambda service, account_id: service.get_schedule(account_id))


@provider_management_blueprint.put("/provider-schedule/me")
def replace_my_schedule():
    return _run_replace(lambda service, account_id, body: service.replace_schedule(account_id, body))
