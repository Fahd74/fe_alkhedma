"""Authenticated device-registration endpoints for push notifications."""

from flask import Blueprint, current_app, g, jsonify

from alkhedma_backend.api.protected import current_caller, error_response, json_body
from alkhedma_backend.application.notifications import (
    NotificationDeviceConflict,
    NotificationDeviceNotFound,
)
from alkhedma_backend.modules.notifications.validation import NotificationValidationError


notifications_blueprint = Blueprint("notifications", __name__, url_prefix="/api/v1")


def _service():
    return current_app.extensions.get("notification_service")


def _unavailable():
    return error_response(503, "SERVICE_UNAVAILABLE", "Device registration is unavailable.")


@notifications_blueprint.put("/devices/<device_id>")
def register_device(device_id):
    caller, error = current_caller()
    if error:
        return error
    service = _service()
    if service is None:
        return _unavailable()
    body, error = json_body()
    if error:
        return error
    try:
        data = service.register_device(caller.account_id, device_id, body)
    except NotificationValidationError as exc:
        return error_response(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except NotificationDeviceConflict:
        return error_response(403, "FORBIDDEN", "The device installation is not available to this account.")
    except Exception:
        current_app.logger.warning("device_registration_failed")
        return _unavailable()
    return jsonify({"data": data, "meta": {"requestId": g.request_id}}), 200


@notifications_blueprint.delete("/devices/<device_id>")
def deactivate_device(device_id):
    caller, error = current_caller()
    if error:
        return error
    service = _service()
    if service is None:
        return _unavailable()
    try:
        data = service.deactivate_device(caller.account_id, device_id)
    except NotificationValidationError as exc:
        return error_response(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": exc.field_errors},
        )
    except NotificationDeviceNotFound:
        return error_response(404, "NOT_FOUND", "The device registration was not found.")
    except Exception:
        current_app.logger.warning("device_deactivation_failed")
        return _unavailable()
    return jsonify({"data": data, "meta": {"requestId": g.request_id}}), 200
