"""Run the approved 25-user API workload against an explicitly approved test host.

This runner uses only the Python standard library. It never prints bearer tokens,
request bodies, response bodies, or transport exception messages.
"""

from __future__ import annotations

import argparse
import http.server
import json
import math
import os
import re
import socket
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


GROUP_COUNTS = {
    "discovery": 10,
    "booking_negotiation": 8,
    "chat": 4,
    "booking_details_history": 3,
}
SRS_TARGET_MS = {"display": 3000, "transaction": 2000}
ALLOWED_METHODS = {"GET", "POST", "PUT", "PATCH", "DELETE"}
MUTATING_METHODS = {"POST", "PUT", "PATCH", "DELETE"}
PLACEHOLDER = re.compile(r"\{\{([^{}]+)\}\}")


class ConfigError(ValueError):
    """Raised when a profile is unsafe or incomplete."""


def _parse_base_url(value: Any, *, allow_local: bool = False) -> urllib.parse.SplitResult:
    if not isinstance(value, str) or not value:
        raise ConfigError("environment.baseUrl must be a non-empty URL")
    parsed = urllib.parse.urlsplit(value)
    if parsed.username or parsed.password or parsed.query or parsed.fragment:
        raise ConfigError("environment.baseUrl cannot contain credentials, query, or fragment")
    if parsed.path not in {"", "/"}:
        raise ConfigError("environment.baseUrl must be the host origin without an API path")
    is_local = parsed.hostname in {"127.0.0.1", "localhost", "::1"}
    if parsed.scheme != "https" and not (allow_local and parsed.scheme == "http" and is_local):
        raise ConfigError("target must use HTTPS (HTTP is allowed only for the local self-test)")
    if not parsed.hostname:
        raise ConfigError("environment.baseUrl must include a hostname")
    return parsed


