"""Accounts & Profiles endpoints for the authenticated Provider profile."""

from flask import Blueprint, current_app, g, jsonify

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.accounts_profiles import ProfileNotFound, ProfileValidationError
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    ProfileAccountNotAuthorized,
    ProfileMissingInStore,
)


accounts_blueprint = Blueprint("accounts", __name__, url_prefix="/api/v1/accounts")


def _service():
    return current_app.extensions.get("account_profile_service")


@accounts_blueprint.get("/me/profile")
def get_my_profile():
    caller, error = current_caller("provider")
    if error:
        return error
    service = _service()
    if service is None:
        return error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    try:
        profile = service.get_provider_profile(caller.account_id)
    except ProfileNotFound:
        return error_response(404, "NOT_FOUND", "The account profile was not found.")
    except Exception:
        current_app.logger.warning("account_profile_read_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    return jsonify({"data": profile, "meta": {"requestId": g.request_id}}), 200


@accounts_blueprint.patch("/me/profile")
def patch_my_profile():
    caller, error = current_caller("provider")
    if error:
        return error
    body, error = json_body()
    if error:
        return error
    service = _service()
    if service is None:
        return error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    try:
        profile = service.patch_provider_profile(caller.account_id, body)
    except ProfileValidationError as exc:
        return error_response(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except ProfileAccountNotAuthorized:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except (ProfileNotFound, ProfileMissingInStore):
        return error_response(404, "NOT_FOUND", "The account profile was not found.")
    except Exception:
        current_app.logger.warning("account_profile_update_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    return jsonify({"data": profile, "meta": {"requestId": g.request_id}}), 200
