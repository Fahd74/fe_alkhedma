"""Authenticated current-account and role-profile endpoints."""

from flask import Blueprint, current_app, g, jsonify

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.accounts_profiles import (
    ProfilePictureNotUsable,
    ProfilePictureUnavailable,
    ProfileValidationError,
)
from alkhedma_backend.modules.accounts_profiles.firestore_profiles import (
    AccountNotAuthorized,
    AccountNotFound,
    ProfileInvariantViolation,
    ProfileNotFound,
)


accounts_blueprint = Blueprint("accounts", __name__, url_prefix="/api/v1/accounts")


def _service():
    return current_app.extensions.get("account_profile_service")


def _authorize():
    caller, error = current_caller()
    if error:
        return None, None, error
    service = _service()
    if service is None:
        return None, None, error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    return caller, service, None


@accounts_blueprint.get("/me")
def get_my_account():
    caller, service, error = _authorize()
    if error:
        return error
    try:
        account = service.get_account(caller.account_id)
    except AccountNotFound:
        return error_response(404, "NOT_FOUND", "The account was not found.")
    except ProfileNotFound:
        return error_response(404, "NOT_FOUND", "The account profile was not found.")
    except ProfileInvariantViolation:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except AccountNotAuthorized:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except Exception:
        current_app.logger.warning("account_read_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Account service is unavailable.")
    return jsonify({"data": account, "meta": {"requestId": g.request_id}}), 200


@accounts_blueprint.patch("/me")
def patch_my_account():
    caller, service, error = _authorize()
    if error:
        return error
    body, error = json_body()
    if error:
        return error
    try:
        account = service.patch_account(caller.account_id, caller.role, body)
    except ProfileValidationError as exc:
        return error_response(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": exc.field_errors})
    except ProfilePictureUnavailable:
        return error_response(503, "SERVICE_UNAVAILABLE", "Profile picture authorization is unavailable.")
    except ProfilePictureNotUsable:
        return error_response(404, "NOT_FOUND", "The profile picture asset was not found.")
    except AccountNotFound:
        return error_response(404, "NOT_FOUND", "The account was not found.")
    except ProfileNotFound:
        return error_response(404, "NOT_FOUND", "The account profile was not found.")
    except ProfileInvariantViolation:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except AccountNotAuthorized:
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except Exception:
        current_app.logger.warning("account_update_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Account service is unavailable.")
    return jsonify({"data": account, "meta": {"requestId": g.request_id}}), 200


@accounts_blueprint.get("/me/profile")
def get_my_profile():
    caller, service, error = _authorize()
    if error:
        return error
    try:
        profile = service.get_profile(caller.account_id, caller.role)
    except (AccountNotFound, ProfileNotFound):
        return error_response(404, "NOT_FOUND", "The account profile was not found.")
    except (AccountNotAuthorized, ProfileInvariantViolation):
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except Exception:
        current_app.logger.warning("account_profile_read_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    return jsonify({"data": profile, "meta": {"requestId": g.request_id}}), 200


@accounts_blueprint.patch("/me/profile")
def patch_my_profile():
    caller, service, error = _authorize()
    if error:
        return error
    body, error = json_body()
    if error:
        return error
    try:
        profile = service.patch_profile(caller.account_id, caller.role, body)
    except ProfileValidationError as exc:
        return error_response(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": exc.field_errors})
    except (AccountNotFound, ProfileNotFound):
        return error_response(404, "NOT_FOUND", "The account profile was not found.")
    except (AccountNotAuthorized, ProfileInvariantViolation):
        return error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    except Exception:
        current_app.logger.warning("account_profile_update_failed")
        return error_response(503, "SERVICE_UNAVAILABLE", "Account profile service is unavailable.")
    return jsonify({"data": profile, "meta": {"requestId": g.request_id}}), 200
