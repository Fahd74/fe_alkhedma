"""Booking command validation and application-level errors."""

from __future__ import annotations

from datetime import datetime, timezone
import logging
import re


_RFC3339 = re.compile(
    r"^[0-9]{4}-[0-9]{2}-[0-9]{2}[Tt][0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?(?:[Zz]|[+-][0-9]{2}:[0-9]{2})$"
)

_REJECTION_REASONS = {
    "serviceUnavailable",
    "outsideCoverage",
    "outsideServiceScope",
    "scheduleUnavailable",
    "other",
}
_CANCELLATION_REASONS = {
    "noLongerNeedService",
    "foundAnotherProvider",
    "priceUnsuitable",
    "appointmentUnsuitable",
    "customerUnableToReceiveProvider",
    "providerUnableToAttendOrSchedulingConflict",
    "serviceOutsideOfferedScope",
    "unableToCompleteService",
    "emergencyOrPersonalCircumstances",
    "other",
}
_EXECUTION_STATUSES = {"onTheWay", "inProgress", "completed"}


class BookingError(Exception):
    """Base class for safe Booking application errors."""


class BookingUnauthenticated(BookingError):
    pass


class BookingForbidden(BookingError):
    pass


class BookingNotFound(BookingError):
    pass


class BookingConflict(BookingError):
    def __init__(self, code: str):
        self.code = code
        super().__init__(code)


class BookingValidationError(BookingError):
    def __init__(self, field_errors: dict[str, list[str]]):
        self.field_errors = field_errors
        super().__init__("Booking request validation failed")


class BookingDependenciesUnavailable(BookingError):
    pass


class BookingMutationResult(dict):
    """API result plus internal, post-commit notification hints."""

    def __init__(
        self,
        response: dict,
        notification_context: dict | None = None,
        notification_contexts: list[dict] | None = None,
    ) -> None:
        super().__init__(response)
        self.notification_context = notification_context
        if notification_contexts is not None:
            self.notification_contexts = list(notification_contexts)
        else:
            self.notification_contexts = [notification_context] if notification_context else []


