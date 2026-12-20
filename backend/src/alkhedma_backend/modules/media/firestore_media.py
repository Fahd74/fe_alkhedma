"""Firestore metadata lifecycle and ownership checks for MediaAsset documents."""

from __future__ import annotations

from datetime import datetime, timezone
import hashlib
import hmac

from firebase_admin import firestore
from google.cloud.firestore_v1.base_query import FieldFilter

from alkhedma_backend.application.media import (
    MediaAssetNotUsable,
    MediaConflict,
    MediaForbidden,
    MediaNotFound,
    SUPPORTED_PURPOSES,
    profile_picture_purpose,
)
from alkhedma_backend.modules.authentication.firestore_idempotency import (
    FirestoreIdempotencyStore,
    IdempotencyState,
)


MEDIA_ASSETS = "mediaAssets"


class FirestoreMediaRepository:
    def __init__(self, db, idempotency: FirestoreIdempotencyStore) -> None:
        self._db = db
        self._idempotency = idempotency

    def new_media_asset_id(self, firebase_uid: str, key: str) -> str:
        """Use a stable opaque ID so concurrent retries cannot mint orphan paths."""
        derived = self._idempotency.derive_key("alkhedma.media.asset-id.v1")
        value = "\0".join((firebase_uid, key)).encode("utf-8")
        return hmac.new(derived, value, hashlib.sha256).hexdigest()

    def lookup_idempotency(self, *, scope: str, caller, key: str, payload: dict, now=None):
        return self._idempotency.lookup(
            scope=scope,
            principal=caller.firebase_uid,
            key=key,
            payload=payload,
            now=now,
        )

    def create_upload_session(
        self, *, caller, key: str, payload: dict, asset: dict, response: dict, now: datetime
    ) -> dict:
        def operation(tx):
            self._require_identity(tx, caller)
            if "bookingId" in payload:
                self._require_booking_participant(tx, caller, payload["bookingId"], payload["purpose"])
            ref = self._db.collection(MEDIA_ASSETS).document(asset["mediaAssetId"])
            existing = ref.get(transaction=tx)
            if existing.exists:
                # An idempotency key remains reserved beyond its 24-hour
                # retention if its deterministic asset ID already exists.
                raise MediaConflict("MEDIA_SESSION_EXISTS")
            tx.create(ref, asset)
            return response

        state, result = self._idempotency.run_atomically(
            scope="media.uploadSession",
            principal=caller.firebase_uid,
            key=key,
            payload=payload,
            operation=operation,
            now=now,
        )
        return self._result_or_conflict(state, result)

    def complete_upload(
        self,
        *,
        caller,
        media_asset_id: str,
        key: str,
        payload: dict,
        actual_content_type: str,
        actual_size_bytes: int,
        now: datetime,
    ) -> dict:
        ref = self._db.collection(MEDIA_ASSETS).document(media_asset_id)

        def operation(tx):
            self._require_identity(tx, caller)
            snapshot = ref.get(transaction=tx)
            if not snapshot.exists:
                raise MediaNotFound()
            asset = snapshot.to_dict() or {}
            self._require_owner(asset, caller.account_id)
            if asset.get("status") == "ready":
                if (
                    asset.get("contentType") != actual_content_type
                    or asset.get("sizeBytes") != actual_size_bytes
                ):
                    raise MediaConflict("MEDIA_STATE_CONFLICT")
                return _asset_response(media_asset_id, asset)
            if asset.get("status") != "pending":
                raise MediaConflict("MEDIA_STATE_CONFLICT")
            if (
                asset.get("contentType") != actual_content_type
                or asset.get("sizeBytes") != actual_size_bytes
            ):
                raise MediaConflict("MEDIA_METADATA_CHANGED")
            changes = {
                "status": "ready",
                "completedAt": now,
                "updatedAt": now,
            }
            tx.update(ref, changes)
            return _asset_response(media_asset_id, {**asset, **changes})

        state, result = self._idempotency.run_atomically(
            scope="media.complete",
            principal=caller.firebase_uid,
            key=key,
            payload=payload,
            operation=operation,
            now=now,
        )
        return self._result_or_conflict(state, result)

    def get_owned_asset(self, media_asset_id: str, owner_account_id: str) -> dict | None:
        snapshot = self._db.collection(MEDIA_ASSETS).document(media_asset_id).get()
        if not snapshot.exists:
            return None
        asset = snapshot.to_dict() or {}
        if asset.get("ownerAccountId") != owner_account_id:
            return None
        return asset

    def get_ready_asset(self, media_asset_id: str) -> dict | None:
        snapshot = self._db.collection(MEDIA_ASSETS).document(media_asset_id).get()
        if not snapshot.exists:
            return None
        asset = snapshot.to_dict() or {}
        if asset.get("status") != "ready":
            return None
        return asset

    def can_access_asset(self, caller, asset: dict) -> bool:
        if asset.get("ownerAccountId") == caller.account_id:
            return True
        purpose = asset.get("purpose")
        if purpose in {"providerProfilePicture", "customerProfilePicture"}:
            owner = self._db.collection("userAccounts").document(asset["ownerAccountId"]).get()
            role = (owner.to_dict() or {}).get("role")
            if purpose == "providerProfilePicture" and role == "provider":
                return caller.role == "customer"
            if purpose == "customerProfilePicture" and role == "customer" and caller.role == "provider":
                query = (
                    self._db.collection("bookings")
                    .where(filter=FieldFilter("customerAccountId", "==", asset["ownerAccountId"]))
                    .where(filter=FieldFilter("providerAccountId", "==", caller.account_id))
                    .limit(1)
                )
                return bool(list(query.get()))
            return False
        if purpose == "bookingRequest":
            query = self._db.collection("bookings").where(
                filter=FieldFilter("mediaAssetIds", "array_contains", asset["mediaAssetId"])
            ).limit(10)
            bookings = list(query.get())
            if not bookings:
                return False
            return any(
                caller.account_id in (booking.to_dict() or {}).get("participantAccountIds", [])
                for booking in bookings
            )
        if purpose in {"bookingClarificationRequest", "bookingClarificationResponse"}:
            booking_id = asset.get("bookingId")
            media_asset_id = asset.get("mediaAssetId")
            if not isinstance(booking_id, str) or not isinstance(media_asset_id, str):
                return False
            booking_ref = self._db.collection("bookings").document(booking_id)
            booking = booking_ref.get()
            data = booking.to_dict() or {}
            participants = data.get("participantAccountIds")
            if not (booking.exists and isinstance(participants, list) and caller.account_id in participants):
                return False
            field = (
                "mediaAssetIds"
                if purpose == "bookingClarificationRequest"
                else "responseMediaAssetIds"
            )
            clarifications = (
                booking_ref.collection("clarificationRequests")
                .where(filter=FieldFilter(field, "array_contains", media_asset_id))
                .limit(1)
                .get()
            )
            return bool(list(clarifications))
        return False

    def is_booking_participant(self, caller, booking_id: str, purpose: str) -> bool:
        booking = self._db.collection("bookings").document(booking_id).get()
        data = booking.to_dict() or {}
        participants = data.get("participantAccountIds")
        if not booking.exists or not isinstance(participants, list) or caller.account_id not in participants:
            return False
        if purpose == "bookingClarificationRequest":
            return data.get("providerAccountId") == caller.account_id and caller.role == "provider"
        if purpose == "bookingClarificationResponse":
            return data.get("customerAccountId") == caller.account_id and caller.role == "customer"
        return False

    def is_usable_in_transaction(
        self, tx, media_asset_id: str, owner_account_id: str, *, purpose: str
    ) -> bool:
        if purpose not in SUPPORTED_PURPOSES:
            return False
        snapshot = self._db.collection(MEDIA_ASSETS).document(media_asset_id).get(transaction=tx)
        if not snapshot.exists:
            return False
        asset = snapshot.to_dict() or {}
        return (
            asset.get("ownerAccountId") == owner_account_id
            and asset.get("purpose") == purpose
            and asset.get("status") == "ready"
        )

    def assert_usable_in_transaction(
        self, tx, owner_account_id: str, media_asset_id: str, role: str
    ) -> None:
        purpose = profile_picture_purpose(role)
        if purpose is None:
            raise MediaAssetNotUsable()
        if not self.is_usable_in_transaction(
            tx, media_asset_id, owner_account_id, purpose=purpose
        ):
            raise MediaAssetNotUsable()

    def begin_delete(self, caller, media_asset_id: str, *, now: datetime) -> dict | None:
        asset_ref = self._db.collection(MEDIA_ASSETS).document(media_asset_id)

        def operation(tx):
            self._require_identity(tx, caller)
            snapshot = asset_ref.get(transaction=tx)
            if not snapshot.exists:
                return None
            asset = snapshot.to_dict() or {}
            self._require_owner(asset, caller.account_id)
            status = asset.get("status")
            if status == "deleting":
                # A previous Storage delete may have succeeded even if its
                # response or the metadata finalization was lost. Retry it.
                return asset
            if status not in {"pending", "ready"}:
                raise MediaConflict("MEDIA_STATE_CONFLICT")
            if status == "pending":
                expires = asset.get("uploadExpiresAt")
                if not isinstance(expires, datetime) or _utc(expires) > now:
                    raise MediaConflict("MEDIA_UPLOAD_SESSION_ACTIVE")
            if self._has_reference(tx, media_asset_id):
                raise MediaConflict("MEDIA_ASSET_IN_USE")
            tx.update(asset_ref, {
                "status": "deleting",
                "updatedAt": now,
            })
            return asset

        return self._run_transaction(operation)

    def finish_delete(self, media_asset_id: str) -> None:
        ref = self._db.collection(MEDIA_ASSETS).document(media_asset_id)

        def operation(tx):
            snapshot = ref.get(transaction=tx)
            if snapshot.exists and (snapshot.to_dict() or {}).get("status") == "deleting":
                tx.delete(ref)

        self._run_transaction(operation)

    def _has_reference(self, tx, media_asset_id: str) -> bool:
        queries = (
            self._db.collection("userAccounts")
            .where(filter=FieldFilter("profilePictureMediaAssetId", "==", media_asset_id))
            .limit(1),
            self._db.collection("providerDiscoveryEntries")
            .where(filter=FieldFilter("profilePictureMediaAssetId", "==", media_asset_id))
            .limit(1),
            self._db.collection("bookings")
            .where(filter=FieldFilter("mediaAssetIds", "array_contains", media_asset_id))
            .limit(1),
            self._db.collection_group("clarificationRequests")
            .where(filter=FieldFilter("mediaAssetIds", "array_contains", media_asset_id))
            .limit(1),
            self._db.collection_group("clarificationRequests")
            .where(filter=FieldFilter("responseMediaAssetIds", "array_contains", media_asset_id))
            .limit(1),
        )
        return any(list(tx.get(query)) for query in queries)

    def _require_identity(self, tx, caller) -> None:
        mapping_ref = self._db.collection("firebaseUidMappings").document(caller.firebase_uid)
        account_ref = self._db.collection("userAccounts").document(caller.account_id)
        mapping_snapshot = mapping_ref.get(transaction=tx)
        account_snapshot = account_ref.get(transaction=tx)
        mapping = mapping_snapshot.to_dict() or {}
        account = account_snapshot.to_dict() or {}
        if (
            not mapping_snapshot.exists
            or mapping.get("accountId") != caller.account_id
            or not account_snapshot.exists
            or account.get("firebaseUid") != caller.firebase_uid
            or account.get("accountId") != caller.account_id
            or account.get("role") != caller.role
            or account.get("status") != "active"
        ):
            raise MediaForbidden()

    def _require_booking_participant(self, tx, caller, booking_id: str, purpose: str) -> None:
        ref = self._db.collection("bookings").document(booking_id)
        snapshot = ref.get(transaction=tx)
        booking = snapshot.to_dict() or {}
        participants = booking.get("participantAccountIds")
        if not snapshot.exists or not isinstance(participants, list) or caller.account_id not in participants:
            raise MediaForbidden()
        if purpose == "bookingClarificationRequest":
            eligible = caller.role == "provider" and booking.get("providerAccountId") == caller.account_id
        else:
            eligible = caller.role == "customer" and booking.get("customerAccountId") == caller.account_id
        if not eligible:
            raise MediaForbidden()

    @staticmethod
    def _require_owner(asset: dict, owner_account_id: str) -> None:
        if asset.get("ownerAccountId") != owner_account_id:
            raise MediaForbidden()

    @staticmethod
    def _result_or_conflict(state, result):
        if state == IdempotencyState.PAYLOAD_MISMATCH:
            raise MediaConflict("IDEMPOTENCY_KEY_REUSED")
        if state == IdempotencyState.IN_PROGRESS:
            raise MediaConflict("IDEMPOTENCY_IN_PROGRESS")
        if not isinstance(result, dict):
            raise RuntimeError("Media idempotency record has no response")
        return result

    def _run_transaction(self, operation):
        transaction = self._db.transaction()

        @firestore.transactional
        def execute(tx):
            return operation(tx)

        return execute(transaction)


def _utc(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Media timestamps must include a timezone")
    return value.astimezone(timezone.utc)


def _asset_response(media_asset_id: str, asset: dict) -> dict:
    return {
        "mediaAssetId": media_asset_id,
        "purpose": asset["purpose"],
        "contentType": asset["contentType"],
        "sizeBytes": asset["sizeBytes"],
        "status": "ready",
    }
