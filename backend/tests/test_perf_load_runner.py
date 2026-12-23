import importlib.util
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).parents[1] / "tools" / "perf" / "load_25_users.py"
SPEC = importlib.util.spec_from_file_location("perf_load_runner", MODULE_PATH)
perf = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(perf)


def valid_config():
    actors = []
    for group, count in perf.GROUP_COUNTS.items():
        for index in range(count):
            number = len(actors) + 1
            actors.append(
                {
                    "name": f"{group}-{index + 1:02d}",
                    "group": group,
                    "tokenEnv": f"PERF_TEST_TOKEN_{number:02d}",
                    "steps": [
                        {
                            "name": "read",
                            "method": "GET",
                            "path": "/api/v1/test",
                            "srsTarget": "display" if group in {"discovery", "booking_details_history"} else "transaction",
                        }
                    ],
                }
            )
    return {
        "environment": {
            "kind": "non-production",
            "baseUrl": "https://test.example",
            "deploymentCommit": "test-commit",
            "testDataReference": "fixture-set-1",
            "testDataVolume": "providers=2; bookings=8",
            "networkConditions": "normal test runner network",
            "hostConstraints": "isolated test server",
        },
        "durationSeconds": 60,
        "rampUpSeconds": 10,
        "actors": actors,
    }


def fake_tokens(config):
    return {actor["tokenEnv"]: "synthetic-only-test-token" for actor in config["actors"]}


class PerfRunnerTests(unittest.TestCase):
    def test_profile_requires_exact_approved_virtual_user_mix(self):
        raw = valid_config()
        config = perf.validate_config(raw, environ=fake_tokens(raw))
        self.assertEqual(len(config["actors"]), 25)
        counts = {group: sum(actor["group"] == group for actor in config["actors"]) for group in perf.GROUP_COUNTS}
        self.assertEqual(counts, perf.GROUP_COUNTS)

    def test_profile_iteration_limit_is_bounded(self):
        config = valid_config()
        config["maxIterationsPerUser"] = 1001
        with self.assertRaisesRegex(perf.ConfigError, "maxIterationsPerUser"):
            perf.validate_config(config, environ=fake_tokens(config))

    def test_ramp_must_leave_time_for_all_virtual_users_to_start(self):
        config = valid_config()
        config["durationSeconds"] = 10
        config["rampUpSeconds"] = 10
        with self.assertRaisesRegex(perf.ConfigError, "shorter than"):
            perf.validate_config(config, environ=fake_tokens(config))

    def test_profile_rejects_wrong_user_distribution(self):
        config = valid_config()
        config["actors"].pop()
        with self.assertRaisesRegex(perf.ConfigError, "exactly 25"):
            perf.validate_config(config, environ=fake_tokens(config))

    def test_profile_rejects_production_or_unverified_targets(self):
        config = valid_config()
        config["environment"]["kind"] = "production"
        with self.assertRaisesRegex(perf.ConfigError, "non-production"):
            perf.validate_config(config, environ=fake_tokens(config))

    def test_live_mutations_require_explicit_target_and_test_write_confirmation(self):
        config = valid_config()
        config["actors"][0]["steps"][0]["method"] = "POST"
        config["actors"][0]["steps"][0]["body"] = {"safe": True}
        config = perf.validate_config(config, environ=fake_tokens(config))
        with self.assertRaisesRegex(perf.ConfigError, "expected-base-url"):
            perf.authorize_target(config, expected_base_url=None, allow_test_writes=True)
        with self.assertRaisesRegex(perf.ConfigError, "allow-test-writes"):
            perf.authorize_target(config, expected_base_url="https://test.example", allow_test_writes=False)
        perf.authorize_target(config, expected_base_url="https://test.example", allow_test_writes=True)

    def test_loopback_is_rejected_for_live_mode(self):
        config = valid_config()
        config["environment"]["baseUrl"] = "http://127.0.0.1:5000"
        with self.assertRaisesRegex(perf.ConfigError, "HTTPS"):
            perf.validate_config(config, environ=fake_tokens(config))

    def test_percentiles_use_nearest_rank_and_report_empty_as_none(self):
        self.assertEqual(perf.percentile([1, 2, 3, 4], 50), 2)
        self.assertEqual(perf.percentile([1, 2, 3, 4], 95), 4)
        self.assertIsNone(perf.percentile([], 95))

    def test_json_pointer_and_template_keep_captured_types(self):
        document = {"data": {"booking": {"id": "b-1", "version": 3}}}
        captures = {
            "bookingId": perf.json_pointer(document, "/data/booking/id"),
            "version": perf.json_pointer(document, "/data/booking/version"),
        }
        rendered = perf.render_template(
            {"path": "/bookings/{{bookingId}}", "body": {"expectedVersion": "{{version}}"}},
            {"bookingId": captures["bookingId"], "version": captures["version"]},
        )
        self.assertEqual(rendered, {"path": "/bookings/b-1", "body": {"expectedVersion": 3}})

    def test_summary_keeps_excluded_latency_out_of_srs_threshold_assessment(self):
        raw = valid_config()
        config = perf.validate_config(raw, environ=fake_tokens(raw))
        samples = [
            {"group": "discovery", "step": "search", "srsTarget": "display", "ok": True, "status": 200, "error": None, "elapsedMs": 3200},
            {"group": "discovery", "step": "external-call", "srsTarget": "excluded", "ok": True, "status": 200, "error": None, "elapsedMs": 9000},
        ]
        report = perf.summarize(samples, run_id="test-run", config=config, started_at="2026-12-21T00:00:00+00:00", elapsed_seconds=1)
        self.assertEqual(report["operations"]["discovery/search"]["assessment"], "Fail")
        self.assertEqual(report["operations"]["discovery/external-call"]["assessment"], "Not evaluated")
        self.assertEqual(report["groups"]["discovery"]["srsTargetOperations"]["p95Ms"], 3200)
        self.assertEqual(report["totals"]["p95Ms"], 9000)

    def test_srs_assessment_requires_95_percent_success_within_target(self):
        raw = valid_config()
        config = perf.validate_config(raw, environ=fake_tokens(raw))
        samples = [
            {"group": "discovery", "step": "search", "srsTarget": "display", "ok": index < 19, "status": 200 if index < 19 else 500, "error": None if index < 19 else "unexpected_status", "elapsedMs": 100 if index < 19 else 20}
            for index in range(20)
        ]
        report = perf.summarize(samples, run_id="test-run", config=config, started_at="2026-12-21T00:00:00+00:00", elapsed_seconds=1)
        operation = report["operations"]["discovery/search"]
        self.assertEqual(operation["successfulWithinTargetPercent"], 95)
        self.assertEqual(operation["assessment"], "Pass")
        self.assertEqual(perf.report_exit_code(report), 1)
        all_successful = [dict(sample, ok=True, status=200, error=None) for sample in samples]
        passing = perf.summarize(all_successful, run_id="test-run", config=config, started_at="2026-12-21T00:00:00+00:00", elapsed_seconds=1)
        self.assertEqual(perf.report_exit_code(passing), 0)
        samples[-1]["elapsedMs"] = 4000
        failing = perf.summarize(samples, run_id="test-run", config=config, started_at="2026-12-21T00:00:00+00:00", elapsed_seconds=1)
        self.assertEqual(perf.report_exit_code(failing), 1)


if __name__ == "__main__":
    unittest.main()