class BookingService:
    """Authenticate protected Booking requests and delegate to the module port."""

    def __init__(self, identity_provider, repository, notification_service=None, logger=None) -> None:
        self._identity = identity_provider
        self._repository = repository
        self._notification_service = notification_service
        self._logger = logger or logging.getLogger(__name__)

    def _principal(self, token: str) -> tuple[str, dict]:
        claims = self._identity.verify_id_token(token)
        firebase_uid = claims.get("uid")
        if not isinstance(firebase_uid, str) or not firebase_uid:
            raise BookingUnauthenticated()
        return firebase_uid, self._repository.resolve_identity(firebase_uid)

    def create(self, *, token: str, key: str, payload: dict) -> dict:
        uid, principal = self._principal(token)
        if principal["role"] != "customer":
            raise BookingForbidden()
        result = self._repository.create_booking(
            firebase_uid=uid, principal=principal, key=key, payload=payload
        )
        return self._dispatch_notifications(result, result["bookingId"])

    def get(self, *, token: str, booking_id: str) -> dict:
        _, principal = self._principal(token)
        return self._repository.get_booking(account_id=principal["accountId"], booking_id=booking_id)

    def get_party_display_batch(self, *, token: str, booking_ids: list[str]) -> list[dict]:
        _, principal = self._principal(token)
        return self._repository.get_party_display_batch(
            account_id=principal["accountId"], booking_ids=booking_ids
        )

    def edit_request(self, *, token: str, booking_id: str, key: str, payload: dict) -> dict:
        uid, principal = self._principal(token)
        if principal["role"] != "customer":
            raise BookingForbidden()
        return self._repository.edit_booking_request(
            firebase_uid=uid,
            principal=principal,
            booking_id=booking_id,
            key=key,
            payload=payload,
        )

    def list_active(self, *, token: str, limit: int, cursor: str | None) -> tuple[list[dict], dict]:
        _, principal = self._principal(token)
        return self._repository.list_active(principal=principal, limit=limit, cursor=cursor)

    def list_history(
        self, *, token: str, limit: int, cursor: str | None, status: str | None
    ) -> tuple[list[dict], dict]:
        _, principal = self._principal(token)
        return self._repository.list_history(
            principal=principal, limit=limit, cursor=cursor, status=status
        )

    def list_schedule(
        self, *, token: str, month: str, limit: int, cursor: str | None
    ) -> tuple[list[dict], dict]:
        _, principal = self._principal(token)
        if principal["role"] != "provider":
            raise BookingForbidden()
        return self._repository.list_schedule(
            principal=principal, month=month, limit=limit, cursor=cursor
        )

    def list_offers(self, *, token: str, booking_id: str, limit: int, cursor: str | None):
        _, principal = self._principal(token)
        return self._repository.list_offers(
            account_id=principal["accountId"], booking_id=booking_id, limit=limit, cursor=cursor
        )

    def list_appointment_proposals(self, *, token: str, booking_id: str, limit: int, cursor: str | None):
        _, principal = self._principal(token)
        return self._repository.list_appointment_proposals(
            account_id=principal["accountId"], booking_id=booking_id, limit=limit, cursor=cursor
        )

    def negotiate(self, *, token: str, operation: str, booking_id: str,
                  record_id: str | None, key: str, payload: dict) -> dict:
        uid, principal = self._principal(token)
        result = self._repository.negotiate(
            firebase_uid=uid, principal=principal, operation=operation, booking_id=booking_id,
            record_id=record_id, key=key, payload=payload,
        )
        return self._dispatch_notifications(result, booking_id)

    def list_clarifications(self, *, token: str, booking_id: str, limit: int, cursor: str | None):
        _, principal = self._principal(token)
        return self._repository.list_clarifications(
            account_id=principal["accountId"], booking_id=booking_id, limit=limit, cursor=cursor
        )

    def mutate(self, *, token: str, operation: str, booking_id: str,
               clarification_id: str | None, key: str, payload: dict) -> dict:
        uid, principal = self._principal(token)
        result = self._repository.mutate_booking(
            firebase_uid=uid,
            principal=principal,
            operation=operation,
            booking_id=booking_id,
            clarification_id=clarification_id,
            key=key,
            payload=payload,
        )
        return self._dispatch_notifications(result, booking_id)

    def _dispatch_notifications(self, result: dict, booking_id: str) -> dict:
        contexts = getattr(result, "notification_contexts", None)
        if not contexts:
            single = getattr(result, "notification_context", None)
            contexts = [single] if single else []
        if contexts:
            notification_service = self._notification_service
            if callable(notification_service):
                try:
                    notification_service = notification_service()
                except Exception:
                    self._logger.warning("booking_notification_dispatch_failed")
                    notification_service = None
            if notification_service is not None:
                for ctx in contexts:
                    try:
                        notification_service.notify_business_event(
                            ctx["eventType"],
                            booking_id,
                            ctx["recipientAccountId"],
                        )
                    except Exception:
                        # The Booking transaction has already committed. Push delivery
                        # is best effort and must not turn that success into an API error.
                        self._logger.warning("booking_notification_dispatch_failed")
        return dict(result)


def validate_party_display_batch(body: object) -> list[str]:
    """Validate Booking party-display batch request DTO."""
    if not isinstance(body, dict):
        raise BookingValidationError({"body": ["invalid_object"]})
    errors: dict[str, list[str]] = {}
    if set(body) - {"bookingIds"}:
        errors["body"] = ["unexpected_field"]
    booking_ids = body.get("bookingIds")
    if "bookingIds" not in body:
        errors["bookingIds"] = ["required"]
    elif not isinstance(booking_ids, list):
        errors["bookingIds"] = ["invalid_array"]
    elif not 1 <= len(booking_ids) <= 50:
        errors["bookingIds"] = ["invalid_length"]
    elif any(
        not isinstance(value, str)
        or not 1 <= len(value) <= 128
        # Never a Firestore document ID: path separator, "." / "..", the
        # reserved __.*__ form, or surrounding whitespace. Rejecting here is
        # a 422; letting it reach document() raised and surfaced as 503.
        or "/" in value
        or value in {".", ".."}
        or (value.startswith("__") and value.endswith("__") and len(value) > 4)
        or value != value.strip()
        for value in booking_ids
    ):
        errors["bookingIds"] = ["invalid_item"]
    elif len(set(booking_ids)) != len(booking_ids):
        errors["bookingIds"] = ["duplicate_item"]
    if errors:
        raise BookingValidationError(errors)
    return list(booking_ids)


