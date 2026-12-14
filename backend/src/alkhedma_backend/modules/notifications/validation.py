"""Device-registration request validation against the frozen API contract."""

from __future__ import annotations

DEVICE_ID_MAX_LENGTH = 128
FCM_TOKEN_MAX_LENGTH = 4096


class NotificationValidationError(Exception):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        super().__init__("Notification request validation failed")
        self.field_errors = field_errors


def validate_device_id(device_id: object) -> str:
    if not isinstance(device_id, str) or not 1 <= len(device_id) <= DEVICE_ID_MAX_LENGTH or not device_id.strip():
        raise NotificationValidationError({"deviceId": ["one_to_128_characters"]})
    return device_id


def validate_device_registration(body: object) -> dict:
    errors: dict[str, list[str]] = {}
    if not isinstance(body, dict):
        raise NotificationValidationError({"body": ["invalid_object"]})
    if set(body) != {"fcmToken"}:
        errors["body"] = ["required_or_unexpected_field"]
    token = body.get("fcmToken")
    if not isinstance(token, str) or not 1 <= len(token) <= FCM_TOKEN_MAX_LENGTH or not token.strip():
        errors["fcmToken"] = ["one_to_4096_characters"]
    if errors:
        raise NotificationValidationError(errors)
    return {"fcmToken": token}
