"""Shared Media API authentication, validation, lifecycle, and OpenAPI tests."""

from datetime import datetime, timedelta, timezone
from io import BytesIO
import json
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker
from PIL import Image

from alkhedma_backend import create_app
from alkhedma_backend.application.media import MediaService
from alkhedma_backend.modules.authentication.firestore_idempotency import IdempotencyState
from alkhedma_backend.modules.identity_access.service import Caller, IdentityAccessError


NOW = datetime(2026, 12, 16, 10, 0, tzinfo=timezone.utc)
UPLOAD_KEY = "fe9d4e52-a2d7-4f2a-9efc-81d4f0256a0c"
COMPLETE_KEY = "f8bdb74e-f43d-41a1-b55d-532c22e5d314"


class IdentityStub:
    callers = {
        "customer-token": Caller("customer-1", "customer", "active", "uid-customer-1"),
        "provider-token": Caller("provider-1", "provider", "active", "uid-provider-1"),
        "other-token": Caller("customer-2", "customer", "active", "uid-customer-2"),
    }

    def resolve(self, token):
        if token not in self.callers:
            raise IdentityAccessError(401)
        return self.callers[token]


class MediaRepositoryStub:
    def __init__(self):
        self.assets = {}
        self.idempotency = {}
        self.allowed_bookings = {("provider-1", "booking-1"), ("customer-1", "booking-1")}
        self.allowed_profile_pairs = {("provider-1", "customer-1")}
        self.in_use = set()
        self.fail_delete_cleanup = False

    def new_media_asset_id(self, uid, key):
        return f"asset-{uid}-{key[:8]}"

    def lookup_idempotency(self, *, scope, caller, key, payload, now=None):
        record = self.idempotency.get((scope, caller.firebase_uid, key))
        if record is None:
            return IdempotencyState.STARTED, None
        if record[0] != payload:
            return IdempotencyState.PAYLOAD_MISMATCH, None
        return IdempotencyState.REPLAY, record[1]

    def create_upload_session(self, *, caller, key, payload, asset, response, now):
        self.assets[asset["mediaAssetId"]] = dict(asset)
        self.idempotency[("media.uploadSession", caller.firebase_uid, key)] = (payload, response)
        return response

    def complete_upload(self, *, caller, media_asset_id, key, payload,
                        actual_content_type, actual_size_bytes, now):
        asset = self.assets[media_asset_id]
        asset.update({"status": "ready", "completedAt": now, "updatedAt": now})
        result = {
            "mediaAssetId": media_asset_id,
            "purpose": asset["purpose"],
            "contentType": actual_content_type,
            "sizeBytes": actual_size_bytes,
            "status": "ready",
        }
        self.idempotency[("media.complete", caller.firebase_uid, key)] = (payload, result)
        return result

    def get_owned_asset(self, media_asset_id, owner_account_id):
        asset = self.assets.get(media_asset_id)
        if not asset or asset["ownerAccountId"] != owner_account_id:
            return None
        return asset

    def get_ready_asset(self, media_asset_id):
        asset = self.assets.get(media_asset_id)
        if not asset or asset.get("status") != "ready":
            return None
        return asset

    def can_access_asset(self, caller, asset):
        if caller.account_id == asset["ownerAccountId"]:
            return True
        if asset.get("purpose") == "providerProfilePicture":
            return asset.get("ownerRole") == "provider" and caller.role == "customer"
        if asset.get("purpose") == "customerProfilePicture":
            return (
                asset.get("ownerRole") == "customer"
                and caller.role == "provider"
                and (caller.account_id, asset.get("ownerAccountId")) in self.allowed_profile_pairs
            )
        if asset.get("purpose") in {"bookingClarificationRequest", "bookingClarificationResponse"}:
            return (caller.account_id, asset.get("bookingId")) in self.allowed_bookings
        return False

    def is_booking_participant(self, caller, booking_id, purpose):
        return (caller.account_id, booking_id) in self.allowed_bookings

    def begin_delete(self, caller, media_asset_id, *, now):
        asset = self.assets.get(media_asset_id)
        if not asset or asset["ownerAccountId"] != caller.account_id:
            return None
        if media_asset_id in self.in_use:
            from alkhedma_backend.application.media import MediaConflict

            raise MediaConflict("MEDIA_ASSET_IN_USE")
        asset["status"] = "deleting"
        return dict(asset)

    def finish_delete(self, media_asset_id):
        if self.fail_delete_cleanup:
            raise RuntimeError("cleanup failed")
        self.assets.pop(media_asset_id, None)

