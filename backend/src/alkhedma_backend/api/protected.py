"""Shared authentication and response helpers for protected API routes."""

from flask import current_app, g, jsonify, request

from alkhedma_backend.modules.identity_access.service import IdentityAccessError


def error_response(status: int, code: str, message: str, details=None):
    error = {"code": code, "message": message}
    if details:
        error["details"] = details
    return jsonify({"error": error, "meta": {"requestId": g.request_id}}), status


def current_caller(required_role: str | None = None):
    scheme, _, token = request.headers.get("Authorization", "").partition(" ")
    if scheme.casefold() != "bearer" or not token.strip():
        return None, error_response(401, "UNAUTHENTICATED", "A valid Firebase ID Token is required.")

    identity_access = current_app.extensions.get("identity_access_service")
    if identity_access is None:
        return None, error_response(503, "SERVICE_UNAVAILABLE", "Identity service is unavailable.")
    try:
        caller = identity_access.resolve(token.strip())
    except IdentityAccessError as exc:
        if exc.status_code == 401:
            return None, error_response(401, "UNAUTHENTICATED", "The Firebase identity could not be verified.")
        if exc.status_code == 403:
            return None, error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
        current_app.logger.warning("identity_access_failed")
        return None, error_response(503, "SERVICE_UNAVAILABLE", "Identity service is unavailable.")
    except Exception:
        current_app.logger.warning("identity_access_failed")
        return None, error_response(503, "SERVICE_UNAVAILABLE", "Identity service is unavailable.")

    if required_role is not None and caller.role != required_role:
        return None, error_response(403, "FORBIDDEN", "The account is not authorized for this operation.")
    return caller, None


def json_body():
    if not request.is_json:
        return None, error_response(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return None, error_response(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    return body, None
