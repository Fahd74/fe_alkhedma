import base64
import importlib.util
import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "supabase_storage_poc.py"
SPEC = importlib.util.spec_from_file_location("supabase_storage_poc", SCRIPT)
POC = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(POC)


def _jwt(subject):
    payload = base64.urlsafe_b64encode(json.dumps({"sub": subject}).encode()).decode().rstrip("=")
    return "header." + payload + ".signature"


class SupabaseStoragePocTests(unittest.TestCase):
    def test_configuration_requires_live_provider_settings(self):
        with self.assertRaisesRegex(POC.PocError, "SUPABASE_URL"):
            POC._configuration({}, {})

    def test_environment_values_override_local_values(self):
        local = {
            "SUPABASE_URL": "https://local.supabase.co",
            "SUPABASE_PUBLISHABLE_KEY": "local-key",
            "SUPABASE_POC_OWNER_JWT": _jwt("owner"),
            "SUPABASE_POC_OTHER_JWT": _jwt("other"),
            "SUPABASE_POC_BUCKET": "private-media",
            "SUPABASE_POC_FILE": "local.png",
        }
        result = POC._configuration({"SUPABASE_POC_BUCKET": "test-media"}, local)
        self.assertEqual(result["SUPABASE_POC_BUCKET"], "test-media")

    def test_file_validation_accepts_supported_image_headers(self):
        examples = [
            ("photo.jpg", b"\xff\xd8\xff\x00", "image/jpeg"),
            ("photo.jpeg", b"\xff\xd8\xff\x00", "image/jpeg"),
            ("photo.png", b"\x89PNG\r\n\x1a\n", "image/png"),
            ("photo.webp", b"RIFF\x04\x00\x00\x00WEBP", "image/webp"),
        ]
        with TemporaryDirectory() as directory:
            for filename, data, mime in examples:
                with self.subTest(filename=filename):
                    path = Path(directory) / filename
                    path.write_bytes(data)
                    actual, actual_mime, digest = POC._validate_file(path)
                    self.assertEqual(actual, data)
                    self.assertEqual(actual_mime, mime)
                    self.assertEqual(len(digest), 64)

    def test_file_validation_rejects_extension_content_mismatch(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "not-an-image.jpg"
            path.write_bytes(b"plain text")
            with self.assertRaisesRegex(POC.PocError, "mismatch"):
                POC._validate_file(path)

    def test_file_validation_rejects_files_over_five_mib(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "large.png"
            path.write_bytes(b"\x89PNG\r\n\x1a\n" + b"0" * POC.MAX_SOURCE_BYTES)
            with self.assertRaisesRegex(POC.PocError, "5_mib"):
                POC._validate_file(path)

    def test_jwt_subject_is_used_only_as_storage_path_identity(self):
        self.assertEqual(POC._jwt_subject(_jwt("user-123")), "user-123")
        with self.assertRaisesRegex(POC.PocError, "identity"):
            POC._jwt_subject(_jwt("bad/user"))

    def test_signed_url_must_stay_on_configured_https_host(self):
        self.assertEqual(
            POC._signed_url("https://project.supabase.co", "/object/sign/a/b"),
            "https://project.supabase.co/storage/v1/object/sign/a/b",
        )
        with self.assertRaisesRegex(POC.PocError, "host_mismatch"):
            POC._signed_url("https://project.supabase.co", "https://attacker.example/file")

    def test_access_denial_accepts_expected_rejection_statuses(self):
        for status in (400, 401, 403, 404):
            with self.subTest(status=status):
                POC._assert_denied(status, "private_download")

    def test_access_denial_fails_if_request_was_allowed(self):
        with self.assertRaisesRegex(POC.PocError, "unexpectedly_allowed"):
            POC._assert_denied(200, "private_download")

    def test_cleanup_uses_storage_api_and_owner_credentials_for_exact_object(self):
        with patch.object(POC, "_request", return_value=(200, b"", {})) as request:
            result = POC._delete_object(
                "https://project.supabase.co",
                "media-poc",
                "owner-id/poc/random.png",
                api_key="publishable-key",
                owner_jwt="owner-token",
            )

        self.assertEqual(result, "passed")
        args, kwargs = request.call_args
        self.assertEqual(args[:2], ("DELETE", "https://project.supabase.co/storage/v1/object/media-poc"))
        self.assertEqual(kwargs["body"], {"prefixes": ["owner-id/poc/random.png"]})
        self.assertEqual(kwargs["bearer"], "owner-token")

    def test_cleanup_reports_policy_rejection(self):
        with patch.object(POC, "_request", return_value=(403, b"", {})):
            result = POC._delete_object(
                "https://project.supabase.co",
                "media-poc",
                "owner-id/poc/random.png",
                api_key="publishable-key",
                owner_jwt="owner-token",
            )

        self.assertEqual(result, "failed_http_403")

    def test_poc_attempts_cleanup_when_a_post_upload_check_fails(self):
        def fail_after_upload(config, *, sleep, cleanup_state):
            cleanup_state.update(
                {
                    "base_url": "https://project.supabase.co",
                    "bucket": "media-poc",
                    "object_path": "owner-id/poc/random.png",
                    "api_key": "publishable-key",
                    "owner_jwt": "owner-token",
                    "required": True,
                }
            )
            raise POC.PocError("signed_download_failed_http_500")

        with patch.object(POC, "_run_poc_checks", side_effect=fail_after_upload):
            with patch.object(POC, "_delete_object", return_value="passed") as cleanup:
                with self.assertRaises(POC.PocError) as raised:
                    POC.run_poc({})

        cleanup.assert_called_once()
        self.assertEqual(raised.exception.cleanup_status, "passed")

    def test_successful_checks_fail_if_cleanup_is_rejected(self):
        def pass_checks(config, *, sleep, cleanup_state):
            cleanup_state.update(
                {
                    "base_url": "https://project.supabase.co",
                    "bucket": "media-poc",
                    "object_path": "owner-id/poc/random.png",
                    "api_key": "publishable-key",
                    "owner_jwt": "owner-token",
                    "required": True,
                }
            )
            return {"outcome": "passed", "object_created": True}

        with patch.object(POC, "_run_poc_checks", side_effect=pass_checks):
            with patch.object(POC, "_delete_object", return_value="failed_http_403"):
                report = POC.run_poc({})

        self.assertEqual(report["outcome"], "failed")
        self.assertEqual(report["cleanup"], "failed_http_403")
        self.assertTrue(report["manual_cleanup_required"])
        self.assertEqual(report["object_present_after_run"], "unknown")

    def test_successful_checks_report_automatic_cleanup(self):
        def pass_checks(config, *, sleep, cleanup_state):
            cleanup_state.update(
                {
                    "base_url": "https://project.supabase.co",
                    "bucket": "media-poc",
                    "object_path": "owner-id/poc/random.png",
                    "api_key": "publishable-key",
                    "owner_jwt": "owner-token",
                    "required": True,
                }
            )
            return {"outcome": "passed", "object_created": True}

        with patch.object(POC, "_run_poc_checks", side_effect=pass_checks):
            with patch.object(POC, "_delete_object", return_value="passed"):
                report = POC.run_poc({})

        self.assertEqual(report["outcome"], "passed")
        self.assertEqual(report["cleanup"], "passed")
        self.assertFalse(report["object_present_after_run"])
        self.assertFalse(report["manual_cleanup_required"])


if __name__ == "__main__":
    unittest.main()
