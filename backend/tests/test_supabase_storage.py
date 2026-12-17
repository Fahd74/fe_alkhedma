"""Supabase Storage REST adapter tests without external credentials or network."""

from datetime import datetime, timezone
import base64
import json
from urllib.error import HTTPError
from urllib.parse import parse_qs, urlsplit

import pytest

from alkhedma_backend.infrastructure.supabase_storage import (
    SupabaseStorage,
    SupabaseStorageError,
    SupabaseStorageNotFound,
)


NOW = datetime(2026, 12, 16, 10, 0, tzinfo=timezone.utc)


class ResponseStub:
    def __init__(self, body=b"", headers=None):
        self._body = body
        self.headers = headers or {}

    def __enter__(self):
        return self

    def __exit__(self, *_):
        return False

    def read(self, size=-1):
        if size is None or size < 0:
            return self._body
        return self._body[:size]


def _jwt(expiration):
    encode = lambda data: base64.urlsafe_b64encode(data).decode().rstrip("=")
    header = encode(b'{"alg":"HS256","typ":"JWT"}')
    payload = encode(json.dumps({"exp": expiration}).encode())
    return f"{header}.{payload}.not-a-real-signature"


class OpenerStub:
    def __init__(self, responses):
        self.responses = list(responses)
        self.requests = []

    def __call__(self, request, timeout):
        self.requests.append((request, timeout))
        value = self.responses.pop(0)
        if isinstance(value, Exception):
            raise value
        return value


def _adapter(opener):
    return SupabaseStorage(
        project_url="https://project.supabase.co",
        secret_key="sb_secret_test-key",
        bucket="private-media",
        object_prefix="service-media",
        download_ttl_seconds=12,
        opener=opener,
        clock=lambda: NOW,
    )


def _json(value):
    return ResponseStub(json.dumps(value).encode())


def test_object_path_is_opaque_and_signed_upload_expiry_comes_from_provider_token():
    expiration = int(NOW.timestamp()) + 7200
    token = _jwt(expiration)
    opener = OpenerStub([
        _json({
            "id": "private-media",
            "public": False,
            "file_size_limit": 5 * 1024 * 1024,
            "allowed_mime_types": ["image/jpeg", "image/png", "image/webp"],
        }),
        _json({"token": token, "url": "/storage/v1/object/upload/sign/private-media/service-media/asset.png?token=" + token}),
    ])
    storage = _adapter(opener)

    path = storage.object_path("opaque-asset-id", "image/png")
    session = storage.create_upload_session(path, content_type="image/png")

    assert path == "service-media/opaque-asset-id.png"
    assert session["expiresAt"] == datetime.fromtimestamp(expiration, timezone.utc)
    assert urlsplit(session["uploadUrl"]).hostname == "project.supabase.co"
    assert opener.requests[0][0].method == "GET"
    request = opener.requests[1][0]
    assert request.method == "POST"
    assert request.data is None
    assert request.get_header("Apikey") == "sb_secret_test-key"


def test_signed_upload_refuses_bucket_without_matching_file_size_and_mime_restrictions():
    opener = OpenerStub([_json({"public": False})])

    with pytest.raises(SupabaseStorageError, match="does not enforce approved upload limits"):
        _adapter(opener).create_upload_session(
            "service-media/asset.jpg", content_type="image/jpeg"
        )

    assert len(opener.requests) == 1


def test_signed_download_returns_actual_configured_duration_and_rejects_public_bucket():
    expiration = int(NOW.timestamp()) + 12
    token = _jwt(expiration)
    opener = OpenerStub([
        _json({"public": False}),
        _json({"signedURL": "/storage/v1/object/sign/private-media/service-media/asset.jpg?token=" + token}),
    ])
    result = _adapter(opener).create_download_url("service-media/asset.jpg")
    assert result["expiresAt"] == datetime.fromtimestamp(expiration, timezone.utc)
    assert result["downloadUrl"].startswith("https://project.supabase.co/")
    assert json.loads(opener.requests[1][0].data) == {"expiresIn": 12}

    public = _adapter(OpenerStub([_json({"public": True})]))
    with pytest.raises(SupabaseStorageError, match="not private"):
        public.create_download_url("service-media/asset.jpg")


def test_storage_head_metadata_and_private_object_download_are_bounded():
    opener = OpenerStub([
        _json({"public": False}),
        ResponseStub(b"", {"Content-Length": "123", "Content-Type": "image/png; charset=binary"}),
        _json({"public": False}),
        ResponseStub(b"image-bytes"),
    ])
    storage = _adapter(opener)
    info = storage.get_object_info("service-media/asset.png")
    data = storage.download_object("service-media/asset.png", 5)

    assert info == {"sizeBytes": 123, "contentType": "image/png"}
    assert data == b"image-"
    assert opener.requests[1][0].method == "HEAD"
    assert opener.requests[3][0].method == "GET"
    assert "/object/private-media/service-media/asset.png" in opener.requests[3][0].full_url


def test_signed_url_host_mismatch_and_provider_errors_are_sanitized():
    opener = OpenerStub([
        _json({"public": False}),
        _json({"signedURL": "https://attacker.example/private?token=secret"}),
    ])
    with pytest.raises(SupabaseStorageError, match="unexpected host") as error:
        _adapter(opener).create_download_url("service-media/asset.jpg")
    assert "secret" not in str(error.value)

    missing = _adapter(OpenerStub([HTTPError("https://project.supabase.co", 404, "not found", {}, None)]))
    with pytest.raises(SupabaseStorageNotFound):
        missing.get_object_info("service-media/missing.jpg")