class StorageStub:
    bucket = "private-test"

    def __init__(self):
        self.content = make_png()
        self.object_types = {}
        self.uploads = []
        self.deleted = []
        self.download_ttl_seconds = 12
        self.upload_expires_at = NOW + timedelta(hours=2)

    def object_path(self, media_asset_id, content_type):
        suffix = {"image/jpeg": "jpg", "image/png": "png", "image/webp": "webp"}[content_type]
        return f"opaque/{media_asset_id}.{suffix}"

    def create_upload_session(self, object_path, *, content_type):
        self.uploads.append((object_path, content_type))
        self.object_types[object_path] = content_type
        return {
            "uploadUrl": f"https://storage.example.test/signed-upload?token=redacted-test-token&session={len(self.uploads)}",
            "expiresAt": self.upload_expires_at,
            "requiredHeaders": {"content-type": content_type},
        }

    def get_object_info(self, object_path):
        return {"sizeBytes": len(self.content), "contentType": self.object_types[object_path]}

    def download_object(self, object_path, max_bytes):
        return self.content[:max_bytes + 1]

    def create_download_url(self, object_path):
        return {
            "downloadUrl": "https://storage.example.test/signed-download?token=redacted-test-token",
            "expiresAt": NOW + timedelta(seconds=self.download_ttl_seconds),
        }

    def delete_object(self, object_path):
        self.deleted.append(object_path)


def make_png() -> bytes:
    output = BytesIO()
    Image.new("RGB", (4, 4), (24, 80, 140)).save(output, format="PNG")
    return output.getvalue()


def build_app(clock=None):
    repository = MediaRepositoryStub()
    storage = StorageStub()
    service = MediaService(repository, storage, clock=clock or (lambda: NOW))

    class TestConfig:
        TESTING = True
        LOG_LEVEL = "CRITICAL"
        IDENTITY_ACCESS_SERVICE = IdentityStub()
        ACCOUNT_PROFILE_SERVICE = object()
        BOOKING_SERVICE = object()
        CHAT_SERVICE = object()
        PROVIDER_MANAGEMENT_SERVICE = object()
        DISCOVERY_SERVICE = object()
        NOTIFICATION_SERVICE = object()
        REVIEWS_SERVICE = object()
        MEDIA_SERVICE = service
        MEDIA_REPOSITORY = repository

    return create_app(TestConfig), repository, storage


def _headers(token="customer-token", key=UPLOAD_KEY):
    values = {"Authorization": f"Bearer {token}"}
    if key is not None:
        values["Idempotency-Key"] = key
    return values


def _contract():
    path = Path(__file__).resolve().parents[2] / "docs" / "api" / "openapi.json"
    return json.loads(path.read_text(encoding="utf-8"))


def test_upload_session_is_authenticated_validated_idempotent_and_matches_openapi(caplog):
    app, repository, storage = build_app()
    body = {"purpose": "bookingRequest", "contentType": "image/png", "sizeBytes": len(storage.content)}
    response = app.test_client().post("/api/v1/media/upload-sessions", json=body, headers=_headers())

    assert response.status_code == 201
    assert response.headers["Cache-Control"] == "no-store"
    result = response.get_json()
    schema = _contract()["components"]["schemas"]["MediaUploadSession"]
    Draft202012Validator(schema, format_checker=FormatChecker()).validate(result["data"])
    Draft202012Validator(_contract()["components"]["schemas"]["ResponseMeta"], format_checker=FormatChecker()).validate(result["meta"])
    asset = repository.assets[result["data"]["mediaAssetId"]]
    assert asset["status"] == "pending"
    assert asset["ownerAccountId"] == "customer-1"
    assert asset["storageBucket"] == "private-test"
    assert result["data"]["requiredHeaders"] == {"content-type": "image/png"}
    assert "redacted-test-token" not in caplog.text

    replay = app.test_client().post("/api/v1/media/upload-sessions", json=body, headers=_headers())
    assert replay.status_code == 201
    assert replay.get_json()["data"] == result["data"]
    mismatch = app.test_client().post(
        "/api/v1/media/upload-sessions",
        json={**body, "contentType": "image/jpeg"},
        headers=_headers(),
    )
    assert mismatch.status_code == 409
    assert mismatch.get_json()["error"]["code"] == "IDEMPOTENCY_KEY_REUSED"
    assert len(storage.uploads) == 1