def validate_config(
    config: Any,
    *,
    environ: dict[str, str] | None = None,
    allow_local: bool = False,
    require_tokens: bool = True,
) -> dict[str, Any]:
    """Validate a profile without contacting its target."""
    if not isinstance(config, dict):
        raise ConfigError("profile root must be an object")
    environment = config.get("environment")
    if not isinstance(environment, dict) or environment.get("kind") != "non-production":
        raise ConfigError('environment.kind must be exactly "non-production"')
    base = _parse_base_url(environment.get("baseUrl"), allow_local=allow_local)
    for field in ("deploymentCommit", "testDataReference", "testDataVolume", "networkConditions", "hostConstraints"):
        if not isinstance(environment.get(field), str) or not environment[field].strip():
            raise ConfigError(f"environment.{field} must be a non-empty, non-sensitive description")

    duration = config.get("durationSeconds")
    ramp = config.get("rampUpSeconds", 0)
    think_time = config.get("thinkTimeMs", 250)
    timeout = config.get("timeoutSeconds", 30)
    failure_limit = config.get("maxConsecutiveFailures", 5)
    max_iterations = config.get("maxIterationsPerUser", 20)
    for key, value, low, high in (
        ("durationSeconds", duration, 1, 1800),
        ("rampUpSeconds", ramp, 0, 600),
        ("thinkTimeMs", think_time, 0, 60000),
        ("timeoutSeconds", timeout, 1, 120),
        ("maxConsecutiveFailures", failure_limit, 1, 100),
        ("maxIterationsPerUser", max_iterations, 1, 1000),
    ):
        if isinstance(value, bool) or not isinstance(value, int) or not low <= value <= high:
            raise ConfigError(f"{key} must be an integer from {low} through {high}")
    if ramp >= duration:
        raise ConfigError("rampUpSeconds must be shorter than durationSeconds")

    actors = config.get("actors")
    if not isinstance(actors, list) or len(actors) != sum(GROUP_COUNTS.values()):
        raise ConfigError("profile must define exactly 25 virtual-user actors")

    counts: Counter[str] = Counter()
    names: set[str] = set()
    token_aliases: set[str] = set()
    env_values = os.environ if environ is None else environ
    for actor in actors:
        if not isinstance(actor, dict):
            raise ConfigError("each actor must be an object")
        name = actor.get("name")
        group = actor.get("group")
        token_env = actor.get("tokenEnv")
        steps = actor.get("steps")
        if not isinstance(name, str) or not name.strip() or name in names:
            raise ConfigError("actor names must be non-empty and unique")
        names.add(name)
        if group not in GROUP_COUNTS:
            raise ConfigError(f"actor {name} has an unsupported group")
        counts[group] += 1
        if not isinstance(token_env, str) or not re.fullmatch(r"[A-Z][A-Z0-9_]*", token_env):
            raise ConfigError(f"actor {name} must name its bearer token with tokenEnv")
        if token_env in token_aliases:
            raise ConfigError("each virtual user must use a distinct tokenEnv name")
        token_aliases.add(token_env)
        if require_tokens and not env_values.get(token_env):
            raise ConfigError(f"missing bearer token in environment variable {token_env}")
        if not isinstance(steps, list) or not steps:
            raise ConfigError(f"actor {name} must have at least one request step")
        if "variables" in actor and not isinstance(actor["variables"], dict):
            raise ConfigError(f"actor {name} variables must be an object")

        for index, step in enumerate(steps):
            label = f"actor {name} step {index + 1}"
            if not isinstance(step, dict):
                raise ConfigError(f"{label} must be an object")
            method = step.get("method")
            path = step.get("path")
            if not isinstance(method, str) or method.upper() not in ALLOWED_METHODS:
                raise ConfigError(f"{label} has an unsupported method")
            if not isinstance(path, str) or not path.startswith("/") or path.startswith("//"):
                raise ConfigError(f"{label} path must be relative to the configured API host")
            if not isinstance(step.get("name"), str) or not step["name"].strip():
                raise ConfigError(f"{label} must have a non-empty name")
            if step.get("srsTarget") not in {"display", "transaction", "excluded"}:
                raise ConfigError(f"{label} srsTarget must be display, transaction, or excluded")
            if "headers" in step and not isinstance(step["headers"], dict):
                raise ConfigError(f"{label} headers must be an object")
            if "idempotencyKey" in step and not isinstance(step["idempotencyKey"], bool):
                raise ConfigError(f"{label} idempotencyKey must be true or false")
            if "body" in step and method.upper() in {"GET", "DELETE"}:
                raise ConfigError(f"{label} cannot attach a body to {method.upper()}")
            if "expectedStatus" in step:
                statuses = step["expectedStatus"]
                if not isinstance(statuses, list) or not statuses or any(
                    isinstance(code, bool) or not isinstance(code, int) or not 100 <= code <= 599
                    for code in statuses
                ):
                    raise ConfigError(f"{label} expectedStatus must be a non-empty list of HTTP codes")
            if "capture" in step:
                capture = step["capture"]
                if not isinstance(capture, dict) or any(
                    not isinstance(key, str) or not isinstance(pointer, str) or not pointer.startswith("/")
                    for key, pointer in capture.items()
                ):
                    raise ConfigError(f"{label} capture must map names to JSON Pointers")

    if dict(counts) != GROUP_COUNTS:
        raise ConfigError("profile group counts must be exactly 10 Discovery, 8 Booking/Negotiation, 4 Chat, and 3 Booking Details/History")
    result = dict(config)
    result["environment"] = dict(environment, baseUrl=value_without_trailing_slash(environment["baseUrl"]))
    result["durationSeconds"] = duration
    result["rampUpSeconds"] = ramp
    result["thinkTimeMs"] = think_time
    result["timeoutSeconds"] = timeout
    result["maxConsecutiveFailures"] = failure_limit
    result["maxIterationsPerUser"] = max_iterations
    return result


def value_without_trailing_slash(value: str) -> str:
    return value.rstrip("/")


def authorize_target(
    config: dict[str, Any],
    *,
    expected_base_url: str | None,
    allow_test_writes: bool,
    allow_local: bool = False,
) -> None:
    """Require an explicit target match before any non-self-test network run."""
    configured = value_without_trailing_slash(config["environment"]["baseUrl"])
    expected = value_without_trailing_slash(expected_base_url or "")
    if not expected or configured != expected:
        raise ConfigError("pass --expected-base-url with the exact non-production base URL from the profile")
    parsed = _parse_base_url(configured, allow_local=allow_local)
    if not allow_local and parsed.hostname in {"127.0.0.1", "localhost", "::1"}:
        raise ConfigError("loopback targets are reserved for --self-test")
    has_mutations = any(
        step["method"].upper() in MUTATING_METHODS
        for actor in config["actors"]
        for step in actor["steps"]
    )
    if has_mutations and not allow_test_writes:
        raise ConfigError("profile contains mutations; pass --allow-test-writes only for isolated test data")


