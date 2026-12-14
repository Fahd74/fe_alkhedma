"""Firestore persistence for Booking creation and participant reads."""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import re
import uuid
from datetime import datetime, time, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from firebase_admin import firestore
from google.cloud.firestore_v1.base_query import FieldFilter

from alkhedma_backend.application.booking import (
    BookingConflict,
    BookingDependenciesUnavailable,
    BookingForbidden,
    BookingNotFound,
    BookingValidationError,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
    IdempotencyState,
)


USER_ACCOUNTS = "userAccounts"
FIREBASE_UID_MAPPINGS = "firebaseUidMappings"
CUSTOMER_PROFILES = "customerProfiles"
PROVIDER_SERVICES = "providerServices"
PROVIDER_COVERAGES = "providerCoverages"
PROVIDER_SCHEDULES = "providerWorkingSchedules"
BOOKINGS = "bookings"

STORAGE_TO_API_STATUS = {
    "Pending": "pending",
    "Clarification": "clarification",
    "Accepted": "accepted",
    "On The Way": "onTheWay",
    "In Progress": "inProgress",
    "Completed": "completed",
    "Rejected": "rejected",
    "Cancelled": "cancelled",
}
API_TO_STORAGE_STATUS = {value: key for key, value in STORAGE_TO_API_STATUS.items()}
ACTIVE_CUSTOMER_STATUSES = ("Pending", "Clarification", "Accepted", "On The Way", "In Progress")
ACTIVE_PROVIDER_STATUSES = ("Pending", "Clarification")
SCHEDULE_STATUSES = ("Accepted", "On The Way", "In Progress")
HISTORY_STATUSES = ("Completed", "Cancelled", "Rejected")
_MONTH = re.compile(r"^[0-9]{4}-(0[1-9]|1[0-2])$")