def test_upload_session_replay_after_url_expiry_returns_original_expired_result():
    now = [NOW]
    app, _, storage = build_app(clock=lambda: now[0])
    client = app.test_client()
    body = {"purpose": "bookingRequest", "contentType": "image/png", "sizeBytes": 70}
    first = client.post("/api/v1/media/upload-sessions", json=body, headers=_headers()).get_json()["data"]

    now[0] = NOW + timedelta(hours=2, seconds=1)
    replay = client.post("/api/v1/media/upload-sessions", json=body, headers=_headers())
    assert replay.status_code == 201
    assert replay.get_json()["data"] == first
    assert replay.get_json()["data"]["expiresAt"] < now[0].isoformat().replace("+00:00", "Z")
    assert len(storage.uploads) == 1

    storage.upload_expires_at = now[0] + timedelta(hours=2)
    fresh = client.post(
        "/api/v1/media/upload-sessions", json=body,
        headers=_headers(key="a49d4e52-a2d7-4f2a-9efc-81d4f0256a0d"),
    )
    assert fresh.status_code == 201
    fresh_data = fresh.get_json()["data"]
    assert fresh_data["mediaAssetId"] != first["mediaAssetId"]
    assert fresh_data["expiresAt"] > now[0].isoformat().replace("+00:00", "Z")
    assert len(storage.uploads) == 2


def test_profile_picture_upload_purpose_is_restricted_to_matching_role():
    app, repository, _ = build_app()
    client = app.test_client()
    base = {"contentType": "image/png", "sizeBytes": 70}
    provider_upload = client.post(
        "/api/v1/media/upload-sessions",
        json={**base, "purpose": "providerProfilePicture"},
        headers=_headers("provider-token", "40000000-0000-4000-8000-000000000011"),
    )
    customer_upload = client.post(
        "/api/v1/media/upload-sessions",
        json={**base, "purpose": "customerProfilePicture"},
        headers=_headers("customer-token", "40000000-0000-4000-8000-000000000012"),
    )
    wrong_provider_role = client.post(
        "/api/v1/media/upload-sessions",
        json={**base, "purpose": "customerProfilePicture"},
        headers=_headers("provider-token", "40000000-0000-4000-8000-000000000013"),
    )
    wrong_customer_role = client.post(
        "/api/v1/media/upload-sessions",
        json={**base, "purpose": "providerProfilePicture"},
        headers=_headers("customer-token", "40000000-0000-4000-8000-000000000014"),
    )

    assert provider_upload.status_code == 201
    assert customer_upload.status_code == 201
    assert wrong_provider_role.status_code == 403
    assert wrong_customer_role.status_code == 403
    assert {asset["purpose"] for asset in repository.assets.values()} == {
        "providerProfilePicture", "customerProfilePicture"
    }


def test_openapi_documents_role_scoped_profile_pictures_and_non_oracular_downloads():
    contract = _contract()
    upload_schema = contract["components"]["schemas"]["MediaUploadCreate"]
    assert {
        "providerProfilePicture", "customerProfilePicture"
    } <= set(upload_schema["properties"]["purpose"]["enum"])
    assert "providerProfilePicture requires a Provider account" in upload_schema["description"]
    assert "customerProfilePicture requires a Customer account" in upload_schema["description"]

    download_operation = contract["paths"]["/media/{mediaAssetId}/download-url"]["get"]
    assert "404" in download_operation["responses"]
    assert "403" not in download_operation["responses"]
    assert "inaccessible MediaAssets" in download_operation["description"]


def test_upload_requires_valid_identity_key_and_allowed_actor_context():
    app, repository, _ = build_app()
    client = app.test_client()
    url = "/api/v1/media/upload-sessions"
    body = {"purpose": "bookingRequest", "contentType": "image/png", "sizeBytes": 70}

    assert client.post(url, json=body).status_code == 401
    assert client.post(url, json=body, headers=_headers("bad-token")).status_code == 401
    assert client.post(url, json=body, headers=_headers(key="bad-key")).status_code == 400
    assert client.post(url, json={**body, "extra": True}, headers=_headers()).status_code == 422
    assert client.post(url, json={**body, "contentType": "image/gif"}, headers=_headers()).status_code == 422
    assert client.post(url, json={**body, "sizeBytes": True}, headers=_headers()).status_code == 422
    assert client.post(url, json={**body, "sizeBytes": 5 * 1024 * 1024 + 1}, headers=_headers()).status_code == 422

    provider = client.post(url, json=body, headers=_headers("provider-token", "40000000-0000-4000-8000-000000000001"))
    assert provider.status_code == 403
    assert not repository.assets