def percentile(values: list[float], percent: float) -> float | None:
    if not values:
        return None
    ordered = sorted(values)
    index = max(0, math.ceil((percent / 100) * len(ordered)) - 1)
    return round(ordered[index], 2)


def json_pointer(document: Any, pointer: str) -> Any:
    current = document
    if pointer == "":
        return current
    for raw in pointer.lstrip("/").split("/"):
        part = raw.replace("~1", "/").replace("~0", "~")
        if isinstance(current, list):
            current = current[int(part)]
        elif isinstance(current, dict):
            current = current[part]
        else:
            raise KeyError(pointer)
    return current


def render_template(value: Any, context: dict[str, Any]) -> Any:
    if isinstance(value, dict):
        return {key: render_template(item, context) for key, item in value.items()}
    if isinstance(value, list):
        return [render_template(item, context) for item in value]
    if not isinstance(value, str):
        return value
    full = PLACEHOLDER.fullmatch(value)
    if full:
        return context[full.group(1)]

    def replace(match: re.Match[str]) -> str:
        return str(context[match.group(1)])

    return PLACEHOLDER.sub(replace, value)


def _request(base_url: str, actor: dict[str, Any], step: dict[str, Any], context: dict[str, Any], token: str, timeout: int) -> dict[str, Any]:
    method = step["method"].upper()
    path = render_template(step["path"], context)
    if not isinstance(path, str) or not path.startswith("/") or path.startswith("//"):
        return {"ok": False, "status": None, "elapsedMs": 0.0, "error": "invalid_path"}
    url = base_url + path
    headers = {str(key): str(render_template(value, context)) for key, value in step.get("headers", {}).items()}
    headers["Authorization"] = f"Bearer {token}"
    headers.setdefault("Accept", "application/json")
    headers.setdefault("X-Request-ID", f"perf-{context['runId']}-{actor['name']}-{context['iteration']}-{context['stepIndex']}")
    if method in MUTATING_METHODS and step.get("idempotencyKey") is True:
        headers.setdefault("Idempotency-Key", f"perf-{context['runId']}-{actor['name']}-{context['iteration']}-{context['stepIndex']}")
    data = None
    if "body" in step:
        data = json.dumps(render_template(step["body"], context), separators=(",", ":")).encode("utf-8")
        headers.setdefault("Content-Type", "application/json")

    request = urllib.request.Request(url, data=data, headers=headers, method=method)
    started = time.perf_counter()
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            status = response.status
            body = response.read()
    except urllib.error.HTTPError as error:
        status = error.code
        body = b""
    except TimeoutError:
        return {"ok": False, "status": None, "elapsedMs": round((time.perf_counter() - started) * 1000, 2), "error": "timeout"}
    except (urllib.error.URLError, OSError, socket.timeout):
        return {"ok": False, "status": None, "elapsedMs": round((time.perf_counter() - started) * 1000, 2), "error": "transport"}

    elapsed_ms = round((time.perf_counter() - started) * 1000, 2)
    expected = step.get("expectedStatus")
    ok = status in expected if expected else 200 <= status < 300
    result = {"ok": ok, "status": status, "elapsedMs": elapsed_ms, "error": None if ok else "unexpected_status"}
    if ok and step.get("capture"):
        try:
            document = json.loads(body.decode("utf-8"))
            result["captured"] = {key: json_pointer(document, pointer) for key, pointer in step["capture"].items()}
        except (UnicodeDecodeError, json.JSONDecodeError, KeyError, IndexError, ValueError, TypeError):
            result["ok"] = False
            result["error"] = "capture_failed"
            result.pop("captured", None)
    return result


