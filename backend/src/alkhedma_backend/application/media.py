"""Shared Media validation and authenticated lifecycle use cases."""

from __future__ import annotations

from datetime import datetime, timezone
import uuid

from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState


SUPPORTED_PURPOSES = {
    "providerProfilePicture",
    "customerProfilePicture",
    "bookingRequest",
    "bookingClarificationRequest",
    "bookingClarificationResponse",
}
SUPPORTED_CONTENT_TYPES = {"image/jpeg", "image/png", "image/webp"}
MAX_MEDIA_SIZE_BYTES = 5 * 1024 * 1024


class MediaError(Exception):
    """Base class for safe Media operation failures."""


class MediaValidationError(MediaError):
    def __init__(self, field_errors: dict[str, list[str]]) -> None:
        self.field_errors = field_errors
        super().__init__("Media request validation failed")


class MediaForbidden(MediaError):
    pass


class MediaNotFound(MediaError):
    pass


class MediaConflict(MediaError):
    def __init__(self, code: str) -> None:
        self.code = code
        super().__init__(code)


class MediaDependenciesUnavailable(MediaError):
    pass


class MediaAssetNotUsable(MediaError):
    pass


class MediaService:
    """Authorize callers and coordinate metadata with private object storage."""

    def __init__(self, repository, storage, *, clock=None, id_factory=None) -> None:
        self._repository = repository
        self._storage = storage
        self._clock = clock or (lambda: datetime.now(timezone.utc))
        self._id_factory = id_factory or (lambda: uuid.uuid4().hex)

    def create_upload_session(self, caller, key: str, body: object) -> dict:
        payload = _validate_upload_body(body)
        if self._repository is None or self._storage is None:
            raise MediaDependenciesUnavailable()

        state, result = self._repository.lookup_idempotency(
            scope="media.uploadSession", caller=caller, key=key, payload=payload, now=_utc(self._clock())
        )
        replay = _handle_idempotency_lookup(state, result)
        if replay is not None:
            return replay
        self._authorize_upload_context(caller, payload)

        make_id = getattr(self._repository, "new_media_asset_id", None)
        media_asset_id = make_id(caller.firebase_uid, key) if make_id else self._id_factory()
        storage_path = self._storage.object_path(media_asset_id, payload["contentType"])
        created_at = _utc(self._clock())
        # Minting a short-lived URL is outside Firestore transactions. The
        # repository atomically stores the asset and the idempotent response.
        try:
            session = self._storage.create_upload_session(
                storage_path,
                content_type=payload["contentType"],
            )
        except Exception:
            raise MediaDependenciesUnavailable() from None

        asset = {
            "mediaAssetId": media_asset_id,
            "ownerAccountId": caller.account_id,
            "purpose": payload["purpose"],
            "contentType": payload["contentType"],
            "sizeBytes": payload["sizeBytes"],
            "storageBucket": self._storage.bucket,
            "storagePath": storage_path,
            "status": "pending",
            "uploadExpiresAt": session["expiresAt"],
            "createdAt": created_at,
            "updatedAt": created_at,
        }
        if "bookingId" in payload:
            asset["bookingId"] = payload["bookingId"]

        response = {
            "mediaAssetId": media_asset_id,
            "uploadUrl": session["uploadUrl"],
            "expiresAt": _iso(session["expiresAt"]),
            "requiredHeaders": {"content-type": payload["contentType"]},
        }
        try:
            return self._repository.create_upload_session(
                caller=caller,
                key=key,
                payload=payload,
                asset=asset,
                response=response,
                now=created_at,
            )
        except Exception:
            # The object has not been uploaded yet. Best-effort revocation is
            # unavailable for signed URLs; the random path remains unreferenced.
            raise

    def complete_upload(self, caller, media_asset_id: str, key: str, body: object) -> dict:
        _validate_id("mediaAssetId", media_asset_id)
        if not isinstance(body, dict) or set(body) != {"purpose"}:
            raise MediaValidationError({"body": ["invalid_shape"]})
        purpose = body.get("purpose")
        if not isinstance(purpose, str) or purpose not in SUPPORTED_PURPOSES:
            raise MediaValidationError({"purpose": ["invalid_choice"]})
        if self._repository is None or self._storage is None:
            raise MediaDependenciesUnavailable()

        canonical_payload = {"mediaAssetId": media_asset_id, "purpose": purpose}
        state, result = self._repository.lookup_idempotency(
            scope="media.complete", caller=caller, key=key,
            payload=canonical_payload, now=_utc(self._clock()),
        )
        replay = _handle_idempotency_lookup(state, result)
        if replay is not None:
            return replay

        asset = self._repository.get_owned_asset(media_asset_id, caller.account_id)
        if asset is None:
            raise MediaNotFound()
        if asset.get("purpose") != purpose:
            raise MediaValidationError({"purpose": ["does_not_match_upload_session"]})
        if asset.get("status") not in {"ready", "pending"}:
            raise MediaConflict("MEDIA_STATE_CONFLICT")

        actual_type = asset.get("contentType")
        actual_size = asset.get("sizeBytes")
        if asset.get("status") == "pending":
            try:
                info = self._storage.get_object_info(asset["storagePath"])
                if info.get("sizeBytes", 0) > MAX_MEDIA_SIZE_BYTES:
                    raise MediaValidationError({"file": ["size_exceeds_maximum"]})
                content = self._storage.download_object(asset["storagePath"], MAX_MEDIA_SIZE_BYTES)
            except MediaValidationError:
                raise
            except FileNotFoundError:
                raise MediaConflict("MEDIA_UPLOAD_INCOMPLETE") from None
            except Exception:
                raise MediaDependenciesUnavailable() from None

            actual_type = _verified_image_type(content)
            actual_size = len(content)
            if (
                actual_size < 1
                or actual_size > MAX_MEDIA_SIZE_BYTES
                or actual_size != asset.get("sizeBytes")
                or info.get("sizeBytes") != actual_size
                or info.get("contentType") != asset.get("contentType")
                or actual_type != asset.get("contentType")
            ):
                raise MediaValidationError({"file": ["stored_metadata_mismatch"]})

        now = _utc(self._clock())
        try:
            completed = self._repository.complete_upload(
                caller=caller,
                media_asset_id=media_asset_id,
                key=key,
                payload=canonical_payload,
                actual_content_type=actual_type,
                actual_size_bytes=actual_size,
                now=now,
            )
        except Exception:
            raise MediaDependenciesUnavailable() from None
        return completed

    def get_download_url(self, caller, media_asset_id: str) -> dict:
        _validate_id("mediaAssetId", media_asset_id)
        if self._repository is None or self._storage is None:
            raise MediaDependenciesUnavailable()
        asset = self._repository.get_ready_asset(media_asset_id)
        if asset is None:
            raise MediaNotFound()
        if not self._repository.can_access_asset(caller, asset):
            # Do not reveal whether a ready asset exists to an unauthorized caller.
            raise MediaNotFound()
        try:
            result = self._storage.create_download_url(asset["storagePath"])
        except Exception:
            raise MediaDependenciesUnavailable() from None
        return {"downloadUrl": result["downloadUrl"], "expiresAt": _iso(result["expiresAt"])}

    def delete_asset(self, caller, media_asset_id: str) -> None:
        _validate_id("mediaAssetId", media_asset_id)
        if self._repository is None or self._storage is None:
            raise MediaDependenciesUnavailable()
        asset = self._repository.begin_delete(caller, media_asset_id, now=_utc(self._clock()))
        if asset is None:
            raise MediaNotFound()
        try:
            self._storage.delete_object(asset["storagePath"])
            self._repository.finish_delete(media_asset_id)
        except Exception:
            # Keep the asset unavailable and in `deleting` after an ambiguous
            # provider result. A repeated DELETE retries idempotently and avoids
            # exposing metadata for an object that may already be gone.
            raise MediaDependenciesUnavailable() from None

    def assert_usable(self, account_id: str, media_asset_id: str, role: str) -> None:
        _validate_id("mediaAssetId", media_asset_id)
        if self._repository is None:
            raise MediaDependenciesUnavailable()
        purpose = profile_picture_purpose(role)
        if purpose is None:
            raise MediaAssetNotUsable()
        asset = self._repository.get_owned_asset(media_asset_id, account_id)
        if not _asset_is_usable(asset, account_id, purpose):
            raise MediaAssetNotUsable()

    def assert_usable_in_transaction(
        self, tx, media_asset_id: str, owner_account_id: str, role: str
    ) -> bool:
        purpose = profile_picture_purpose(role)
        if purpose is None:
            return False
        return self._repository.is_usable_in_transaction(
            tx, media_asset_id, owner_account_id, purpose=purpose
        )

    def _authorize_upload_context(self, caller, payload: dict) -> None:
        purpose = payload["purpose"]
        expected_profile_role = {
            "providerProfilePicture": "provider",
            "customerProfilePicture": "customer",
        }.get(purpose)
        if expected_profile_role is not None and caller.role != expected_profile_role:
            raise MediaForbidden()
        if purpose == "bookingRequest" and caller.role != "customer":
            raise MediaForbidden()
        if purpose == "bookingClarificationRequest" and caller.role != "provider":
            raise MediaForbidden()
        if purpose == "bookingClarificationResponse" and caller.role != "customer":
            raise MediaForbidden()
        if purpose.startswith("bookingClarification"):
            if not self._repository or not self._repository.is_booking_participant(
                caller, payload["bookingId"], purpose
            ):
                raise MediaForbidden()


