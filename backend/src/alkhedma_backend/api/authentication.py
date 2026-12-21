"""Public OTP request endpoints in the approved API contract."""

from __future__ import annotations

import re
import uuid

from flask import Blueprint, current_app, g, jsonify, request

from alkhedma_backend.application.authentication import (
    OtpRateLimitError,
    PasswordResetConflict,
    RegistrationConflict,
)
from alkhedma_backend.infrastructure.firebase import FirebaseTokenError
from alkhedma_backend.modules.authentication.otp import (
    OtpIssueDecision,
    OtpPurpose,
)


auth_blueprint = Blueprint("authentication", __name__, url_prefix="/api/v1/auth")
_EMAIL = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")


def _error(status: int, code: str, message: str, details=None):
    error = {"code": code, "message": message}
    if details:
        error["details"] = details
    return jsonify({"error": error, "meta": {"requestId": g.request_id}}), status


def _request_email():
    if not request.is_json:
        return None, _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return None, _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    if set(body) != {"email"}:
        return None, _error(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": {"email": ["required_or_unexpected_field"]}},
        )
    email = body["email"]
    if not isinstance(email, str) or not 3 <= len(email) <= 254 or not _EMAIL.fullmatch(email):
        return None, _error(
            422,
            "VALIDATION_ERROR",
            "The request fields are invalid.",
            {"fieldErrors": {"email": ["invalid_email"]}},
        )
    return email, None


def _request_code(purpose: OtpPurpose):
    email, error = _request_email()
    if error:
        return error
    service = current_app.extensions.get("authentication_otp_service")
    account_lookup = current_app.extensions.get("authentication_account_lookup")
    if service is None or account_lookup is None:
        return _error(503, "SERVICE_UNAVAILABLE", "Authentication service is unavailable.")

    try:
        exists = account_lookup.email_exists(email)
        eligible = not exists if purpose is OtpPurpose.EMAIL_VERIFICATION else exists
        service.request_code(email, purpose, eligible=eligible)
    except OtpRateLimitError as exc:
        retry_after = exc.retry_after_seconds
        response, status = _error(
            429,
            "RATE_LIMITED",
            "Please wait before requesting another code.",
            {"retryAfterSeconds": retry_after}
            if exc.decision is OtpIssueDecision.RESEND_TOO_SOON
            else {"retryAfterSeconds": retry_after, "reason": exc.decision.value},
        )
        response.headers["Retry-After"] = str(retry_after)
        return response, status
    except Exception:
        current_app.logger.warning(
            "authentication_otp_request_failed", extra={"purpose": purpose.value}
        )
        return _error(503, "SERVICE_UNAVAILABLE", "Authentication service is unavailable.")

    return jsonify({"data": {"accepted": True}, "meta": {"requestId": g.request_id}}), 202


@auth_blueprint.post("/registration-otp")
def request_registration_otp():
    return _request_code(OtpPurpose.EMAIL_VERIFICATION)


@auth_blueprint.post("/password-reset-otp")
def request_password_reset_otp():
    return _request_code(OtpPurpose.PASSWORD_RESET)


def _bearer_token():
    header = request.headers.get("Authorization", "")
    scheme, _, token = header.partition(" ")
    if scheme.casefold() != "bearer" or not token.strip():
        return None
    return token.strip()


def _idempotency_key():
    key = request.headers.get("Idempotency-Key", "")
    try:
        parsed_key = uuid.UUID(key)
        if str(parsed_key) != key.lower():
            raise ValueError
        return str(parsed_key)
    except (ValueError, AttributeError):
        return None