def summarize(samples: list[dict[str, Any]], *, run_id: str, config: dict[str, Any], started_at: str, elapsed_seconds: float) -> dict[str, Any]:
    def aggregate(items: list[dict[str, Any]], target: str) -> dict[str, Any]:
        times = [item["elapsedMs"] for item in items]
        failures = sum(not item["ok"] for item in items)
        target_ms = SRS_TARGET_MS.get(target)
        timely_successes = sum(item["ok"] and item["elapsedMs"] <= target_ms for item in items) if target_ms is not None else 0
        timely_success_percent = round((timely_successes / len(items)) * 100, 2) if items and target_ms is not None else None
        successful_times = [item["elapsedMs"] for item in items if item["ok"]]
        assessment = "Not evaluated" if not times or target_ms is None else (
            "Pass" if timely_success_percent >= 95 else "Fail"
        )
        return {
            "requests": len(items),
            "failures": failures,
            "failureRatePercent": round((failures / len(items)) * 100, 2) if items else None,
            "successfulP95Ms": percentile(successful_times, 95),
            "p50Ms": percentile(times, 50),
            "p95Ms": percentile(times, 95),
            "successfulWithinTargetPercent": timely_success_percent,
            "srsTarget": target,
            "srsTargetMs": target_ms,
            "assessment": assessment,
        }

    groups: dict[str, list[dict[str, Any]]] = defaultdict(list)
    group_targets: dict[str, list[dict[str, Any]]] = defaultdict(list)
    operations: dict[tuple[str, str, str], list[dict[str, Any]]] = defaultdict(list)
    status_counts: Counter[str] = Counter()
    for item in samples:
        groups[item["group"]].append(item)
        expected_target = "display" if item["group"] in {"discovery", "booking_details_history"} else "transaction"
        if item["srsTarget"] == expected_target:
            group_targets[item["group"]].append(item)
        operations[(item["group"], item["step"], item["srsTarget"])].append(item)
        status_counts[str(item["status"] if item["status"] is not None else item["error"])] += 1

    return {
        "schemaVersion": 1,
        "runId": run_id,
        "recordedAtUtc": started_at,
        "environment": "non-production",
        "targetHost": urllib.parse.urlsplit(config["environment"]["baseUrl"]).hostname,
        "deploymentCommit": config["environment"]["deploymentCommit"],
        "testDataReference": config["environment"]["testDataReference"],
        "testDataVolume": config["environment"]["testDataVolume"],
        "networkConditions": config["environment"]["networkConditions"],
        "hostConstraints": config["environment"]["hostConstraints"],
        "firestoreOperationCounts": config["environment"].get("firestoreOperationCounts", "Not supplied by the HTTP runner"),
        "virtualUsers": len(config["actors"]),
        "profile": dict(GROUP_COUNTS),
        "durationSecondsConfigured": config["durationSeconds"],
        "maxIterationsPerUser": config["maxIterationsPerUser"],
        "rampUpSeconds": config["rampUpSeconds"],
        "elapsedSeconds": round(elapsed_seconds, 2),
        "requestTimeoutSeconds": config["timeoutSeconds"],
        "totals": aggregate(samples, "excluded"),
        "httpStatusOrErrorCounts": dict(status_counts),
        "groups": {
            key: {
                "allOperations": aggregate(groups.get(key, []), "excluded"),
                "srsTargetOperations": aggregate(group_targets.get(key, []), "display" if key in {"discovery", "booking_details_history"} else "transaction"),
            }
            for key in GROUP_COUNTS
        },
        "operations": {
            f"{group}/{step}": aggregate(items, target)
            for (group, step, target), items in operations.items()
        },
        "coldStart": "Not measured by this steady-state workload; report separately.",
        "timingNote": "Elapsed time is client-observed end-to-end HTTP time. External-service latency is not isolated by this runner.",
    }


def run_workload(config: dict[str, Any], *, environ: dict[str, str] | None = None) -> dict[str, Any]:
    env_values = os.environ if environ is None else environ
    run_id = uuid.uuid4().hex[:12]
    started_at = datetime.now(timezone.utc).isoformat()
    run_started = time.monotonic()
    deadline = run_started + config["durationSeconds"]
    samples: list[dict[str, Any]] = []
    sample_lock = threading.Lock()

    def user(actor_index: int, actor: dict[str, Any]) -> None:
        delay = config["rampUpSeconds"] * actor_index / max(1, len(config["actors"]) - 1)
        if delay:
            time.sleep(delay)
        token = env_values.get(actor["tokenEnv"], "")
        captures: dict[str, Any] = {}
        iteration = 0
        consecutive_failures = 0
        while time.monotonic() < deadline and iteration < config["maxIterationsPerUser"]:
            iteration += 1
            captures = {}
            iteration_failed = False
            for step_index, step in enumerate(actor["steps"], start=1):
                if time.monotonic() >= deadline:
                    break
                context = {
                    "runId": run_id,
                    "actor": actor["name"],
                    "iteration": iteration,
                    "stepIndex": step_index,
                    **actor.get("variables", {}),
                    **captures,
                }
                try:
                    result = _request(
                        config["environment"]["baseUrl"].rstrip("/"),
                        actor,
                        step,
                        context,
                        token,
                        config["timeoutSeconds"],
                    )
                except (KeyError, TypeError, ValueError):
                    result = {"ok": False, "status": None, "elapsedMs": 0.0, "error": "template"}
                sample = {
                    "group": actor["group"],
                    "step": step["name"],
                    "srsTarget": step["srsTarget"],
                    "ok": result["ok"],
                    "status": result["status"],
                    "error": result["error"],
                    "elapsedMs": result["elapsedMs"],
                }
                with sample_lock:
                    samples.append(sample)
                if result["ok"]:
                    captures.update(result.get("captured", {}))
                else:
                    consecutive_failures += 1
                    iteration_failed = True
                    break
            if not iteration_failed:
                consecutive_failures = 0
            if consecutive_failures >= config.get("maxConsecutiveFailures", 5):
                return
            remaining = deadline - time.monotonic()
            if config["thinkTimeMs"] and remaining > 0:
                time.sleep(min(config["thinkTimeMs"] / 1000, remaining))

    threads = [threading.Thread(target=user, args=(index, actor), daemon=True) for index, actor in enumerate(config["actors"])]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()
    elapsed = time.monotonic() - run_started
    return summarize(samples, run_id=run_id, config=config, started_at=started_at, elapsed_seconds=elapsed)


