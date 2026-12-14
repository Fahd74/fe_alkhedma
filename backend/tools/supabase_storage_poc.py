"""Run a safe, live Supabase Storage private-bucket PoC.

Required environment (or backend/.env):
  SUPABASE_URL
  SUPABASE_PUBLISHABLE_KEY
  SUPABASE_POC_OWNER_JWT
  SUPABASE_POC_OTHER_JWT
  SUPABASE_POC_BUCKET
  SUPABASE_POC_FILE

The script uses two Supabase Auth users, stores a uniquely named test object,
and prints metadata only. It never prints tokens, keys, signed URLs, or file data.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import sys
import time
import uuid
from pathlib import Path
from typing import Any, Dict, Mapping, Optional, Tuple
from urllib.error import HTTPError, URLError
from urllib.parse import quote, urlencode, urljoin, urlsplit
from urllib.request import Request, urlopen

MAX_SOURCE_BYTES = 5 * 1024 * 1024
SIGNED_DOWNLOAD_TTL_SECONDS = 12
REQUEST_TIMEOUT_SECONDS = 20
LOCAL_ENV_FILE = Path(__file__).resolve().parents[1] / ".env"
ALLOWED_MIME_TYPES = {
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".png": "image/png",
    ".webp": "image/webp",
}


class PocError(Exception):
    """A safe, user-displayable PoC failure without provider response content."""

    def __init__(self, message: str, *, cleanup_status: Optional[str] = None) -> None:
        super().__init__(message)
        self.cleanup_status = cleanup_status


def _read_local_env(path: Path = LOCAL_ENV_FILE) -> Dict[str, str]:
    values: Dict[str, str] = {}
    if not path.is_file():
        return values
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip().strip("\"'")
    return values


def _configuration(environment: Mapping[str, str], local: Mapping[str, str]) -> Dict[str, str]:
    names = (
        "SUPABASE_URL",
        "SUPABASE_PUBLISHABLE_KEY",
        "SUPABASE_POC_OWNER_JWT",
        "SUPABASE_POC_OTHER_JWT",
        "SUPABASE_POC_BUCKET",
        "SUPABASE_POC_FILE",
    )
    missing = [name for name in names if not (environment.get(name) or local.get(name) or "").strip()]
    if missing:
        raise PocError("missing_configuration: " + ",".join(missing))
    config = {name: (environment.get(name) or local.get(name) or "").strip() for name in names}
    parsed = urlsplit(config["SUPABASE_URL"])
    if parsed.scheme != "https" or not parsed.netloc or parsed.path not in ("", "/"):
        raise PocError("invalid_supabase_url")
    if not re.fullmatch(r"[a-z0-9][a-z0-9_-]{0,61}[a-z0-9]", config["SUPABASE_POC_BUCKET"]):
        raise PocError("invalid_bucket_id")
    return config


def _jwt_subject(token: str) -> str:
    """Read `sub` for path construction only; Supabase validates the JWT."""
    try:
        import base64

        payload = token.split(".")[1]
        decoded = base64.urlsafe_b64decode(payload + "=" * (-len(payload) % 4))
        subject = json.loads(decoded.decode("utf-8")).get("sub")
    except (IndexError, ValueError, UnicodeDecodeError, json.JSONDecodeError):
        raise PocError("invalid_test_user_token_format")
    if not isinstance(subject, str) or not subject or "/" in subject:
        raise PocError("invalid_test_user_identity")
    return subject


def _validate_file(file_path: Path) -> Tuple[bytes, str, str]:
    if not file_path.is_file():
        raise PocError("test_file_not_found")
    data = file_path.read_bytes()
    if not data:
        raise PocError("test_file_empty")
    if len(data) > MAX_SOURCE_BYTES:
        raise PocError("test_file_exceeds_5_mib")
    extension = file_path.suffix.lower()
    mime_type = ALLOWED_MIME_TYPES.get(extension)
    if mime_type is None:
        raise PocError("unsupported_file_extension")
    is_valid = (
        (mime_type == "image/jpeg" and data.startswith(b"\xff\xd8\xff"))
        or (mime_type == "image/png" and data.startswith(b"\x89PNG\r\n\x1a\n"))
        or (mime_type == "image/webp" and len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP")
    )
    if not is_valid:
        raise PocError("file_extension_content_mismatch_or_invalid_image")
    return data, mime_type, hashlib.sha256(data).hexdigest()


def _request(
    method: str,
    url: str,
    *,
    api_key: Optional[str] = None,
    bearer: Optional[str] = None,
    body: Optional[Mapping[str, Any]] = None,
    data: Optional[bytes] = None,
    content_type: Optional[str] = None,
) -> Tuple[int, bytes, Mapping[str, str]]:
    headers = {"Accept": "application/json"}
    if api_key:
        headers["apikey"] = api_key
    if bearer:
        headers["Authorization"] = "Bearer " + bearer
    if body is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(body).encode("utf-8")
    elif content_type:
        headers["Content-Type"] = content_type
    request = Request(url, data=data, headers=headers, method=method)
    try:
        with urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            return response.status, response.read(), dict(response.headers.items())
    except HTTPError as error:
        return error.code, error.read(), dict(error.headers.items())
    except (URLError, TimeoutError, OSError, ValueError):
        raise PocError("storage_request_failed_or_timed_out")


def _json_response(raw: bytes) -> Mapping[str, Any]:
    try:
        parsed = json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        raise PocError("invalid_storage_response")
    if not isinstance(parsed, dict):
        raise PocError("invalid_storage_response")
    return parsed


def _storage_path(bucket: str, object_path: str) -> str:
    return "/storage/v1/object/" + quote(bucket, safe="") + "/" + quote(object_path, safe="/")


def _signed_url(base_url: str, value: Any) -> str:
    if not isinstance(value, str) or not value:
        raise PocError("missing_signed_url")
    if value.startswith("https://"):
        result = value
    elif value.startswith("/storage/v1/"):
        result = base_url.rstrip("/") + value
    elif value.startswith("/object/"):
        result = base_url.rstrip("/") + "/storage/v1" + value
    else:
        result = urljoin(base_url.rstrip("/") + "/", value.lstrip("/"))
    base, signed = urlsplit(base_url), urlsplit(result)
    if signed.scheme != "https" or signed.netloc != base.netloc:
        raise PocError("signed_url_host_mismatch")
    return result


def _assert_denied(status: int, operation: str) -> None:
    if status not in (400, 401, 403, 404):
        suffix = "unexpectedly_allowed" if 200 <= status < 300 else f"unexpected_http_{status}"
        raise PocError(operation + "_" + suffix)


def _delete_object(
    base_url: str,
    bucket: str,
    object_path: str,
    *,
    api_key: str,
    owner_jwt: str,
) -> str:
    endpoint = base_url.rstrip("/") + "/storage/v1/object/" + quote(bucket, safe="")
    try:
        status, _, _ = _request(
            "DELETE",
            endpoint,
            api_key=api_key,
            bearer=owner_jwt,
            body={"prefixes": [object_path]},
        )
    except PocError:
        return "failed_request"
    if status in (200, 204):
        return "passed"
    if status == 404:
        return "already_absent"
    return f"failed_http_{status}"


def _run_poc_checks(
    config: Mapping[str, str],
    *,
    sleep,
    cleanup_state: Dict[str, Any],
) -> Dict[str, Any]:
    file_path = Path(config["SUPABASE_POC_FILE"]).expanduser()
    data, mime_type, checksum = _validate_file(file_path)
    base_url = config["SUPABASE_URL"].rstrip("/")
    api_key = config["SUPABASE_PUBLISHABLE_KEY"]
    owner_jwt = config["SUPABASE_POC_OWNER_JWT"]
    other_jwt = config["SUPABASE_POC_OTHER_JWT"]
    bucket = config["SUPABASE_POC_BUCKET"]
    owner_id, other_id = _jwt_subject(owner_jwt), _jwt_subject(other_jwt)
    if owner_id == other_id:
        raise PocError("test_users_must_be_different")

    object_path = f"{owner_id}/poc/{uuid.uuid4()}{file_path.suffix.lower()}"
    cleanup_state.update(
        {
            "base_url": base_url,
            "bucket": bucket,
            "object_path": object_path,
            "api_key": api_key,
            "owner_jwt": owner_jwt,
            "required": False,
        }
    )
    encoded_path = quote(object_path, safe="/")
    upload_endpoint = base_url + _storage_path(bucket, object_path).replace(
        "/storage/v1/object/", "/storage/v1/object/upload/sign/", 1
    )
    upload_status, upload_body, _ = _request(
        "POST", upload_endpoint, api_key=api_key, bearer=owner_jwt
    )
    if not 200 <= upload_status < 300:
        raise PocError(f"signed_upload_url_creation_failed_http_{upload_status}")
    upload_response = _json_response(upload_body)
    upload_token = upload_response.get("token")
    upload_url_value = upload_response.get("url") or upload_response.get("signedURL")
    if isinstance(upload_url_value, str) and upload_url_value:
        upload_url = _signed_url(base_url, upload_url_value)
        if upload_token and "token=" not in upload_url:
            delimiter = "&" if "?" in upload_url else "?"
            upload_url += delimiter + urlencode({"token": upload_token})
    elif isinstance(upload_token, str) and upload_token:
        upload_url = base_url + _storage_path(bucket, object_path).replace(
            "/storage/v1/object/", "/storage/v1/object/upload/sign/", 1
        ) + "?" + urlencode({"token": upload_token})
    else:
        raise PocError("signed_upload_token_missing")

    # The PUT can succeed remotely even if the client times out, so cleanup
    # starts before the request and targets only this freshly generated path.
    cleanup_state["required"] = True
    uploaded_status, _, upload_headers = _request(
        "PUT", upload_url, data=data, content_type=mime_type
    )
    if not 200 <= uploaded_status < 300:
        raise PocError(f"signed_upload_failed_http_{uploaded_status}")

    alien_path = f"{owner_id}/poc-denied/{uuid.uuid4()}{file_path.suffix.lower()}"
    alien_status, _, _ = _request(
        "POST",
        base_url + _storage_path(bucket, alien_path).replace(
            "/storage/v1/object/", "/storage/v1/object/upload/sign/", 1
        ),
        api_key=api_key,
        bearer=other_jwt,
    )
    _assert_denied(alien_status, "other_user_signed_upload_creation")

    private_read_url = base_url + "/storage/v1/object/authenticated/" + quote(bucket, safe="") + "/" + encoded_path
    anonymous_status, _, _ = _request("GET", private_read_url, api_key=api_key)
    _assert_denied(anonymous_status, "anonymous_private_download")
    other_user_status, _, _ = _request(
        "GET", private_read_url, api_key=api_key, bearer=other_jwt
    )
    _assert_denied(other_user_status, "other_user_private_download")

    sign_endpoint = base_url + _storage_path(bucket, object_path).replace(
        "/storage/v1/object/", "/storage/v1/object/sign/", 1
    )
    sign_status, sign_body, _ = _request(
        "POST",
        sign_endpoint,
        api_key=api_key,
        bearer=owner_jwt,
        body={"expiresIn": SIGNED_DOWNLOAD_TTL_SECONDS},
    )
    if not 200 <= sign_status < 300:
        raise PocError(f"signed_download_url_creation_failed_http_{sign_status}")
    sign_response = _json_response(sign_body)
    download_url = _signed_url(base_url, sign_response.get("signedURL") or sign_response.get("signedUrl") or sign_response.get("url"))
    download_status, downloaded, download_headers = _request("GET", download_url)
    if not 200 <= download_status < 300:
        raise PocError(f"signed_download_failed_http_{download_status}")
    if hashlib.sha256(downloaded).hexdigest() != checksum:
        raise PocError("download_checksum_mismatch")
    downloaded_mime_type = download_headers.get("Content-Type", "").split(";", 1)[0].strip().lower()
    if downloaded_mime_type and downloaded_mime_type != mime_type:
        raise PocError("download_content_type_mismatch")
    downloaded_length = download_headers.get("Content-Length")
    if downloaded_length and downloaded_length.isdigit() and int(downloaded_length) != len(data):
        raise PocError("download_content_length_mismatch")

    sleep(SIGNED_DOWNLOAD_TTL_SECONDS + 2)
    expired_status, _, _ = _request("GET", download_url)
    _assert_denied(expired_status, "signed_download_expiry")

    return {
        "outcome": "passed",
        "bucket_private_access": "passed",
        "upload": "passed",
        "download_checksum": "passed",
        "anonymous_download_denied": "passed",
        "other_user_download_denied": "passed",
        "other_user_upload_session_denied": "passed",
        "signed_download_expiry": "passed",
        "file": {
            "extension": file_path.suffix.lower(),
            "content_type": mime_type,
            "size_bytes": len(data),
            "sha256": checksum,
            "etag_present": bool(upload_headers.get("ETag") or download_headers.get("ETag")),
        },
        "download_url_ttl_seconds": SIGNED_DOWNLOAD_TTL_SECONDS,
        "object_created": True,
    }


def run_poc(config: Mapping[str, str], *, sleep=time.sleep) -> Dict[str, Any]:
    cleanup_state: Dict[str, Any] = {}
    try:
        report = _run_poc_checks(config, sleep=sleep, cleanup_state=cleanup_state)
    except BaseException as error:
        if cleanup_state.get("required"):
            cleanup_status = _delete_object(
                cleanup_state["base_url"],
                cleanup_state["bucket"],
                cleanup_state["object_path"],
                api_key=cleanup_state["api_key"],
                owner_jwt=cleanup_state["owner_jwt"],
            )
            if isinstance(error, PocError):
                error.cleanup_status = cleanup_status
        raise

    cleanup_status = "not_needed"
    if cleanup_state.get("required"):
        cleanup_status = _delete_object(
            cleanup_state["base_url"],
            cleanup_state["bucket"],
            cleanup_state["object_path"],
            api_key=cleanup_state["api_key"],
            owner_jwt=cleanup_state["owner_jwt"],
        )
    removed = cleanup_status in ("passed", "already_absent")
    report.update(
        {
            "cleanup": cleanup_status,
            "object_present_after_run": False if removed else "unknown",
            "manual_cleanup_required": cleanup_state.get("required", False) and not removed,
        }
    )
    if not removed and cleanup_state.get("required"):
        report["outcome"] = "failed"
        report["reason"] = "cleanup_failed"
    return report


def main() -> int:
    try:
        config = _configuration(os.environ, _read_local_env())
        report = run_poc(config)
        print(json.dumps(report, sort_keys=True))
        return 0 if report["outcome"] == "passed" else 2
    except PocError as error:
        report = {"outcome": "blocked_or_failed", "reason": str(error)}
        if error.cleanup_status is not None:
            removed = error.cleanup_status in ("passed", "already_absent")
            report["cleanup"] = error.cleanup_status
            report["manual_cleanup_required"] = not removed
        print(json.dumps(report, sort_keys=True))
        return 2


if __name__ == "__main__":
    sys.exit(main())
