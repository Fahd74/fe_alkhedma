"""Private Supabase Storage REST adapter for server-mediated media access."""

from __future__ import annotations

import base64
from datetime import datetime, timedelta, timezone
import json
from pathlib import PurePosixPath
from urllib.error import HTTPError, URLError
from urllib.parse import quote, urlencode, urljoin, urlsplit
from urllib.request import Request, urlopen


MAX_MEDIA_SIZE_BYTES = 5 * 1024 * 1024
SUPPORTED_MEDIA_TYPES = {"image/jpeg", "image/png", "image/webp"}


class SupabaseStorageError(Exception):
    """Provider failure without response bodies, keys, or signed URLs."""


class SupabaseStorageNotFound(SupabaseStorageError, FileNotFoundError):
    pass


class SupabaseStorage:
    def __init__(
        self,
        *,
        project_url: str,
        secret_key: str,
        bucket: str,
        object_prefix: str,
        download_ttl_seconds: int,
        timeout_seconds: float = 15.0,
        opener=None,
        clock=None,
    ) -> None:
        parsed = urlsplit(project_url or "")
        if parsed.scheme != "https" or not parsed.netloc or parsed.path not in ("", "/"):
            raise ValueError("A valid HTTPS Supabase project URL is required")
        if not secret_key or not bucket or not object_prefix:
            raise ValueError("Supabase media storage configuration is incomplete")
        if isinstance(download_ttl_seconds, bool) or not isinstance(download_ttl_seconds, int) or download_ttl_seconds < 1:
            raise ValueError("A positive approved media download TTL is required")
        self._base_url = f"{parsed.scheme}://{parsed.netloc}"
        self._secret_key = secret_key
        self.bucket = bucket
        self._prefix = str(PurePosixPath(object_prefix)).strip("/")
        if not self._prefix or self._prefix == "." or ".." in PurePosixPath(self._prefix).parts:
            raise ValueError("A safe Supabase media object prefix is required")
        self._download_ttl = download_ttl_seconds
        self._timeout = timeout_seconds
        self._opener = opener or urlopen
        self._clock = clock or (lambda: datetime.now(timezone.utc))

    def object_path(self, media_asset_id: str, content_type: str) -> str:
        suffix = {
            "image/jpeg": ".jpg",
            "image/png": ".png",
            "image/webp": ".webp",
        }.get(content_type)
        if suffix is None:
            raise ValueError("Unsupported media type")
        return f"{self._prefix}/{media_asset_id}{suffix}"

    def create_upload_session(self, object_path: str, *, content_type: str) -> dict:
        self._assert_private_bucket(require_upload_limits=True)
        endpoint = self._object_url(object_path, action="upload/sign")
        response = self._json_request("POST", endpoint)
        token = response.get("token")
        raw_url = response.get("url") or response.get("signedURL") or response.get("signedUrl")
        if isinstance(raw_url, str) and raw_url:
            upload_url = self._trusted_signed_url(raw_url)
            if isinstance(token, str) and token and "token=" not in upload_url:
                delimiter = "&" if "?" in upload_url else "?"
                upload_url += delimiter + urlencode({"token": token})
        elif isinstance(token, str) and token:
            upload_url = endpoint + "?" + urlencode({"token": token})
        else:
            raise SupabaseStorageError("Supabase did not return a signed upload URL")
        expires_at = self._signed_token_expiry(upload_url)
        return {
            "uploadUrl": upload_url,
            "expiresAt": expires_at,
            "requiredHeaders": {"content-type": content_type},
        }

    def create_download_url(self, object_path: str) -> dict:
        self._assert_private_bucket()
        now = _utc(self._clock())
        endpoint = self._object_url(object_path, action="sign")
        response = self._json_request(
            "POST", endpoint, body={"expiresIn": self._download_ttl}
        )
        raw_url = response.get("signedURL") or response.get("signedUrl") or response.get("url")
        if not isinstance(raw_url, str) or not raw_url:
            raise SupabaseStorageError("Supabase did not return a signed download URL")
        download_url = self._trusted_signed_url(raw_url)
        expires_at = self._signed_token_expiry(download_url)
        if expires_at <= now or expires_at > now + timedelta(seconds=self._download_ttl + 5):
            raise SupabaseStorageError("Supabase signed URL expiry does not match the configured lifetime")
        return {
            "downloadUrl": download_url,
            "expiresAt": expires_at,
        }

    def get_object_info(self, object_path: str) -> dict:
        self._assert_private_bucket()
        endpoint = self._object_url(object_path, action="info")
        _, headers = self._request("HEAD", endpoint)
        try:
            size = int(headers.get("Content-Length", ""))
        except (TypeError, ValueError):
            raise SupabaseStorageError("Supabase object size metadata is unavailable") from None
        content_type = headers.get("Content-Type", "").split(";", 1)[0].strip().lower()
        return {"sizeBytes": size, "contentType": content_type}

    def download_object(self, object_path: str, max_bytes: int) -> bytes:
        self._assert_private_bucket()
        endpoint = self._object_url(object_path)
        body, _ = self._request("GET", endpoint, max_bytes=max_bytes + 1)
        return body

    def delete_object(self, object_path: str) -> None:
        self._assert_private_bucket()
        endpoint = f"{self._base_url}/storage/v1/object/{quote(self.bucket, safe='')}"
        try:
            self._request("DELETE", endpoint, body={"prefixes": [object_path]})
        except SupabaseStorageNotFound:
            return

    def _assert_private_bucket(self, *, require_upload_limits: bool = False) -> None:
        endpoint = f"{self._base_url}/storage/v1/bucket/{quote(self.bucket, safe='')}"
        bucket = self._json_request("GET", endpoint)
        if bucket.get("public") is not False:
            raise SupabaseStorageError("The configured Supabase media bucket is not private")
        if require_upload_limits:
            size_limit = bucket.get("file_size_limit")
            allowed_types = bucket.get("allowed_mime_types")
            if (
                isinstance(size_limit, bool)
                or not isinstance(size_limit, int)
                or size_limit != MAX_MEDIA_SIZE_BYTES
                or not isinstance(allowed_types, list)
                or set(allowed_types) != SUPPORTED_MEDIA_TYPES
            ):
                raise SupabaseStorageError(
                    "The configured Supabase media bucket does not enforce approved upload limits"
                )

    def _object_url(self, object_path: str, *, action: str | None = None) -> str:
        parts = PurePosixPath(object_path).parts
        if not parts or ".." in parts or object_path.startswith("/"):
            raise ValueError("Invalid internal media object path")
        encoded = quote(object_path, safe="/")
        encoded_bucket = quote(self.bucket, safe="")
        suffix = f"/{action}" if action else ""
        if action == "upload/sign":
            return f"{self._base_url}/storage/v1/object/upload/sign/{encoded_bucket}/{encoded}"
        return f"{self._base_url}/storage/v1/object{suffix}/{encoded_bucket}/{encoded}"

    def _trusted_signed_url(self, value: str) -> str:
        if value.startswith("https://"):
            result = value
        elif value.startswith("/storage/v1/"):
            result = self._base_url + value
        elif value.startswith("/object/"):
            result = self._base_url + "/storage/v1" + value
        else:
            result = urljoin(self._base_url + "/", value.lstrip("/"))
        parsed = urlsplit(result)
        if parsed.scheme != "https" or parsed.netloc != urlsplit(self._base_url).netloc:
            raise SupabaseStorageError("Supabase returned a signed URL on an unexpected host")
        return result

    def _signed_token_expiry(self, url: str) -> datetime:
        from urllib.parse import parse_qs

        tokens = parse_qs(urlsplit(url).query).get("token", [])
        if not tokens:
            raise SupabaseStorageError("Supabase signed token has no expiry claim")
        pieces = tokens[-1].split(".")
        if len(pieces) != 3:
            raise SupabaseStorageError("Supabase signed token expiry is invalid")
        try:
            payload = json.loads(_b64url_decode(pieces[1]))
            expiration = payload.get("exp")
            if isinstance(expiration, bool) or not isinstance(expiration, (int, float)):
                raise ValueError
            return datetime.fromtimestamp(expiration, tz=timezone.utc)
        except (ValueError, TypeError, json.JSONDecodeError, OverflowError):
            raise SupabaseStorageError("Supabase signed token expiry is invalid") from None

    def _json_request(self, method: str, url: str, *, body: dict | None = None) -> dict:
        raw, _ = self._request(method, url, body=body)
        try:
            result = json.loads(raw.decode("utf-8")) if raw else {}
        except (UnicodeDecodeError, json.JSONDecodeError):
            raise SupabaseStorageError("Supabase returned an invalid response") from None
        if not isinstance(result, dict):
            raise SupabaseStorageError("Supabase returned an invalid response")
        return result

    def _request(
        self,
        method: str,
        url: str,
        *,
        body: dict | None = None,
        max_bytes: int | None = None,
    ) -> tuple[bytes, dict]:
        headers = {
            "apikey": self._secret_key,
            "Authorization": f"Bearer {self._secret_key}",
            "Accept": "application/json",
        }
        encoded_body = None
        if body is not None:
            headers["Content-Type"] = "application/json"
            encoded_body = json.dumps(body, separators=(",", ":")).encode("utf-8")
        request = Request(url, data=encoded_body, headers=headers, method=method)
        try:
            with self._opener(request, timeout=self._timeout) as response:
                content = response.read(max_bytes) if max_bytes is not None else response.read()
                return content, dict(response.headers.items())
        except HTTPError as exc:
            if exc.code == 404:
                raise SupabaseStorageNotFound("Supabase object or bucket was not found") from None
            raise SupabaseStorageError(f"Supabase Storage request failed with HTTP {exc.code}") from None
        except (URLError, TimeoutError, OSError):
            raise SupabaseStorageError("Supabase Storage request failed") from None


def _b64url_decode(value: str) -> bytes:
    return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))


def _utc(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Supabase timestamps must include a timezone")
    return value.astimezone(timezone.utc)