def profile_picture_purpose(role: str) -> str | None:
    return {
        "customer": "customerProfilePicture",
        "provider": "providerProfilePicture",
    }.get(role)


def _validate_upload_body(body: object) -> dict:
    if not isinstance(body, dict):
        raise MediaValidationError({"body": ["invalid_object"]})
    allowed = {"purpose", "contentType", "sizeBytes", "bookingId"}
    errors = {}
    if set(body) - allowed:
        errors["body"] = ["unexpected_field"]
    purpose = body.get("purpose")
    if not isinstance(purpose, str) or purpose not in SUPPORTED_PURPOSES:
        errors["purpose"] = ["invalid_choice"]
    content_type = body.get("contentType")
    if not isinstance(content_type, str) or content_type not in SUPPORTED_CONTENT_TYPES:
        errors["contentType"] = ["invalid_choice"]
    size = body.get("sizeBytes")
    if isinstance(size, bool) or not isinstance(size, int) or not 1 <= size <= MAX_MEDIA_SIZE_BYTES:
        errors["sizeBytes"] = ["out_of_range"]
    booking_id = body.get("bookingId")
    requires_booking = purpose in {"bookingClarificationRequest", "bookingClarificationResponse"}
    if requires_booking:
        _id_error = _validate_id_value(booking_id)
        if _id_error:
            errors["bookingId"] = [_id_error]
    elif "bookingId" in body:
        errors["bookingId"] = ["not_allowed_for_purpose"]
    if errors:
        raise MediaValidationError(errors)
    result = {"purpose": purpose, "contentType": content_type, "sizeBytes": size}
    if requires_booking:
        result["bookingId"] = booking_id
    return result