def test_clarification_upload_requires_matching_booking_and_role():
    app, repository, _ = build_app()
    client = app.test_client()
    url = "/api/v1/media/upload-sessions"
    body = {
        "purpose": "bookingClarificationRequest",
        "contentType": "image/png",
        "sizeBytes": 70,
        "bookingId": "booking-1",
    }
    provider = client.post(url, json=body, headers=_headers("provider-token", "50000000-0000-4000-8000-000000000001"))
    assert provider.status_code == 201
    assert repository.assets[provider.get_json()["data"]["mediaAssetId"]]["bookingId"] == "booking-1"

    wrong_role = client.post(url, json=body, headers=_headers("customer-token", "50000000-0000-4000-8000-000000000002"))
    assert wrong_role.status_code == 403
    missing_booking = client.post(
        url,
        json={"purpose": "bookingClarificationResponse", "contentType": "image/png", "sizeBytes": 70},
        headers=_headers("customer-token", "50000000-0000-4000-8000-000000000003"),
    )
    assert missing_booking.status_code == 422


def test_completion_rejects_missing_or_inconsistent_stored_object_and_accepts_valid_image():
    app, repository, storage = build_app()
    client = app.test_client()
    body = {"purpose": "bookingRequest", "contentType": "image/png", "sizeBytes": len(storage.content)}
    created = client.post("/api/v1/media/upload-sessions", json=body, headers=_headers()).get_json()["data"]
    media_id = created["mediaAssetId"]
    complete_url = f"/api/v1/media/{media_id}/complete"

    wrong_purpose = client.post(
        complete_url,
        json={"purpose": "providerProfilePicture"},
        headers=_headers(key=COMPLETE_KEY),
    )
    assert wrong_purpose.status_code == 422

    storage.object_types[repository.assets[media_id]["storagePath"]] = "image/jpeg"
    mismatch = client.post(
        complete_url,
        json={"purpose": "bookingRequest"},
        headers=_headers(key=COMPLETE_KEY),
    )
    assert mismatch.status_code == 422
    assert repository.assets[media_id]["status"] == "pending"

    storage.object_types[repository.assets[media_id]["storagePath"]] = "image/png"
    completed = client.post(
        complete_url,
        json={"purpose": "bookingRequest"},
        headers=_headers(key=COMPLETE_KEY),
    )
    assert completed.status_code == 200
    Draft202012Validator(_contract()["components"]["schemas"]["MediaAsset"]).validate(completed.get_json()["data"])
    assert completed.get_json()["data"]["status"] == "ready"


def test_completion_rejects_malformed_and_oversize_objects_and_owner_mismatch():
    app, repository, storage = build_app()
    client = app.test_client()
    body = {"purpose": "bookingRequest", "contentType": "image/png", "sizeBytes": len(storage.content)}
    created = client.post("/api/v1/media/upload-sessions", json=body, headers=_headers()).get_json()["data"]
    media_id = created["mediaAssetId"]
    path = repository.assets[media_id]["storagePath"]

    storage.content = b"not-an-image"
    storage.object_types[path] = "image/png"
    malformed = client.post(
        f"/api/v1/media/{media_id}/complete", json={"purpose": "bookingRequest"},
        headers=_headers(key=COMPLETE_KEY),
    )
    assert malformed.status_code == 422

    storage.content = b"x" * (5 * 1024 * 1024 + 1)
    oversize = client.post(
        f"/api/v1/media/{media_id}/complete", json={"purpose": "bookingRequest"},
        headers=_headers(key="f8bdb74e-f43d-41a1-b55d-532c22e5d315"),
    )
    assert oversize.status_code == 422

    wrong_owner = client.post(
        f"/api/v1/media/{media_id}/complete", json={"purpose": "bookingRequest"},
        headers=_headers("other-token", "f8bdb74e-f43d-41a1-b55d-532c22e5d316"),
    )
    assert wrong_owner.status_code == 404