def validate_booking_lifecycle_command(kind: str, body: object) -> dict:
    """Validate the frozen lifecycle command DTOs without trusting client identity."""
    if not isinstance(body, dict):
        raise BookingValidationError({"body": ["invalid_object"]})

    allowed_by_kind = {
        "clarification_create": {"expectedVersion", "text", "mediaAssetIds"},
        "clarification_response": {"expectedVersion", "text", "mediaAssetIds"},
        "reject": {"expectedVersion", "reasonCode", "details"},
        "cancel": {"expectedVersion", "reasonCode", "details"},
        "status": {"expectedVersion", "status"},
    }
    if kind not in allowed_by_kind:
        raise ValueError(f"Unknown Booking lifecycle command: {kind}")

    errors: dict[str, list[str]] = {}
    if set(body) - allowed_by_kind[kind]:
        errors["body"] = ["unexpected_field"]
    if "expectedVersion" not in body:
        errors["expectedVersion"] = ["required"]
    version = body.get("expectedVersion")
    if isinstance(version, bool) or not isinstance(version, int) or version < 1:
        errors["expectedVersion"] = ["minimum_1"]

    if kind in {"clarification_create", "clarification_response"}:
        max_assets = 3 if kind == "clarification_create" else 1
        text = body.get("text")
        asset_ids = body.get("mediaAssetIds", [])
        if not isinstance(asset_ids, list):
            errors["mediaAssetIds"] = ["invalid_array"]
        elif len(asset_ids) > max_assets:
            errors["mediaAssetIds"] = ["too_many_items"]
        elif any(not isinstance(value, str) or not 1 <= len(value) <= 128 for value in asset_ids):
            errors["mediaAssetIds"] = ["invalid_item"]
        elif len(set(asset_ids)) != len(asset_ids):
            errors["mediaAssetIds"] = ["duplicate_item"]

        if "text" in body and (
            not isinstance(text, str)
            or len(text) > 1000
        ):
            errors["text"] = ["invalid_length"]
        valid_text = isinstance(text, str) and bool(text.strip())
        valid_media = isinstance(asset_ids, list) and bool(asset_ids)
        if not valid_text and not valid_media:
            errors["body"] = ["text_or_media_required"]

        command = {"expectedVersion": version}
        if valid_text:
            command["text"] = text
        if isinstance(asset_ids, list):
            command["mediaAssetIds"] = asset_ids

    elif kind in {"reject", "cancel"}:
        reasons = _REJECTION_REASONS if kind == "reject" else _CANCELLATION_REASONS
        reason = body.get("reasonCode")
        if "reasonCode" not in body:
            errors["reasonCode"] = ["required"]
        elif not isinstance(reason, str) or reason not in reasons:
            errors["reasonCode"] = ["invalid_choice"]
        details = body.get("details")
        if "details" in body and (not isinstance(details, str) or len(details) > 500):
            errors["details"] = ["invalid_length"]
        if kind == "reject" and reason != "other" and "details" in body:
            errors["details"] = ["only_allowed_for_other"]
        command = {"expectedVersion": version, "reasonCode": reason}
        if "details" in body:
            command["details"] = details

    else:
        status = body.get("status")
        if "status" not in body:
            errors["status"] = ["required"]
        elif not isinstance(status, str) or status not in _EXECUTION_STATUSES:
            errors["status"] = ["invalid_choice"]
        command = {"expectedVersion": version, "status": status}

    if errors:
        raise BookingValidationError(errors)
    return command


def validate_negotiation_command(kind: str, body: object, *, now: datetime | None = None) -> dict:
    if not isinstance(body, dict):
        raise BookingValidationError({"body": ["invalid_object"]})
    errors: dict[str, list[str]] = {}
    if kind == "offer_create":
        allowed = {"expectedVersion", "amountPiastres", "note"}
        required = {"expectedVersion", "amountPiastres"}
    elif kind == "appointment_create":
        allowed = {"expectedVersion", "appointmentAt"}
        required = allowed
    else:
        allowed = required = {"expectedVersion"}
    if set(body) - allowed:
        errors["body"] = ["unexpected_field"]
    if required - set(body):
        errors["body"] = ["missing_required_field"]
    version = body.get("expectedVersion")
    if isinstance(version, bool) or not isinstance(version, int) or version < 1:
        errors["expectedVersion"] = ["minimum_1"]
    if kind == "offer_create":
        amount = body.get("amountPiastres")
        if isinstance(amount, bool) or not isinstance(amount, int) or amount < 30000:
            errors["amountPiastres"] = ["minimum_30000"]
        if "note" in body and (not isinstance(body["note"], str) or len(body["note"]) > 500):
            errors["note"] = ["invalid_length"]
    if kind == "appointment_create":
        appointment = _parse_rfc3339(body.get("appointmentAt"))
        if appointment is None:
            errors["appointmentAt"] = ["invalid_date_time"]
        elif appointment <= _utc(now):
            errors["appointmentAt"] = ["must_be_future"]
    if errors:
        raise BookingValidationError(errors)
    command = {"expectedVersion": version}
    if kind == "offer_create":
        command["amountPiastres"] = body["amountPiastres"]
        if "note" in body:
            command["note"] = body["note"]
    if kind == "appointment_create":
        command["appointmentAt"] = appointment.astimezone(timezone.utc)
    return command