def _validate_id(field: str, value: object) -> None:
    if _validate_id_value(value):
        raise MediaValidationError({field: ["invalid_length"]})


def _validate_id_value(value: object) -> str | None:
    if not isinstance(value, str) or not 1 <= len(value) <= 128:
        return "invalid_length"
    return None


def _verified_image_type(content: bytes) -> str | None:
    """Decode the image and return its true MIME type; reject malformed payloads."""
    try:
        from io import BytesIO
        from PIL import Image

        with Image.open(BytesIO(content)) as image:
            image.verify()
            image_format = image.format
    except Exception:
        return None
    return {"JPEG": "image/jpeg", "PNG": "image/png", "WEBP": "image/webp"}.get(image_format)


def _asset_is_usable(asset: dict | None, owner_account_id: str, purpose: str) -> bool:
    return bool(
        asset
        and asset.get("ownerAccountId") == owner_account_id
        and asset.get("purpose") == purpose
        and asset.get("status") == "ready"
    )


def _handle_idempotency_lookup(state, result):
    if state == IdempotencyState.PAYLOAD_MISMATCH:
        raise MediaConflict("IDEMPOTENCY_KEY_REUSED")
    if state == IdempotencyState.IN_PROGRESS:
        raise MediaConflict("IDEMPOTENCY_IN_PROGRESS")
    if state == IdempotencyState.REPLAY:
        if not isinstance(result, dict):
            raise MediaDependenciesUnavailable()
        return result
    return None


def _utc(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Media timestamps must include a timezone")
    return value.astimezone(timezone.utc)


def _iso(value: datetime) -> str:
    return _utc(value).isoformat(timespec="seconds").replace("+00:00", "Z")