def _validate_registration_body(body):
    expected = {"verificationCode", "fullName", "role", "phoneNumber", "defaultAddress"}
    allowed = expected
    errors = {}
    if not set(body).issubset(allowed):
        errors["body"] = ["unexpected_field"]
    required = {"verificationCode", "fullName", "role"}
    if not required.issubset(body):
        errors["body"] = ["missing_required_field"]
    code = body.get("verificationCode")
    if not isinstance(code, str) or not re.fullmatch(r"[0-9]{6}", code):
        errors["verificationCode"] = ["invalid_code"]
    full_name = body.get("fullName")
    if not isinstance(full_name, str) or not 1 <= len(full_name.strip()) <= 100:
        errors["fullName"] = ["invalid_length"]
    role = body.get("role")
    if not isinstance(role, str) or role not in {"customer", "provider"}:
        errors["role"] = ["invalid_role"]
    phone = body.get("phoneNumber")
    if "phoneNumber" in body and (not isinstance(phone, str) or not 1 <= len(phone.strip()) <= 32):
        errors["phoneNumber"] = ["invalid_length"]

    address = body.get("defaultAddress")
    if role == "customer":
        fields = {"governorateId", "cityArea", "street", "buildingNumber", "floorApartment", "landmark"}
        required_address = {"governorateId", "cityArea", "street", "buildingNumber"}
        if not isinstance(address, dict) or not required_address.issubset(address) or not set(address).issubset(fields):
            errors["defaultAddress"] = ["invalid_address"]
        else:
            limits = {"governorateId": 128, "cityArea": 120, "street": 160,
                      "buildingNumber": 32, "floorApartment": 32, "landmark": 160}
            for name, value in address.items():
                minimum = 1 if name in required_address else 0
                if not isinstance(value, str) or not minimum <= len(value.strip()) <= limits[name]:
                    errors[f"defaultAddress.{name}"] = ["invalid_length"]
    elif role == "provider" and "defaultAddress" in body:
        errors["defaultAddress"] = ["not_allowed_for_provider"]
    return errors


@auth_blueprint.post("/register")
def register_account():
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    field_errors = _validate_registration_body(body)
    if field_errors:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": field_errors})

    token = _bearer_token()
    if token is None:
        return _error(401, "UNAUTHENTICATED", "A valid Firebase ID Token is required.")
    key = _idempotency_key()
    if key is None:
        return _error(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")
    service = current_app.extensions.get("authentication_registration_service")
    if service is None:
        return _error(503, "SERVICE_UNAVAILABLE", "Authentication service is unavailable.")

    try:
        phone_number = body.get("phoneNumber")
        if isinstance(phone_number, str):
            phone_number = phone_number.strip()
        account = service.register(
            token=token,
            code=body["verificationCode"],
            full_name=body["fullName"].strip(),
            role=body["role"],
            phone_number=phone_number,
            default_address=body.get("defaultAddress"),
            key=key,
        )
    except FirebaseTokenError:
        return _error(401, "UNAUTHENTICATED", "The Firebase identity could not be verified.")
    except RegistrationConflict as conflict:
        return _error(409, conflict.code, "The registration request could not be completed.")
    except Exception:
        current_app.logger.warning("authentication_registration_failed")
        return _error(503, "SERVICE_UNAVAILABLE", "Authentication service is unavailable.")
    return jsonify({"data": account, "meta": {"requestId": g.request_id}}), 201


@auth_blueprint.post("/password-reset")
def reset_password():
    if not request.is_json:
        return _error(400, "INVALID_REQUEST", "A JSON request body is required.")
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return _error(400, "INVALID_REQUEST", "The JSON request body is invalid.")
    expected = {"email", "verificationCode", "newPassword"}
    field_errors = {}
    if set(body) != expected:
        field_errors["body"] = ["required_or_unexpected_field"]
    email = body.get("email")
    code = body.get("verificationCode")
    password = body.get("newPassword")
    if not isinstance(email, str) or not 3 <= len(email) <= 254 or not _EMAIL.fullmatch(email):
        field_errors["email"] = ["invalid_email"]
    if not isinstance(code, str) or not re.fullmatch(r"[0-9]{6}", code):
        field_errors["verificationCode"] = ["invalid_code"]
    if not isinstance(password, str) or not 8 <= len(password) <= 256:
        field_errors["newPassword"] = ["invalid_length"]
    if field_errors:
        return _error(422, "VALIDATION_ERROR", "The request fields are invalid.", {"fieldErrors": field_errors})

    key = request.headers.get("Idempotency-Key", "")
    try:
        parsed_key = uuid.UUID(key)
        if str(parsed_key) != key.lower():
            raise ValueError
        key = str(parsed_key)
    except (ValueError, AttributeError):
        return _error(400, "INVALID_REQUEST", "A valid Idempotency-Key UUID is required.")

    service = current_app.extensions.get("authentication_password_reset_service")
    if service is None:
        return _error(503, "SERVICE_UNAVAILABLE", "Authentication service is unavailable.")
    try:
        result = service.reset(email=email, code=code, new_password=password, key=key)
    except PasswordResetConflict as conflict:
        return _error(409, conflict.code, "The password reset request could not be completed.")
    except Exception:
        current_app.logger.warning("authentication_password_reset_failed")
        return _error(503, "SERVICE_UNAVAILABLE", "Authentication service is unavailable.")
    return jsonify({"data": result, "meta": {"requestId": g.request_id}}), 200