def test_download_requires_ready_asset_and_eligible_owner_or_participant_and_returns_expiry():
    app, repository, storage = build_app()
    client = app.test_client()
    created = client.post(
        "/api/v1/media/upload-sessions",
        json={"purpose": "providerProfilePicture", "contentType": "image/png", "sizeBytes": len(storage.content)},
        headers=_headers("provider-token"),
    ).get_json()["data"]
    media_id = created["mediaAssetId"]
    path = repository.assets[media_id]["storagePath"]
    repository.assets[media_id]["ownerRole"] = "provider"
    assert client.get(f"/api/v1/media/{media_id}/download-url", headers=_headers()).status_code == 404

    repository.assets[media_id]["status"] = "ready"
    allowed = client.get(f"/api/v1/media/{media_id}/download-url", headers=_headers())
    assert allowed.status_code == 200
    data = allowed.get_json()["data"]
    assert data["expiresAt"] == "2026-12-16T10:00:12Z"
    assert data["downloadUrl"].startswith("https://storage.example.test/")

    customer_picture = client.post(
        "/api/v1/media/upload-sessions",
        json={"purpose": "customerProfilePicture", "contentType": "image/png", "sizeBytes": len(storage.content)},
        headers=_headers("customer-token", "70000000-0000-4000-8000-000000000002"),
    ).get_json()["data"]["mediaAssetId"]
    repository.assets[customer_picture]["ownerRole"] = "customer"
    repository.assets[customer_picture]["status"] = "ready"
    provider_can_read_customer_picture = client.get(
        f"/api/v1/media/{customer_picture}/download-url", headers=_headers("provider-token")
    )
    customer_cannot_read_other_customer_picture = client.get(
        f"/api/v1/media/{customer_picture}/download-url", headers=_headers("other-token")
    )
    assert provider_can_read_customer_picture.status_code == 200
    assert customer_cannot_read_other_customer_picture.status_code == 404

    request_key = "70000000-0000-4000-8000-000000000001"
    customer_body = {
        "purpose": "bookingClarificationResponse",
        "contentType": "image/png",
        "sizeBytes": len(storage.content),
        "bookingId": "booking-1",
    }
    clarification = client.post(
        "/api/v1/media/upload-sessions", json=customer_body,
        headers=_headers("customer-token", request_key),
    ).get_json()["data"]["mediaAssetId"]
    repository.assets[clarification]["status"] = "ready"
    participant = client.get(f"/api/v1/media/{clarification}/download-url", headers=_headers("provider-token"))
    assert participant.status_code == 200
    denied = client.get(f"/api/v1/media/{clarification}/download-url", headers=_headers("other-token"))
    missing = client.get("/api/v1/media/missing-media-asset/download-url", headers=_headers("other-token"))
    assert denied.status_code == missing.status_code == 404
    assert denied.get_json()["error"] == missing.get_json()["error"]
    assert path


def test_delete_is_owner_only_checks_reference_and_retries_after_storage_failure():
    app, repository, storage = build_app()
    client = app.test_client()
    created = client.post(
        "/api/v1/media/upload-sessions",
        json={"purpose": "providerProfilePicture", "contentType": "image/png", "sizeBytes": len(storage.content)},
        headers=_headers("provider-token"),
    ).get_json()["data"]
    media_id = created["mediaAssetId"]
    path = repository.assets[media_id]["storagePath"]
    repository.assets[media_id]["status"] = "ready"
    repository.in_use.add(media_id)
    owner_headers = _headers("provider-token")
    assert client.delete(f"/api/v1/media/{media_id}", headers=owner_headers).status_code == 409
    repository.in_use.clear()

    denied = client.delete(f"/api/v1/media/{media_id}", headers=_headers("other-token"))
    assert denied.status_code == 404

    storage.delete_object = lambda _: (_ for _ in ()).throw(RuntimeError("provider failure"))
    failed = client.delete(f"/api/v1/media/{media_id}", headers=owner_headers)
    assert failed.status_code == 503
    assert repository.assets[media_id]["status"] == "deleting"

    storage.delete_object = lambda value: storage.deleted.append(value)
    deleted = client.delete(f"/api/v1/media/{media_id}", headers=owner_headers)
    assert deleted.status_code == 200
    assert deleted.get_json()["data"] == {"accepted": True}
    assert storage.deleted[-1] == path
    assert media_id not in repository.assets
