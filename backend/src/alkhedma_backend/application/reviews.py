"""Reviews & Ratings use cases and request validation."""

from __future__ import annotations


class ReviewValidationError(Exception):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        super().__init__("Review request validation failed")
        self.field_errors = field_errors


class ReviewForbidden(Exception):
    """The authenticated account is not eligible for this Review operation."""


class ReviewNotFound(Exception):
    """The requested Booking, Provider, or Review does not exist."""


class ReviewConflict(Exception):
    def __init__(self, code: str) -> None:
        super().__init__(code)
        self.code = code


class ReviewService:
    def __init__(self, repository) -> None:
        self._repository = repository

    def publish_review(self, caller, booking_id: str, key: str, body: dict) -> dict:
        _validate_id("bookingId", booking_id)
        _validate_review(body)
        return self._repository.publish_review(caller, booking_id, key, body)

    def publish_reply(self, caller, review_id: str, key: str, body: dict) -> dict:
        _validate_id("reviewId", review_id)
        _validate_reply(body)
        return self._repository.publish_reply(caller, review_id, key, body)

    def list_provider_reviews(self, provider_id: str, *, limit: int, cursor: str | None) -> tuple[list[dict], dict]:
        if not isinstance(provider_id, str) or not 1 <= len(provider_id) <= 128:
            raise ReviewValidationError({"providerId": ["invalid_length"]})
        return self._repository.list_provider_reviews(provider_id, limit=limit, cursor=cursor)


def _validate_review(body: object) -> None:
    if not isinstance(body, dict):
        raise ReviewValidationError({"body": ["invalid_object"]})
    errors: dict[str, list[str]] = {}
    unknown = set(body) - {"rating", "comment"}
    if unknown:
        errors["body"] = ["additional_properties_not_allowed"]
    if "rating" not in body:
        errors["rating"] = ["required"]
    else:
        value = body["rating"]
        if isinstance(value, bool) or not isinstance(value, int) or not 1 <= value <= 5:
            errors["rating"] = ["out_of_range"]
    if "comment" in body:
        comment = body["comment"]
        if not isinstance(comment, str):
            errors["comment"] = ["invalid_type"]
        elif len(comment) > 1000:
            errors["comment"] = ["max_length_1000"]
    if errors:
        raise ReviewValidationError(errors)


def _validate_id(field: str, value: object) -> None:
    if not isinstance(value, str) or not 1 <= len(value) <= 128:
        raise ReviewValidationError({field: ["invalid_length"]})


def _validate_reply(body: object) -> None:
    if not isinstance(body, dict):
        raise ReviewValidationError({"body": ["invalid_object"]})
    errors: dict[str, list[str]] = {}
    if set(body) - {"text"}:
        errors["body"] = ["additional_properties_not_allowed"]
    text = body.get("text")
    if not isinstance(text, str):
        errors["text"] = ["required"]
    elif not 1 <= len(text) <= 1000:
        errors["text"] = ["invalid_length"]
    if errors:
        raise ReviewValidationError(errors)