def _self_test() -> dict[str, Any]:
    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802 - stdlib handler method name
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"data":{"health":"ok"}}')

        def log_message(self, format: str, *args: Any) -> None:
            return

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    server_thread = threading.Thread(target=server.serve_forever, daemon=True)
    server_thread.start()
    base_url = f"http://127.0.0.1:{server.server_port}"
    actors = []
    for group, count in GROUP_COUNTS.items():
        for index in range(count):
            name = f"{group}-{index + 1:02d}"
            actors.append({
                "name": name,
                "group": group,
                "tokenEnv": f"SELF_TEST_TOKEN_{len(actors) + 1:02d}",
                "steps": [{"name": "local-health", "method": "GET", "path": "/health", "srsTarget": "excluded"}],
            })
    config = validate_config({
        "environment": {
            "kind": "non-production",
            "baseUrl": base_url,
            "deploymentCommit": "synthetic-self-test",
            "testDataReference": "local-synthetic-http-fixture",
            "testDataVolume": "synthetic endpoint only",
            "networkConditions": "local loopback",
            "hostConstraints": "in-process test server",
        },
        "durationSeconds": 1,
        "rampUpSeconds": 0,
        "thinkTimeMs": 100,
        "timeoutSeconds": 2,
        "actors": actors,
    },
    environ={actor["tokenEnv"]: "synthetic-self-test-token" for actor in actors},
    allow_local=True)
    try:
        report = run_workload(config, environ={actor["tokenEnv"]: "synthetic-self-test-token" for actor in actors})
    finally:
        server.shutdown()
        server.server_close()
        server_thread.join(timeout=2)
    return report


def report_exit_code(report: dict[str, Any]) -> int:
    if report["totals"]["requests"] == 0 or report["totals"]["failures"]:
        return 1
    if any(operation["assessment"] == "Fail" for operation in report["operations"].values()):
        return 1
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", help="path to a local, untracked performance profile JSON")
    parser.add_argument("--expected-base-url", help="explicitly confirm the exact non-production target")
    parser.add_argument("--allow-test-writes", action="store_true", help="confirm that mutations target isolated test data")
    parser.add_argument("--allow-local", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--report", help="optional path for the sanitized JSON summary")
    parser.add_argument("--self-test", action="store_true", help="exercise the runner against a local synthetic HTTP server")
    args = parser.parse_args()

    try:
        if args.self_test:
            report = _self_test()
        else:
            if not args.config:
                raise ConfigError("--config is required unless --self-test is used")
            config = validate_config(json.loads(Path(args.config).read_text(encoding="utf-8")))
            authorize_target(
                config,
                expected_base_url=args.expected_base_url,
                allow_test_writes=args.allow_test_writes,
                allow_local=args.allow_local,
            )
            report = run_workload(config)
        encoded = json.dumps(report, indent=2, ensure_ascii=False)
        if args.report:
            report_path = Path(args.report)
            report_path.parent.mkdir(parents=True, exist_ok=True)
            report_path.write_text(encoded + "\n", encoding="utf-8")
        print(encoded)
        return report_exit_code(report)
    except (ConfigError, OSError, json.JSONDecodeError) as error:
        print(f"Performance profile stopped: {error}")
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