def validate_booking_request_patch(body: object, *, now: datetime | None = None) -> dict:
    """Validate PATCH /bookings/{bookingId}/request DTO (FR-BOOK-008 / BR-06)."""
    if not isinstance(body, dict):
        raise BookingValidationError({"body": ["invalid_object"]})

    editable = {
        "problemDescription",
        "mediaAssetIds",
        "serviceAddress",
        "initialOffer",
        "requestedAppointmentAt",
    }
    allowed = {"expectedVersion", *editable}
    errors: dict[str, list[str]] = {}
    if set(body) - allowed:
        errors["body"] = ["unexpected_field"]
    version = body.get("expectedVersion")
    if "expectedVersion" not in body:
        errors["expectedVersion"] = ["required"]
    elif isinstance(version, bool) or not isinstance(version, int) or version < 1:
        errors["expectedVersion"] = ["minimum_1"]

    provided_editable = set(body) & editable
    if not provided_editable:
        errors["body"] = ["at_least_one_editable_field_required"]

    normalized: dict = {"expectedVersion": version}

    if "problemDescription" in body:
        description = body.get("problemDescription")
        if not isinstance(description, str) or not 1 <= len(description.strip()) <= 1000:
            errors["problemDescription"] = ["invalid_length"]
        else:
            normalized["problemDescription"] = description.strip()

    if "mediaAssetIds" in body:
        media_ids = body.get("mediaAssetIds")
        if not isinstance(media_ids, list):
            errors["mediaAssetIds"] = ["invalid_array"]
        elif len(media_ids) > 1:
            errors["mediaAssetIds"] = ["too_many_items"]
        elif any(not isinstance(value, str) or not 1 <= len(value) <= 128 for value in media_ids):
            errors["mediaAssetIds"] = ["invalid_item"]
        elif len(set(media_ids)) != len(media_ids):
            errors["mediaAssetIds"] = ["duplicate_item"]
        else:
            normalized["mediaAssetIds"] = list(media_ids)

    if "serviceAddress" in body:
        address = body.get("serviceAddress")
        address_errors = _validate_address(address)
        errors.update(address_errors)
        if not address_errors:
            normalized["serviceAddress"] = dict(address)

    if "initialOffer" in body:
        offer = body.get("initialOffer")
        if not isinstance(offer, dict):
            errors["initialOffer"] = ["invalid_object"]
        else:
            if set(offer) - {"amountPiastres", "note"}:
                errors["initialOffer"] = ["unexpected_field"]
            amount = offer.get("amountPiastres")
            if isinstance(amount, bool) or not isinstance(amount, int) or amount < 30000:
                errors["initialOffer.amountPiastres"] = ["minimum_30000"]
            if "note" in offer and (
                not isinstance(offer["note"], str) or len(offer["note"]) > 500
            ):
                errors["initialOffer.note"] = ["invalid_length"]
            if not any(k.startswith("initialOffer") for k in errors):
                normalized["initialOffer"] = dict(offer)

    if "requestedAppointmentAt" in body:
        parsed = _parse_rfc3339(body.get("requestedAppointmentAt"))
        if parsed is None:
            errors["requestedAppointmentAt"] = ["invalid_date_time"]
        else:
            current = _utc(now)
            if parsed <= current:
                errors["requestedAppointmentAt"] = ["must_be_future"]
            elif parsed.second or parsed.microsecond:
                errors["requestedAppointmentAt"] = ["minute_precision_required"]
            else:
                normalized["requestedAppointmentAt"] = parsed.astimezone(timezone.utc)

    if errors:
        raise BookingValidationError(errors)
    return normalized


