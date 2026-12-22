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
    BookingMutationResult,
    BookingNotFound,
    BookingValidationError,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
    IdempotencyState,
)
from alkhedma_backend.reference_data import load_reference_catalogue


USER_ACCOUNTS = "userAccounts"
FIREBASE_UID_MAPPINGS = "firebaseUidMappings"
CUSTOMER_PROFILES = "customerProfiles"
PROVIDER_SERVICES = "providerServices"
PROVIDER_COVERAGES = "providerCoverages"
PROVIDER_SCHEDULES = "providerWorkingSchedules"
BOOKINGS = "bookings"
# Reviews-owned collection; a Review document ID equals its Booking ID
# (FirestoreReviewsStore), so review existence is a keyed read, never a query.
REVIEWS = "reviews"

_DELETED_COUNTERPART_NAME = "مستخدم محذوف"


def _is_document_id(value: object) -> bool:
    return (
        isinstance(value, str)
        and 1 <= len(value) <= 128
        and "/" not in value
        and value not in {".", ".."}
        and not (value.startswith("__") and value.endswith("__") and len(value) > 4)
        and value == value.strip()
    )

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
        catalogue = load_reference_catalogue()
        self._service_categories = {
            item.id: item.name for item in catalogue.service_categories
        }
        self._governorate_ids = {item.id for item in catalogue.governorates}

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
            raise BookingConflict("STATE_CONFLICT")
        if not isinstance(result, dict):
            raise RuntimeError("Booking idempotency record has no response")
        if "apiResponse" not in result:
            return BookingMutationResult(result)
        notification_context = (
            result.get("notificationContext")
            if state is IdempotencyState.STARTED
            else None
        )
        return BookingMutationResult(result["apiResponse"], notification_context)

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
        self._validate_booking_media(tx, media_ids, account_id)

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
            "latestProposedPricePiastres": payload["initialOffer"]["amountPiastres"],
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
        return {
            "apiResponse": _booking_to_api(booking),
            "notificationContext": _booking_notification_context(
                operation="create",
                booking=booking,
                actor_account_id=account_id,
            ),
        }

    def _validate_booking_media(self, tx, media_ids: list[str], account_id: str) -> None:
        if not media_ids:
            return
        if self._media_validator is None:
            raise BookingDependenciesUnavailable("Booking media validation is unavailable")
        for media_id in media_ids:
            if not self._media_validator(
                tx,
                media_id,
                account_id,
                purpose="bookingRequest",
            ):
                raise BookingValidationError({"mediaAssetIds": ["ineligible_asset"]})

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
        return _booking_to_api(
            booking, has_review=self._has_review(booking_id, booking)
        )

    def get_party_display_batch(self, *, account_id: str, booking_ids: list[str]) -> list[dict]:
        # Verify caller participation in every requested Booking before
        # resolving counterpart display data; fail the entire batch on 404.
        # Two batch reads (bookings, then counterpart accounts) instead of
        # one read per Booking plus one per counterpart.
        booking_refs = [self._db.collection(BOOKINGS).document(bid) for bid in booking_ids]
        bookings = {
            snapshot.id: snapshot
            for snapshot in self._db.get_all(booking_refs)
        }
        entries: list[tuple[str, str]] = []
        counterpart_ids: list[str] = []
        for booking_id in booking_ids:
            snapshot = bookings.get(booking_id)
            if snapshot is None or not snapshot.exists:
                raise BookingNotFound()
            booking = snapshot.to_dict() or {}
            participants = booking.get("participantAccountIds")
            customer_id = booking.get("customerAccountId")
            provider_id = booking.get("providerAccountId")
            # The caller must be one of the two parties, not merely present
            # in participantAccountIds: a third/corrupt entry there must not
            # receive either party's display data.
            if (
                not isinstance(participants, list)
                or account_id not in participants
                or account_id not in {customer_id, provider_id}
                or customer_id == provider_id
            ):
                raise BookingNotFound()
            counterpart_id = provider_id if account_id == customer_id else customer_id
            if not isinstance(counterpart_id, str) or not counterpart_id:
                raise BookingDependenciesUnavailable("Booking counterpart account is unavailable")
            entries.append((booking_id, counterpart_id))
            if counterpart_id not in counterpart_ids:
                counterpart_ids.append(counterpart_id)

        # A counterpart ID that cannot be a document ID (corrupt data) is
        # treated like a deleted account below, never passed to document().
        resolvable = [cid for cid in counterpart_ids if _is_document_id(cid)]
        account_refs = [self._db.collection(USER_ACCOUNTS).document(cid) for cid in resolvable]
        accounts = {
            snapshot.id: (snapshot.to_dict() or {})
            for snapshot in self._db.get_all(account_refs)
            if snapshot.exists
        }

        results: list[dict] = []
        for booking_id, counterpart_id in entries:
            account = accounts.get(counterpart_id) or {}
            full_name = account.get("fullName")
            if not isinstance(full_name, str) or not full_name.strip():
                # Deleted/blank counterpart: placeholder name, no picture.
                # One missing account must not fail the whole batch (and the
                # booking list behind it) with 503.
                results.append(
                    {"bookingId": booking_id, "counterpartDisplayName": _DELETED_COUNTERPART_NAME}
                )
                continue
            item: dict = {
                "bookingId": booking_id,
                "counterpartDisplayName": full_name.strip()[:100],
            }
            picture_id = account.get("profilePictureMediaAssetId")
            if isinstance(picture_id, str) and picture_id:
                item["counterpartProfilePictureMediaAssetId"] = picture_id
            results.append(item)
        return results

    def list_offers(self, *, account_id: str, booking_id: str, limit: int, cursor: str | None):
        return self._list_negotiation_records(
            account_id=account_id, booking_id=booking_id, kind="offers", limit=limit, cursor=cursor
        )

    def list_appointment_proposals(self, *, account_id: str, booking_id: str, limit: int, cursor: str | None):
        return self._list_negotiation_records(
            account_id=account_id, booking_id=booking_id, kind="appointment-proposals", limit=limit, cursor=cursor
        )

    def _list_negotiation_records(self, *, account_id: str, booking_id: str, kind: str,
                                  limit: int, cursor: str | None):
        booking_ref = self._db.collection(BOOKINGS).document(booking_id)
        booking_snapshot = booking_ref.get()
        if not booking_snapshot.exists:
            raise BookingNotFound()
        booking = booking_snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise BookingNotFound()
        collection_name = "priceOffers" if kind == "offers" else "appointmentProposals"
        collection = booking_ref.collection(collection_name)
        context = {"kind": kind, "bookingId": booking_id, "accountId": account_id}
        query = collection.order_by("createdAt", direction=firestore.Query.ASCENDING)
        if cursor:
            document_id = self._decode_cursor(cursor, context)
            snapshot = collection.document(document_id).get()
            if not snapshot.exists:
                raise BookingValidationError({"cursor": ["invalid_cursor"]})
            query = query.start_after(snapshot)
        documents = list(query.limit(limit + 1).stream())
        has_more = len(documents) > limit
        page = documents[:limit]
        result = []
        for snapshot in page:
            value = snapshot.to_dict() or {}
            if collection_name == "priceOffers":
                result.append({
                    "offerId": snapshot.id,
                    "senderRole": "customer" if value.get("senderAccountId") == booking.get("customerAccountId") else "provider",
                    "amountPiastres": value.get("amountPiastres"),
                    "status": value.get("status", "Pending").casefold(),
                    "createdAt": _iso(value.get("createdAt")),
                    **({"note": value["note"]} if "note" in value else {}),
                })
            else:
                proposer = value.get("proposedByAccountId")
                appointment = value.get("appointmentAt", value.get("requestedAppointmentAt"))
                result.append({
                    "proposalId": snapshot.id,
                    "proposedByRole": "customer" if proposer == booking.get("customerAccountId") else "provider",
                    "appointmentAt": _iso(appointment),
                    "status": value.get("status", "Pending").casefold(),
                    "createdAt": _iso(value.get("createdAt")),
                })
        next_cursor = self._encode_cursor(page[-1].id, context) if has_more and page else None
        return result, {"nextCursor": next_cursor, "hasMore": has_more}

    def list_clarifications(self, *, account_id: str, booking_id: str,
                            limit: int, cursor: str | None):
        booking_ref = self._db.collection(BOOKINGS).document(booking_id)
        booking_snapshot = booking_ref.get()
        if not booking_snapshot.exists:
            raise BookingNotFound()
        booking = booking_snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise BookingNotFound()

        context = {"kind": "clarifications", "bookingId": booking_id, "accountId": account_id}
        collection = booking_ref.collection("clarificationRequests")
        query = collection.order_by("createdAt", direction=firestore.Query.ASCENDING)
        if cursor:
            document_id = self._decode_cursor(cursor, context)
            snapshot = collection.document(document_id).get()
            if not snapshot.exists:
                raise BookingValidationError({"cursor": ["invalid_cursor"]})
            query = query.start_after(snapshot)
        documents = list(query.limit(limit + 1).stream())
        has_more = len(documents) > limit
        page = documents[:limit]
        next_cursor = self._encode_cursor(page[-1].id, context) if has_more and page else None
        return [
            _clarification_to_api(snapshot.id, snapshot.to_dict() or {})
            for snapshot in page
        ], {"nextCursor": next_cursor, "hasMore": has_more}

    def mutate_booking(self, *, firebase_uid: str, principal: dict, operation: str,
                       booking_id: str, clarification_id: str | None, key: str,
                       payload: dict) -> dict:
        scope = f"booking.{operation}"
        now = datetime.now(timezone.utc)
        state, response = self._idempotency.run_atomically(
            scope=scope,
            principal=firebase_uid,
            key=key,
            payload={"bookingId": booking_id, "clarificationId": clarification_id, **payload},
            operation=lambda tx: self._mutate_booking_in_transaction(
                tx,
                principal=principal,
                operation=operation,
                booking_id=booking_id,
                clarification_id=clarification_id,
                payload=payload,
                now=now,
            ),
            now=now,
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise BookingConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.IN_PROGRESS:
            raise BookingConflict("STATE_CONFLICT")
        if not isinstance(response, dict):
            raise RuntimeError("Booking idempotency record has no response")
        # Older idempotency records stored the public response directly. New
        # records store the response and event context together so a replay can
        # return the same API result without sending another push.
        if "apiResponse" not in response:
            return BookingMutationResult(response)
        notification_context = (
            response.get("notificationContext")
            if state is IdempotencyState.STARTED
            else None
        )
        return BookingMutationResult(response["apiResponse"], notification_context)

    def _mutate_booking_in_transaction(
        self,
        tx,
        *,
        principal: dict,
        operation: str,
        booking_id: str,
        clarification_id: str | None,
        payload: dict,
        now: datetime,
    ) -> dict:
        account_id = principal["accountId"]
        role = principal["role"]
        booking_ref = self._db.collection(BOOKINGS).document(booking_id)
        booking_snapshot = booking_ref.get(transaction=tx)
        if not booking_snapshot.exists:
            raise BookingNotFound()
        booking = booking_snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise BookingNotFound()
        expected_role = "customer" if account_id == booking.get("customerAccountId") else "provider"
        if role != expected_role:
            raise BookingForbidden()
        if booking.get("version") != payload["expectedVersion"]:
            raise BookingConflict("VERSION_CONFLICT")

        status = booking.get("status")
        changes = {}
        transition_to = None
        history_metadata = {}
        result = None
        clarification_ref = None
        clarification = None

        if operation == "clarification_create":
            if role != "provider":
                raise BookingForbidden()
            if status != "Pending":
                raise BookingConflict("STATE_CONFLICT")
            open_requests = list(
                booking_ref.collection("clarificationRequests")
                .where(filter=FieldFilter("status", "==", "Open"))
                .limit(1)
                .stream(transaction=tx)
            )
            if open_requests:
                raise BookingConflict("STATE_CONFLICT")
            media_ids = payload.get("mediaAssetIds", [])
            self._validate_clarification_media(
                tx, media_ids, account_id, purpose="bookingClarificationRequest"
            )
            clarification_ref = booking_ref.collection("clarificationRequests").document()
            clarification = {
                "status": "Open",
                "mediaAssetIds": media_ids,
                "createdAt": now,
            }
            if "text" in payload:
                clarification["text"] = payload["text"]
            transition_to = "Clarification"
            changes["status"] = transition_to
            if booking.get("firstProviderResponseAt") is None:
                changes["firstProviderResponseAt"] = now

        elif operation == "clarification_respond":
            if role != "customer":
                raise BookingForbidden()
            if status != "Clarification" or not clarification_id:
                raise BookingConflict("STATE_CONFLICT")
            clarification_ref = booking_ref.collection("clarificationRequests").document(clarification_id)
            clarification_snapshot = clarification_ref.get(transaction=tx)
            if not clarification_snapshot.exists:
                raise BookingNotFound()
            clarification = clarification_snapshot.to_dict() or {}
            if clarification.get("status") != "Open":
                raise BookingConflict("STATE_CONFLICT")
            media_ids = payload.get("mediaAssetIds", [])
            self._validate_clarification_media(
                tx, media_ids, account_id, purpose="bookingClarificationResponse"
            )
            transition_to = "Pending"
            changes["status"] = transition_to

        elif operation == "reject":
            if role != "provider":
                raise BookingForbidden()
            if status not in {"Pending", "Clarification"}:
                raise BookingConflict("STATE_CONFLICT")
            transition_to = "Rejected"
            changes["status"] = transition_to
            if booking.get("firstProviderResponseAt") is None:
                changes["firstProviderResponseAt"] = now
            history_metadata = {
                "reasonCode": payload["reasonCode"],
                **({"details": payload["details"]} if "details" in payload else {}),
            }

        elif operation == "cancel":
            may_cancel = (
                (status in {"Pending", "Clarification"} and role == "customer")
                or (status == "Accepted" and role in {"customer", "provider"})
            )
            if not may_cancel:
                raise BookingConflict("STATE_CONFLICT")
            transition_to = "Cancelled"
            changes["status"] = transition_to
            cancellation = {
                "actorAccountId": account_id,
                "reasonCode": payload["reasonCode"],
                "cancelledAt": now,
            }
            if "details" in payload:
                cancellation["details"] = payload["details"]
            changes["cancellationDetails"] = cancellation

        elif operation == "status_transition":
            if role != "provider":
                raise BookingForbidden()
            target = {
                "onTheWay": "On The Way",
                "inProgress": "In Progress",
                "completed": "Completed",
            }[payload["status"]]
            allowed_sources = {
                "On The Way": {"Accepted"},
                "In Progress": {"Accepted", "On The Way"},
                "Completed": {"In Progress"},
            }
            if status not in allowed_sources[target]:
                raise BookingConflict("STATE_CONFLICT")
            transition_to = target
            changes["status"] = target

        else:
            raise ValueError(f"Unknown Booking lifecycle operation: {operation}")

        # Validate media before the first transaction write. Text-only commands
        # work without the external Shared Media dependency.
        history_ref = self._status_history_ref(booking_ref)
        changes.update({
            "version": booking["version"] + 1,
            "updatedAt": now,
            "latestActivityAt": now,
        })

        if operation == "clarification_create":
            tx.create(clarification_ref, clarification)
        elif operation == "clarification_respond":
            response = {
                "status": "Answered",
                "responseMediaAssetIds": payload.get("mediaAssetIds", []),
                "respondedAt": now,
            }
            if "text" in payload:
                response["responseText"] = payload["text"]
            tx.update(clarification_ref, response)
            clarification = {**clarification, **response}

        history = {
            "fromStatus": status,
            "toStatus": transition_to,
            "actorAccountId": account_id,
            "createdAt": now,
            **history_metadata,
        }
        tx.create(history_ref, history)
        tx.update(booking_ref, changes)

        if operation == "clarification_create":
            result = _clarification_to_api(clarification_ref.id, clarification)
        elif operation == "clarification_respond":
            result = _clarification_to_api(clarification_ref.id, clarification)
        else:
            result = _booking_to_api({**booking, **changes})
        return {
            "apiResponse": result,
            "notificationContext": _booking_notification_context(
                operation=operation,
                booking=booking,
                actor_account_id=account_id,
            ),
        }

    def _validate_clarification_media(
        self, tx, media_ids: list[str], account_id: str, *, purpose: str
    ) -> None:
        if not media_ids:
            return
        if self._media_validator is None:
            raise BookingDependenciesUnavailable("Booking media validation is unavailable")
        for media_id in media_ids:
            if not self._media_validator(tx, media_id, account_id, purpose=purpose):
                raise BookingValidationError({"mediaAssetIds": ["ineligible_asset"]})

    def edit_booking_request(
        self,
        *,
        firebase_uid: str,
        principal: dict,
        booking_id: str,
        key: str,
        payload: dict,
    ) -> dict:
        canonical = dict(payload)
        if "requestedAppointmentAt" in canonical:
            canonical["requestedAppointmentAt"] = _iso(canonical["requestedAppointmentAt"])
        now = datetime.now(timezone.utc)
        state, response = self._idempotency.run_atomically(
            scope="booking.edit_request",
            principal=firebase_uid,
            key=key,
            payload={"bookingId": booking_id, **canonical},
            operation=lambda tx: self._edit_request_in_transaction(
                tx,
                principal=principal,
                booking_id=booking_id,
                payload=payload,
                now=now,
            ),
            now=now,
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise BookingConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.IN_PROGRESS:
            raise BookingConflict("STATE_CONFLICT")
        if not isinstance(response, dict):
            raise RuntimeError("Booking idempotency record has no response")
        return response

    def _edit_request_in_transaction(
        self,
        tx,
        *,
        principal: dict,
        booking_id: str,
        payload: dict,
        now: datetime,
    ) -> dict:
        account_id = principal["accountId"]
        role = principal["role"]
        booking_ref = self._db.collection(BOOKINGS).document(booking_id)
        booking_snapshot = booking_ref.get(transaction=tx)
        if not booking_snapshot.exists:
            raise BookingNotFound()
        booking = booking_snapshot.to_dict() or {}
        if account_id not in booking.get("participantAccountIds", []):
            raise BookingNotFound()
        if role != "customer" or account_id != booking.get("customerAccountId"):
            raise BookingForbidden()
        if booking.get("version") != payload["expectedVersion"]:
            raise BookingConflict("VERSION_CONFLICT")
        # FR-BOOK-008 / BR-06: initial request fields are editable only before
        # the provider's first response while the booking is still Pending.
        if (
            booking.get("status") != "Pending"
            or booking.get("firstProviderResponseAt") is not None
        ):
            raise BookingConflict("STATE_CONFLICT")

        provider_id = booking["providerAccountId"]
        changes: dict = {}
        pending_proposal_ref = None
        pending_offer_ref = None
        offer_update: dict | None = None

        # Phase 1: every read and validation happens before the first
        # write. Firestore transactions reject reads after writes, and a
        # rejected edit must leave zero writes behind.
        if "mediaAssetIds" in payload:
            self._validate_booking_media(tx, payload["mediaAssetIds"], account_id)
            changes["mediaAssetIds"] = list(payload["mediaAssetIds"])

        if "serviceAddress" in payload:
            address = payload["serviceAddress"]
            if not self._valid_address(address):
                raise BookingValidationError({"serviceAddress": ["invalid_address"]})
            gov_id = address["governorateId"]
            if gov_id not in self._governorate_ids:
                raise BookingValidationError({"serviceAddress.governorateId": ["invalid_choice"]})
            # Coverage is one document per governorate with singular
            # providerAccountId/governorateId fields; query it exactly as
            # Booking creation does, with the same conflict code.
            coverage_query = (
                self._db.collection(PROVIDER_COVERAGES)
                .where(filter=FieldFilter("providerAccountId", "==", provider_id))
                .where(filter=FieldFilter("governorateId", "==", gov_id))
                .limit(1)
            )
            if not list(tx.get(coverage_query)):
                raise BookingConflict("PROVIDER_DOES_NOT_COVER_GOVERNORATE")
            changes["serviceAddress"] = dict(address)

        if "requestedAppointmentAt" in payload:
            appointment = payload["requestedAppointmentAt"]
            schedule_snap = self._db.collection(PROVIDER_SCHEDULES).document(provider_id).get(transaction=tx)
            schedule = schedule_snap.to_dict() or {}
            self._validate_schedule(schedule, appointment, now)
            pending_proposals = list(
                booking_ref.collection("appointmentProposals")
                .where(filter=FieldFilter("status", "==", "Pending"))
                .limit(2)
                .stream(transaction=tx)
            )
            # The editable proposal is the customer's single pending one;
            # a provider proposal, a missing one, or duplicates mean the
            # request is no longer in the editable initial state.
            if (
                len(pending_proposals) != 1
                or (pending_proposals[0].to_dict() or {}).get("proposedByAccountId")
                != account_id
            ):
                raise BookingConflict("STATE_CONFLICT")
            pending_proposal_ref = pending_proposals[0].reference
            changes["requestedAppointmentAt"] = appointment
            changes["serviceAppointmentAt"] = appointment

        if "initialOffer" in payload:
            offer = payload["initialOffer"]
            starting_price = booking.get("startingPricePiastres", 30000)
            if offer["amountPiastres"] < starting_price:
                raise BookingValidationError({"initialOffer.amountPiastres": ["below_starting_price"]})
            pending_offers = list(
                booking_ref.collection("priceOffers")
                .where(filter=FieldFilter("status", "==", "Pending"))
                .limit(2)
                .stream(transaction=tx)
            )
            if (
                len(pending_offers) != 1
                or (pending_offers[0].to_dict() or {}).get("senderAccountId")
                != account_id
            ):
                raise BookingConflict("STATE_CONFLICT")
            pending_offer_ref = pending_offers[0].reference
            offer_update = {"amountPiastres": offer["amountPiastres"]}
            if "note" in offer:
                offer_update["note"] = offer["note"]
            changes["latestProposedPricePiastres"] = offer["amountPiastres"]

        if "problemDescription" in payload:
            changes["problemDescription"] = payload["problemDescription"]

        # Phase 2: writes only, with the Booking root written once and
        # its version bumped exactly once.
        if pending_proposal_ref is not None:
            tx.update(
                pending_proposal_ref,
                {
                    "requestedAppointmentAt": changes["requestedAppointmentAt"],
                    "appointmentAt": changes["requestedAppointmentAt"],
                },
            )
        if pending_offer_ref is not None:
            tx.update(pending_offer_ref, offer_update)
        changes["version"] = booking["version"] + 1
        changes["updatedAt"] = now
        changes["latestActivityAt"] = now
        tx.update(booking_ref, changes)
        return _booking_to_api({**booking, **changes})

    def negotiate(self, *, firebase_uid: str, principal: dict, operation: str, booking_id: str,
                  record_id: str | None, key: str, payload: dict) -> dict:
        canonical = dict(payload)
        for field in ("appointmentAt",):
            if field in canonical:
                canonical[field] = _iso(canonical[field])
        now = datetime.now(timezone.utc)
        state, response = self._idempotency.run_atomically(
            scope=f"booking.{operation}", principal=firebase_uid, key=key, payload={
                "bookingId": booking_id, "recordId": record_id, **canonical,
            },
            operation=lambda tx: self._negotiate_in_transaction(
                tx, principal=principal, operation=operation, booking_id=booking_id,
                record_id=record_id, payload=payload, now=now,
            ),
            now=now,
        )
        if state is IdempotencyState.PAYLOAD_MISMATCH:
            raise BookingConflict("IDEMPOTENCY_KEY_REUSED")
        if state is IdempotencyState.IN_PROGRESS:
            raise BookingConflict("STATE_CONFLICT")
        if not isinstance(response, dict):
            raise RuntimeError("Booking idempotency record has no response")
        if "apiResponse" not in response:
            return BookingMutationResult(response)
        if state is IdempotencyState.STARTED:
            contexts = response.get("notificationContexts")
            single = response.get("notificationContext")
            if contexts is None:
                contexts = [single] if single else []
            return BookingMutationResult(
                response["apiResponse"],
                single,
                notification_contexts=contexts,
            )
        return BookingMutationResult(response["apiResponse"], None, notification_contexts=[])

    def _negotiate_in_transaction(self, tx, *, principal: dict, operation: str, booking_id: str,
                                  record_id: str | None, payload: dict, now: datetime) -> dict:
        account_id = principal["accountId"]
        role = principal["role"]
        booking_ref = self._db.collection(BOOKINGS).document(booking_id)
        booking_snapshot = booking_ref.get(transaction=tx)
        if not booking_snapshot.exists:
            raise BookingNotFound()
        booking = booking_snapshot.to_dict() or {}
        chat_ref = self._db.collection("bookingChats").document(booking_id)
        chat_snapshot = chat_ref.get(transaction=tx)
        if account_id not in booking.get("participantAccountIds", []):
            raise BookingNotFound()
        expected_role = "customer" if account_id == booking.get("customerAccountId") else "provider"
        if role != expected_role:
            raise BookingForbidden()
        if booking.get("version") != payload["expectedVersion"]:
            raise BookingConflict("VERSION_CONFLICT")

        is_offer = operation.startswith("offer_")
        collection_name = "priceOffers" if is_offer else "appointmentProposals"
        collection = booking_ref.collection(collection_name)
        item_ref = collection.document(record_id) if record_id else collection.document()
        item_snapshot = item_ref.get(transaction=tx) if record_id else None
        item = (item_snapshot.to_dict() or {}) if item_snapshot else {}
        status = booking.get("status")
        accepted_booking = status == "Accepted"
        allowed_states = {"Pending", "Accepted"} if not is_offer else {"Pending"}
        if status not in allowed_states or (is_offer and accepted_booking):
            raise BookingConflict("STATE_CONFLICT")

        changes = {}
        result_record = None
        actor_is_provider = role == "provider"
        if operation in {"offer_create", "appointment_create"}:
            if operation == "offer_create":
                if booking.get("agreedPricePiastres") is not None:
                    raise BookingConflict("STATE_CONFLICT")
                if payload["amountPiastres"] < booking.get("startingPricePiastres", 30000):
                    raise BookingValidationError({"amountPiastres": ["below_starting_price"]})
                sender_field = "senderAccountId"
                latest = list(collection.order_by("createdAt", direction=firestore.Query.DESCENDING).limit(1).stream(transaction=tx))
                if latest:
                    latest_value = latest[0].to_dict() or {}
                    latest_sender = latest_value.get(sender_field)
                    if latest_sender == account_id:
                        raise BookingConflict("STATE_CONFLICT")
                    if latest_value.get("status") == "Pending":
                        tx.update(latest[0].reference, {"status": "Superseded"})
                item = {
                    "senderAccountId": account_id, "amountPiastres": payload["amountPiastres"],
                    "status": "Pending", "createdAt": now,
                }
                if "note" in payload:
                    item["note"] = payload["note"]
                changes["latestProposedPricePiastres"] = payload["amountPiastres"]
                result_record = _offer_to_api(item_ref.id, item, booking)
            else:
                proposed_time = payload["appointmentAt"]
                schedule_ref = self._db.collection(PROVIDER_SCHEDULES).document(booking["providerAccountId"])
                schedule_snapshot = schedule_ref.get(transaction=tx)
                schedule = schedule_snapshot.to_dict() or {}
                self._validate_schedule(schedule, proposed_time, now)
                pending = list(collection.where(filter=FieldFilter("status", "==", "Pending")).limit(1).stream(transaction=tx))
                if pending:
                    pending_value = pending[0].to_dict() or {}
                    if pending_value.get("proposedByAccountId") == account_id:
                        raise BookingConflict("STATE_CONFLICT")
                    tx.update(pending[0].reference, {"status": "Superseded"})
                item = {
                    "proposedByAccountId": account_id, "appointmentAt": proposed_time,
                    "status": "Pending", "createdAt": now,
                }
                result_record = _appointment_to_api(item_ref.id, item, booking)
            # Once a Provider responds, initial booking inputs are no longer editable.
            if actor_is_provider and booking.get("firstProviderResponseAt") is None:
                changes["firstProviderResponseAt"] = now
            tx.create(item_ref, item)
        else:
            if item_snapshot is None or not item_snapshot.exists or item.get("status") != "Pending":
                raise BookingConflict("STATE_CONFLICT")
            actor_field = "senderAccountId" if is_offer else "proposedByAccountId"
            proposer_id = item.get(actor_field)
            if proposer_id not in {booking.get("customerAccountId"), booking.get("providerAccountId")}:
                raise BookingConflict("STATE_CONFLICT")
            if proposer_id == account_id:
                raise BookingConflict("STATE_CONFLICT")
            decision = operation.rsplit("_", 1)[1]
            if is_offer:
                item_status = "Accepted" if decision == "accept" else "Rejected"
                tx.update(item_ref, {"status": item_status})
                if decision == "accept":
                    changes["agreedPricePiastres"] = item["amountPiastres"]
                    changes["acceptedPriceOfferId"] = item_ref.id
            else:
                item_status = "Accepted" if decision == "accept" else "Declined"
                tx.update(item_ref, {"status": item_status})
                if decision == "accept":
                    appointment = item.get("appointmentAt", item.get("requestedAppointmentAt"))
                    changes["confirmedAppointmentAt"] = appointment
                    changes["serviceAppointmentAt"] = appointment
            if actor_is_provider and booking.get("firstProviderResponseAt") is None:
                changes["firstProviderResponseAt"] = now
            result_record = _booking_to_api({**booking, **changes})

        # A Booking becomes Accepted only after both independent agreements exist.
        final_price = changes.get("agreedPricePiastres", booking.get("agreedPricePiastres"))
        final_appointment = changes.get("confirmedAppointmentAt", booking.get("confirmedAppointmentAt"))
        accepted_now = status == "Pending" and final_price is not None and final_appointment is not None
        if accepted_now:
            changes["status"] = "Accepted"
            history_ref = self._status_history_ref(booking_ref)
            tx.create(history_ref, {
                "fromStatus": "Pending",
                "toStatus": "Accepted",
                "actorAccountId": account_id,
                "createdAt": now,
            })
            if not chat_snapshot.exists:
                tx.create(chat_ref, {})

        changes["version"] = booking["version"] + 1
        changes["updatedAt"] = now
        changes["latestActivityAt"] = now
        tx.update(booking_ref, changes)
        api_response = (
            result_record
            if operation in {"offer_create", "appointment_create"}
            else _booking_to_api({**booking, **changes})
        )
        notification_contexts = _booking_notification_contexts(
            operation=operation,
            booking=booking,
            actor_account_id=account_id,
            accepted_now=accepted_now,
        )
        return {
            "apiResponse": api_response,
            "notificationContext": notification_contexts[0] if notification_contexts else None,
            "notificationContexts": notification_contexts,
        }

    @staticmethod
    def _status_history_ref(booking_ref):
        return booking_ref.collection("statusHistory").document()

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

    def _has_review(self, booking_id: str, booking: dict) -> bool:
        # Only a Completed Booking can have a Review (Reviews publish
        # enforces it), so other statuses never pay for the read.
        if booking.get("status") != "Completed" or not _is_document_id(booking_id):
            return False
        return self._db.collection(REVIEWS).document(booking_id).get().exists

    def _reviewed_booking_ids(self, bookings: list[dict]) -> set[str]:
        # One batch get for the whole page (no N+1), restricted to the
        # Completed Bookings that could actually have a Review.
        completed_ids = [
            booking["bookingId"]
            for booking in bookings
            if booking.get("status") == "Completed"
            and _is_document_id(booking.get("bookingId"))
        ]
        if not completed_ids:
            return set()
        refs = [
            self._db.collection(REVIEWS).document(booking_id)
            for booking_id in completed_ids
        ]
        return {
            snapshot.id for snapshot in self._db.get_all(refs) if snapshot.exists
        }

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
        bookings = [document.to_dict() or {} for document in page]
        reviewed_ids = self._reviewed_booking_ids(bookings)
        return [
            _booking_to_api(
                booking, has_review=booking.get("bookingId") in reviewed_ids
            )
            for booking in bookings
        ], {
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


def _booking_to_api(booking: dict, *, has_review: bool = False) -> dict:
    # has_review defaults to False for the write paths: creation and every
    # Booking mutation either produce a non-Completed Booking or the first
    # transition into Completed, and a Review can only exist after that
    # transition commits. Read paths pass the real value (see _has_review /
    # _reviewed_booking_ids). An idempotency replay returns the stored
    # response, so its hasReview reflects the original outcome; clients
    # reload the Booking after mutations.
    service_snapshot = booking.get("providerServiceSnapshot") or {}
    result = {
        "bookingId": booking.get("bookingId"),
        "customerId": booking.get("customerAccountId"),
        "providerId": booking.get("providerAccountId"),
        "providerServiceId": booking.get("providerServiceId"),
        "status": STORAGE_TO_API_STATUS.get(booking.get("status"), booking.get("status")),
        "hasReview": bool(has_review),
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
    if booking.get("latestProposedPricePiastres") is not None:
        result["latestProposedPricePiastres"] = booking["latestProposedPricePiastres"]
    category_id = service_snapshot.get("serviceCategoryId")
    category_name = service_snapshot.get("serviceCategoryDisplayName")
    if category_id is not None and category_name is not None:
        result["serviceCategory"] = {"id": category_id, "name": category_name}
    return result


def _booking_notification_context(
    *, operation: str, booking: dict, actor_account_id: str
) -> dict | None:
    event_types = {
        "create": "bookingRequested",
        "offer_create": "offerSubmitted",
        "offer_accept": "offerResponded",
        "offer_reject": "offerResponded",
        "appointment_create": "appointmentProposed",
        "appointment_accept": "appointmentResponded",
        "appointment_decline": "appointmentResponded",
        "clarification_create": "clarificationRequested",
        "clarification_respond": "clarificationResponded",
        "reject": "bookingRejected",
        "cancel": "bookingCancelled",
        "status_transition": "bookingExecutionStatusChanged",
    }
    event_type = event_types.get(operation)
    if event_type is None:
        return None

    customer_id = booking["customerAccountId"]
    provider_id = booking["providerAccountId"]
    recipient_id = provider_id if actor_account_id == customer_id else customer_id
    return {"eventType": event_type, "recipientAccountId": recipient_id}


def _booking_notification_contexts(
    *,
    operation: str,
    booking: dict,
    actor_account_id: str,
    accepted_now: bool = False,
) -> list[dict]:
    contexts: list[dict] = []
    primary = _booking_notification_context(
        operation=operation,
        booking=booking,
        actor_account_id=actor_account_id,
    )
    if primary is not None:
        contexts.append(primary)
    if accepted_now:
        customer_id = booking["customerAccountId"]
        provider_id = booking["providerAccountId"]
        recipient_id = provider_id if actor_account_id == customer_id else customer_id
        contexts.append({"eventType": "bookingAccepted", "recipientAccountId": recipient_id})
    return contexts


def _offer_to_api(offer_id: str, offer: dict, booking: dict) -> dict:
    return {
        "offerId": offer_id,
        "senderRole": "customer" if offer.get("senderAccountId") == booking.get("customerAccountId") else "provider",
        "amountPiastres": offer.get("amountPiastres"),
        "status": offer.get("status", "Pending").casefold(),
        "createdAt": _iso(offer.get("createdAt")),
        **({"note": offer["note"]} if "note" in offer else {}),
    }


def _appointment_to_api(proposal_id: str, proposal: dict, booking: dict) -> dict:
    proposer = proposal.get("proposedByAccountId")
    appointment = proposal.get("appointmentAt", proposal.get("requestedAppointmentAt"))
    return {
        "proposalId": proposal_id,
        "proposedByRole": "customer" if proposer == booking.get("customerAccountId") else "provider",
        "appointmentAt": _iso(appointment),
        "status": proposal.get("status", "Pending").casefold(),
        "createdAt": _iso(proposal.get("createdAt")),
    }


def _clarification_to_api(clarification_id: str, clarification: dict) -> dict:
    result = {
        "clarificationId": clarification_id,
        "mediaAssetIds": clarification.get("mediaAssetIds", []),
        "status": clarification.get("status", "Open").casefold(),
        "createdAt": _iso(clarification.get("createdAt")),
    }
    if "text" in clarification:
        result["text"] = clarification["text"]
    if clarification.get("status") == "Answered":
        result["responseMediaAssetIds"] = clarification.get("responseMediaAssetIds", [])
        result["respondedAt"] = _iso(clarification.get("respondedAt"))
        if "responseText" in clarification:
            result["responseText"] = clarification["responseText"]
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