class FirestoreBookingRepository:
    """Implements Booking's atomic write and participant-scoped read model."""

    def __init__(self, db, idempotency: FirestoreIdempotencyStore, *, media_validator=None) -> None:
        self._db = db
        self._idempotency = idempotency
        self._media_validator = media_validator
        self._cursor_key = idempotency.derive_key("alkhedma.booking.cursor.v1")
        catalogue_path = Path(__file__).resolve().parents[5] / "shared" / "reference_data" / "catalogue.v1.json"
        with catalogue_path.open("r", encoding="utf-8") as handle:
            catalogue = json.load(handle)
        self._service_categories = {
            item["id"]: item["name"] for item in catalogue["serviceCategories"]
        }
        self._governorate_ids = {item["id"] for item in catalogue["governorates"]}

    def resolve_identity(self, firebase_uid: str) -> dict:
        mapping = self._db.collection(FIREBASE_UID_MAPPINGS).document(firebase_uid).get()
        account_id = (mapping.to_dict() or {}).get("accountId") if mapping.exists else None
        if not isinstance(account_id, str) or not account_id:
            raise BookingForbidden()
        snapshot = self._db.collection(USER_ACCOUNTS).document(account_id).get()
        account = snapshot.to_dict() or {}
        if (
            not snapshot.exists
            or account.get("firebaseUid") != firebase_uid
            or account.get("accountId") != account_id
            or account.get("status") != "active"
            or account.get("role") not in {"customer", "provider"}
        ):
            raise BookingForbidden()
        return {"accountId": account_id, "role": account["role"]}

    def create_booking(self, *, firebase_uid: str, principal: dict, key: str, payload: dict) -> dict:
        canonical_payload = dict(payload)
        canonical_payload["requestedAppointmentAt"] = _iso(payload["requestedAppointmentAt"])
        args = {
            "scope": "booking.create",
            "principal": firebase_uid,
            "key": key,
            "payload": canonical_payload,
        }
        now = datetime.now(timezone.utc)

        def operation(tx):
            return self._create_in_transaction(tx, firebase_uid, principal, payload, now)

        state, result = self._idempotency.run_atomically(**args, operation=operation, now=now)
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise BookingConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.IN_PROGRESS:
            raise BookingConflict("IDEMPOTENCY_IN_PROGRESS")
        if not isinstance(result, dict):
            raise RuntimeError("Booking idempotency record has no response")
        return result

    def _create_in_transaction(self, tx, firebase_uid: str, principal: dict, payload: dict, now: datetime) -> dict:
        account_id = principal["accountId"]
        mapping_ref = self._db.collection(FIREBASE_UID_MAPPINGS).document(firebase_uid)
        account_ref = self._db.collection(USER_ACCOUNTS).document(account_id)
        profile_ref = self._db.collection(CUSTOMER_PROFILES).document(account_id)
        provider_id = payload["providerId"]
        provider_ref = self._db.collection(USER_ACCOUNTS).document(provider_id)
        service_ref = self._db.collection(PROVIDER_SERVICES).document(payload["providerServiceId"])
        schedule_ref = self._db.collection(PROVIDER_SCHEDULES).document(provider_id)

        # Read all source-of-truth records before the first write so Firestore
        # can retry this callback without partial Booking visibility.
        mapping_snapshot = mapping_ref.get(transaction=tx)
        account_snapshot = account_ref.get(transaction=tx)
        profile_snapshot = profile_ref.get(transaction=tx)
        provider_snapshot = provider_ref.get(transaction=tx)
        service_snapshot = service_ref.get(transaction=tx)
        schedule_snapshot = schedule_ref.get(transaction=tx)

        mapping = mapping_snapshot.to_dict() or {}
        customer = account_snapshot.to_dict() or {}
        provider = provider_snapshot.to_dict() or {}
        service = service_snapshot.to_dict() or {}
        schedule = schedule_snapshot.to_dict() or {}
        if (
            not mapping_snapshot.exists or mapping.get("accountId") != account_id
            or not account_snapshot.exists or customer.get("firebaseUid") != firebase_uid
            or customer.get("accountId") != account_id or customer.get("role") != "customer"
            or customer.get("status") != "active"
        ):
            raise BookingForbidden()
        if (
            not provider_snapshot.exists or provider.get("accountId") != provider_id
            or provider.get("role") != "provider" or provider.get("status") != "active"
            or not service_snapshot.exists or service.get("providerAccountId") != provider_id
            or service.get("providerServiceId") != provider_id
        ):
            raise BookingConflict("PROVIDER_OR_SERVICE_UNAVAILABLE")

        category_id = service.get("serviceCategoryId")
        starting_price = service.get("startingPricePiastres")
        if category_id not in self._service_categories or isinstance(starting_price, bool) or not isinstance(starting_price, int) or starting_price < 30000:
            raise BookingConflict("PROVIDER_OR_SERVICE_UNAVAILABLE")

        address = payload.get("serviceAddress")
        if address is None:
            profile = profile_snapshot.to_dict() or {}
            address = profile.get("defaultAddress")
        if not isinstance(address, dict) or not self._valid_address(address):
            raise BookingValidationError({"serviceAddress": ["usable_address_required"]})
        governorate_id = address.get("governorateId")
        if governorate_id not in self._governorate_ids:
            raise BookingValidationError({"serviceAddress.governorateId": ["unknown_governorate"]})

        coverage_query = (
            self._db.collection(PROVIDER_COVERAGES)
            .where(filter=FieldFilter("providerAccountId", "==", provider_id))
            .where(filter=FieldFilter("governorateId", "==", governorate_id))
            .limit(1)
        )
        coverage = list(tx.get(coverage_query))
        if not coverage:
            raise BookingConflict("PROVIDER_DOES_NOT_COVER_GOVERNORATE")

        if payload["initialOffer"]["amountPiastres"] < starting_price:
            raise BookingValidationError({"initialOffer.amountPiastres": ["below_starting_price"]})
        self._validate_schedule(schedule, payload["requestedAppointmentAt"], now)
        media_ids = payload.get("mediaAssetIds", [])
        if media_ids:
            if self._media_validator is None:
                raise BookingDependenciesUnavailable("Booking media validation is unavailable")
            for media_id in media_ids:
                if not self._media_validator(tx, media_id, account_id):
                    raise BookingValidationError({"mediaAssetIds": ["ineligible_asset"]})

        booking_ref = self._db.collection(BOOKINGS).document()
        booking_id = booking_ref.id
        offer_ref = booking_ref.collection("priceOffers").document()
        proposal_ref = booking_ref.collection("appointmentProposals").document()
        appointment = payload["requestedAppointmentAt"]
        booking = {
            "bookingId": booking_id,
            "customerAccountId": account_id,
            "providerAccountId": provider_id,
            "participantAccountIds": [account_id, provider_id],
            "providerServiceId": payload["providerServiceId"],
            "problemDescription": payload["problemDescription"],
            "mediaAssetIds": media_ids,
            "serviceAddress": dict(address),
            "providerServiceSnapshot": {
                "providerServiceId": payload["providerServiceId"],
                "providerAccountId": provider_id,
                "serviceCategoryId": category_id,
                "startingPriceSnapshot": starting_price,
                "serviceCategoryDisplayName": self._service_categories[category_id],
            },
            "status": "Pending",
            "version": 1,
            "startingPricePiastres": starting_price,
            "requestedAppointmentAt": appointment,
            "serviceAppointmentAt": appointment,
            "createdAt": now,
            "updatedAt": now,
            "latestActivityAt": now,
        }
        offer = {
            "senderAccountId": account_id,
            "amountPiastres": payload["initialOffer"]["amountPiastres"],
            "status": "Pending",
            "createdAt": now,
        }
        if "note" in payload["initialOffer"]:
            offer["note"] = payload["initialOffer"]["note"]
        proposal = {
            "proposedByAccountId": account_id,
            "requestedAppointmentAt": appointment,
            "status": "Pending",
            "createdAt": now,
        }
        tx.create(booking_ref, booking)
        tx.create(offer_ref, offer)
        tx.create(proposal_ref, proposal)
        return _booking_to_api(booking)

    @staticmethod
    def _valid_address(value: dict) -> bool:
        required = {"governorateId", "cityArea", "street", "buildingNumber"}
        allowed = required | {"floorApartment", "landmark"}
        limits = {
            "governorateId": 128, "cityArea": 120, "street": 160,
            "buildingNumber": 32, "floorApartment": 32, "landmark": 160,
        }
        if set(value) - allowed or not required.issubset(value):
            return False
        for name, text in value.items():
            minimum = 1 if name in required else 0
            if not isinstance(text, str) or not minimum <= len(text.strip()) <= limits[name]:
                return False
        return True

    @staticmethod
    def _validate_schedule(schedule: dict, appointment: datetime, now: datetime) -> None:
        if not isinstance(schedule, dict):
            raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")
        day_values = schedule.get("workingDays")
        periods = schedule.get("workingPeriods")
        if not isinstance(day_values, list) or not isinstance(periods, list) or not day_values or not periods:
            raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")
        days = set()
        for value in day_values:
            if isinstance(value, bool) or not isinstance(value, int) or not 1 <= value <= 7:
                raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")
            days.add(value)
        if len(days) != len(day_values):
            raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")
        parsed_periods = []
        for period in periods:
            if (
                not isinstance(period, dict)
                or not isinstance(period.get("startTime"), str)
                or not re.fullmatch(r"([01][0-9]|2[0-3]):[0-5][0-9]", period["startTime"])
                or not isinstance(period.get("endTime"), str)
                or not re.fullmatch(r"([01][0-9]|2[0-3]):[0-5][0-9]", period["endTime"])
            ):
                raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")
            try:
                start = time.fromisoformat(period["startTime"])
                end = time.fromisoformat(period["endTime"])
            except (KeyError, TypeError, ValueError):
                raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE") from None
            if start.second or start.microsecond or end.second or end.microsecond or start >= end:
                raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")
            parsed_periods.append((start, end))
        parsed_periods.sort()
        if any(parsed_periods[index][1] > parsed_periods[index + 1][0] for index in range(len(parsed_periods) - 1)):
            raise BookingConflict("PROVIDER_SCHEDULE_UNAVAILABLE")

        local_appointment = appointment.astimezone(_provider_timezone())
        if local_appointment.isoweekday() not in days:
            raise BookingConflict("PROVIDER_OUTSIDE_WORKING_SCHEDULE")
        appointment_time = local_appointment.timetz().replace(tzinfo=None)
        if not any(start <= appointment_time < end for start, end in parsed_periods):
            raise BookingConflict("PROVIDER_OUTSIDE_WORKING_SCHEDULE")
        if appointment <= now:
            raise BookingValidationError({"requestedAppointmentAt": ["must_be_future"]})

    def get_booking(self, *, account_id: str, booking_id: str) -> dict:
        snapshot = self._db.collection(BOOKINGS).document(booking_id).get()
        if not snapshot.exists:
            raise BookingNotFound()
        booking = snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise BookingNotFound()
        return _booking_to_api(booking)

    def list_active(self, *, principal: dict, limit: int, cursor: str | None) -> tuple[list[dict], dict]:
        account_id = principal["accountId"]
        if principal["role"] == "customer":
            field, statuses = "customerAccountId", ACTIVE_CUSTOMER_STATUSES
        else:
            field, statuses = "providerAccountId", ACTIVE_PROVIDER_STATUSES
        context = {"kind": "active", "accountId": account_id, "role": principal["role"]}
        query = (
            self._db.collection(BOOKINGS)
            .where(filter=FieldFilter(field, "==", account_id))
            .where(filter=FieldFilter("status", "in", statuses))
            .order_by("latestActivityAt", direction=firestore.Query.DESCENDING)
        )
        return self._page(query, limit=limit, cursor=cursor, context=context)

    def list_history(self, *, principal: dict, limit: int, cursor: str | None, status: str | None) -> tuple[list[dict], dict]:
        account_id = principal["accountId"]
        statuses = (API_TO_STORAGE_STATUS[status],) if status else HISTORY_STATUSES
        context = {"kind": "history", "accountId": account_id, "statuses": statuses}
        query = (
            self._db.collection(BOOKINGS)
            .where(filter=FieldFilter("participantAccountIds", "array_contains", account_id))
            .where(filter=FieldFilter("status", "in", statuses))
            .order_by("serviceAppointmentAt", direction=firestore.Query.DESCENDING)
        )
        return self._page(query, limit=limit, cursor=cursor, context=context)

    def list_schedule(self, *, principal: dict, month: str, limit: int, cursor: str | None) -> tuple[list[dict], dict]:
        if principal["role"] != "provider":
            raise BookingForbidden()
        if not _MONTH.fullmatch(month):
            raise BookingValidationError({"month": ["invalid_month"]})
        year, month_number = (int(item) for item in month.split("-"))
        try:
            start = datetime(year, month_number, 1, tzinfo=timezone.utc)
            next_start = datetime(year + (month_number == 12), 1 if month_number == 12 else month_number + 1, 1, tzinfo=timezone.utc)
        except ValueError:
            raise BookingValidationError({"month": ["invalid_month"]}) from None
        account_id = principal["accountId"]
        context = {"kind": "schedule", "accountId": account_id, "month": month}
        query = (
            self._db.collection(BOOKINGS)
            .where(filter=FieldFilter("providerAccountId", "==", account_id))
            .where(filter=FieldFilter("status", "in", SCHEDULE_STATUSES))
            .where(filter=FieldFilter("serviceAppointmentAt", ">=", start))
            .where(filter=FieldFilter("serviceAppointmentAt", "<", next_start))
            .order_by("serviceAppointmentAt", direction=firestore.Query.ASCENDING)
        )
        return self._page(query, limit=limit, cursor=cursor, context=context)

    def _page(self, query, *, limit: int, cursor: str | None, context: dict) -> tuple[list[dict], dict]:
        if cursor:
            document_id = self._decode_cursor(cursor, context)
            snapshot = self._db.collection(BOOKINGS).document(document_id).get()
            if not snapshot.exists:
                raise BookingValidationError({"cursor": ["invalid_cursor"]})
            query = query.start_after(snapshot)
        documents = list(query.limit(limit + 1).stream())
        has_more = len(documents) > limit
        page = documents[:limit]
        next_cursor = self._encode_cursor(page[-1].id, context) if has_more and page else None
        return [_booking_to_api(document.to_dict() or {}) for document in page], {
            "nextCursor": next_cursor,
            "hasMore": has_more,
        }

    def _encode_cursor(self, document_id: str, context: dict) -> str:
        payload = json.dumps(
            {"documentId": document_id, "contextHash": _context_hash(context)},
            sort_keys=True, separators=(",", ":"),
        ).encode("utf-8")
        signature = hmac.new(self._cursor_key, payload, hashlib.sha256).digest()
        return _b64(payload + signature)

    def _decode_cursor(self, cursor: str, context: dict) -> str:
        try:
            packed = _unb64(cursor)
            payload, signature = packed[:-32], packed[-32:]
            expected = hmac.new(self._cursor_key, payload, hashlib.sha256).digest()
            if not hmac.compare_digest(signature, expected):
                raise ValueError
            value = json.loads(payload.decode("utf-8"))
            if value.get("contextHash") != _context_hash(context) or not isinstance(value.get("documentId"), str):
                raise ValueError
            return value["documentId"]
        except (ValueError, UnicodeDecodeError, json.JSONDecodeError, TypeError):
            raise BookingValidationError({"cursor": ["invalid_cursor"]}) from None