def validate_booking_create(body: object, *, now: datetime | None = None) -> dict:
    """Validate the frozen transport shape without trusting client identities."""
    if not isinstance(body, dict):
        raise BookingValidationError({"body": ["invalid_object"]})

    allowed = {
        "providerId", "providerServiceId", "problemDescription", "mediaAssetIds",
        "serviceAddress", "initialOffer", "requestedAppointmentAt",
    }
    required = {
        "providerId", "providerServiceId", "problemDescription", "initialOffer",
        "requestedAppointmentAt",
    }
    errors: dict[str, list[str]] = {}
    if set(body) - allowed:
        errors["body"] = ["unexpected_field"]
    if required - set(body):
        errors["body"] = ["missing_required_field"]

    for name in ("providerId", "providerServiceId"):
        value = body.get(name)
        if not isinstance(value, str) or not 1 <= len(value) <= 128:
            errors[name] = ["invalid_length"]

    provider_id = body.get("providerId")
    provider_service_id = body.get("providerServiceId")
    if (
        isinstance(provider_id, str)
        and isinstance(provider_service_id, str)
        and provider_service_id != provider_id
    ):
        errors["providerServiceId"] = ["must_match_provider_id"]

    description = body.get("problemDescription")
    if not isinstance(description, str) or not 1 <= len(description.strip()) <= 1000:
        errors["problemDescription"] = ["invalid_length"]

    media_ids = body.get("mediaAssetIds", [])
    if not isinstance(media_ids, list):
        errors["mediaAssetIds"] = ["invalid_array"]
    else:
        if len(media_ids) > 1:
            errors["mediaAssetIds"] = ["too_many_items"]
        elif any(not isinstance(value, str) or not 1 <= len(value) <= 128 for value in media_ids):
            errors["mediaAssetIds"] = ["invalid_item"]
        elif len(set(media_ids)) != len(media_ids):
            errors["mediaAssetIds"] = ["duplicate_item"]

    offer = body.get("initialOffer")
    if not isinstance(offer, dict):
        errors["initialOffer"] = ["invalid_object"]
    else:
        if set(offer) - {"amountPiastres", "note"}:
            errors["initialOffer"] = ["unexpected_field"]
        amount = offer.get("amountPiastres")
        if isinstance(amount, bool) or not isinstance(amount, int) or amount < 30000:
            errors["initialOffer.amountPiastres"] = ["minimum_30000"]
        if "note" in offer and (
            not isinstance(offer["note"], str) or len(offer["note"]) > 500
        ):
            errors["initialOffer.note"] = ["invalid_length"]

    address = body.get("serviceAddress")
    if "serviceAddress" in body:
        address_errors = _validate_address(address)
        errors.update(address_errors)

    requested_at = body.get("requestedAppointmentAt")
    parsed = _parse_rfc3339(requested_at)
    if parsed is None:
        errors["requestedAppointmentAt"] = ["invalid_date_time"]
    else:
        current = _utc(now)
        if parsed <= current:
            errors["requestedAppointmentAt"] = ["must_be_future"]
        if parsed.second or parsed.microsecond:
            errors["requestedAppointmentAt"] = ["minute_precision_required"]

    if errors:
        raise BookingValidationError(errors)

    normalized = {
        "providerId": body["providerId"],
        "providerServiceId": body["providerServiceId"],
        "problemDescription": description.strip(),
        "mediaAssetIds": list(media_ids),
        "initialOffer": dict(offer),
        "requestedAppointmentAt": parsed.astimezone(timezone.utc),
    }
    if "serviceAddress" in body:
        normalized["serviceAddress"] = address
    return normalized


def _validate_address(value: object) -> dict[str, list[str]]:
    if not isinstance(value, dict):
        return {"serviceAddress": ["invalid_object"]}
    allowed = {
        "governorateId", "cityArea", "street", "buildingNumber", "floorApartment", "landmark"
    }
    required = {"governorateId", "cityArea", "street", "buildingNumber"}
    errors = {}
    if set(value) - allowed:
        errors["serviceAddress"] = ["unexpected_field"]
    if required - set(value):
        errors["serviceAddress"] = ["missing_required_field"]
    limits = {
        "governorateId": 128, "cityArea": 120, "street": 160,
        "buildingNumber": 32, "floorApartment": 32, "landmark": 160,
    }
    for name, text in value.items():
        if name not in limits:
            continue
        minimum = 1 if name in required else 0
        if not isinstance(text, str) or not minimum <= len(text.strip()) <= limits[name]:
            errors[f"serviceAddress.{name}"] = ["invalid_length"]
    return errors


def _parse_rfc3339(value: object) -> datetime | None:
    if not isinstance(value, str) or not _RFC3339.fullmatch(value):
        return None
    try:
        normalized = value[:-1] + "+00:00" if value[-1:].casefold() == "z" else value
        result = datetime.fromisoformat(normalized)
    except ValueError:
        return None
    if result.tzinfo is None or result.utcoffset() is None:
        return None
    return result


def _utc(value: datetime | None) -> datetime:
    result = value or datetime.now(timezone.utc)
    if result.tzinfo is None:
        raise ValueError("Booking timestamps must include a timezone")
    return result.astimezone(timezone.utc)