def _booking_to_api(booking: dict) -> dict:
    service_snapshot = booking.get("providerServiceSnapshot") or {}
    result = {
        "bookingId": booking.get("bookingId"),
        "customerId": booking.get("customerAccountId"),
        "providerId": booking.get("providerAccountId"),
        "providerServiceId": booking.get("providerServiceId"),
        "status": STORAGE_TO_API_STATUS.get(booking.get("status"), booking.get("status")),
        "version": booking.get("version"),
        "problemDescription": booking.get("problemDescription"),
        "serviceAddress": booking.get("serviceAddress"),
        "startingPricePiastres": booking.get("startingPricePiastres", service_snapshot.get("startingPriceSnapshot")),
        "createdAt": _iso(booking.get("createdAt")),
        "updatedAt": _iso(booking.get("updatedAt")),
        "latestActivityAt": _iso(booking.get("latestActivityAt")),
    }
    if booking.get("requestedAppointmentAt") is not None:
        result["requestedAppointmentAt"] = _iso(booking["requestedAppointmentAt"])
    if booking.get("confirmedAppointmentAt") is not None:
        result["confirmedAppointmentAt"] = _iso(booking["confirmedAppointmentAt"])
    if booking.get("agreedPricePiastres") is not None:
        result["agreedPricePiastres"] = booking["agreedPricePiastres"]
    return result


def _iso(value: datetime) -> str:
    if not isinstance(value, datetime):
        raise ValueError("Booking timestamp is missing or invalid")
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def _b64(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).decode("ascii").rstrip("=")


def _unb64(value: str) -> bytes:
    return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))


def _context_hash(context: dict) -> str:
    encoded = json.dumps(context, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def _provider_timezone():
    try:
        return ZoneInfo("Africa/Cairo")
    except ZoneInfoNotFoundError:
        raise BookingDependenciesUnavailable("Egypt time zone data is unavailable") from None
