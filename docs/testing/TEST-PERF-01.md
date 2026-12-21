# TEST-PERF-01 — 25-user performance evidence

- **Human Owner:** Amir
- **Evidence date:** 2026-12-21
- **Task status recommendation:** Implemented — Not Verified
- **Branch base:** `49847ef1c29d8abdb488cab2c97f58ad49acdccf`
- **Task branch head at readiness recheck:** `5ce28365bbc70b18551b582ca56d49f3d5011d39`
- **Current deployed host commit:** Not Verified

## Result

The standard-library load runner and its local synthetic self-test are prepared
in `backend/tools/perf/`. The live 25-user workload is **Not Run / Not Verified**;
there are no p50/p95 results and no SRS performance threshold is claimed as met.

## Workload and acceptance criteria

The runner enforces the approved mix: 10 Discovery users, 8 Booking/Negotiation
users, 4 Chat users, and 3 Booking details/history users. It records sanitized
request counts, failures, client-observed p50/p95, run parameters, and per-step
success/failure rates and the percentage of successful operations under each
SRS time threshold. Each actor has a finite iteration cap to bound test writes.
It never prints authentication tokens or request/response bodies. Read
[the runner instructions](../../backend/tools/perf/README.md) before creating an
external test profile.

SRS assessment targets are 95% of display operations within 3 seconds and 95% of
Booking, negotiation, and Chat operations within 2 seconds. Upload time and
external-service latency are excluded. The runner labels operations whose
external-service time is not isolated as `excluded`; it does not claim that
client-observed end-to-end timing separates that latency. Cold starts require a
separate run and are not measured by the steady-state runner.

## Dependency and environment assessment

- `BE-BOOK-02` is merged in PR [#38](https://github.com/Fahd74/fe_alkhedma/pull/38).
- `BE-DISC-01` is implemented with emulator/unit evidence in the current task
  register, while live Firestore remains Not Verified.
- `BE-CHAT-01` has implementation and Emulator evidence; the current task
  register says Owner acceptance is pending and deployed-index/device behavior
  remains Not Verified.
- `SH-INFRA-01` is not complete. The merged PR [#96](https://github.com/Fahd74/fe_alkhedma/pull/96)
  is explicitly a partial environment-template contribution; repeatable test
  deployment, hosted environment configuration, health/log failure verification,
  and rollback work remain deferred.
- The current [PythonAnywhere PoC evidence](../ops/POC-HOST-01.md) establishes
  the health endpoint and hosting constraints, including one WSGI worker. It does
  not establish a current representative deployment containing all workload
  capabilities, isolated test data, or 25 authorized test identities.
- No safe test profile, test tokens, or seeded Booking/Chat workload manifest
  were available in this workspace. The required `SH-INFRA-01` start environment
  is therefore not evidenced for a live run.

### Readiness recheck — 2026-12-21 17:25 UTC

- The task branch was fetched and verified clean at `5ce2836`; `origin/main`
  remained `49847ef` and is an ancestor of the task branch.
- `GET https://ameerunseen.pythonanywhere.com/health` returned HTTP 200 with
  `{"status":"ok"}`. This confirms only that the deployed Flask process answers
  its health route.
- The current host does not expose a deployment revision in the health response.
  The historical host report references commit `0c3d8c0`, but that does not prove
  which revision is currently deployed or that it contains the workload APIs.
- The current repository `origin/main` is `49847ef`; Discovery, Booking and Chat
  sources/contracts can be inspected locally, but there is no evidence mapping
  that commit to the live host.
- Current evidence does not prove that the runtime Firebase project is a
  dedicated non-production project or that its Firestore data is isolated.
- No authenticated API probes were sent. No test ID tokens or isolated seeded
  Provider/Booking/Accepted-Booking records were present in the task worktree.

Readiness verdict: **Blocked before live workload**. Do not use the host for
authenticated probes or load until the deployed revision and its Firebase/
Firestore test project are verified and the isolated fixtures and identities are
available.

For these reasons, no live workload was sent to PythonAnywhere, Firebase,
Firestore, or external services. No Booking or Chat test records were created.

## Verification evidence

| Check | Result | Environment |
|---|---|---|
| `python -m unittest discover -s backend/tests -p 'test_perf_load_runner.py' -v` | Passed — 11 tests | Python 3.15.3; local runner code |
| `python -m py_compile backend/tools/perf/load_25_users.py backend/tests/test_perf_load_runner.py` | Passed | Python 3.15.3 |
| `python backend/tools/build_openapi.py --check` | Passed | Python 3.15.3; local API contract |
| `python -m compileall -q backend/src` | Passed | Python 3.15.3; current local Backend source |
| `python backend/tools/perf/load_25_users.py --self-test` | Passed — 25 synthetic VUs, 225 local HTTP 200 responses, 0 failures | In-process loopback HTTP server; not app/performance evidence |
| `git diff --check` | Passed | Task worktree |
| `python -m pytest -q backend/tests/test_perf_load_runner.py` | Blocked — `pytest` is not installed in this clean worktree; standard-library `unittest` suite passed instead | Python 3.15.3 |
| Live 25-user workload | Not Run / Not Verified | No evidenced isolated representative environment or test fixture |
| Authenticated API smoke checks | Not Run | No approved non-production project and test identities |
| SRS latency thresholds | Not evaluated | No live measurements |

The local self-test validates runner mechanics only. Its loopback timings are not
reported as product performance results. Firestore read/write counts also remain
unmeasured because this runner observes HTTP only and the required hosted
telemetry evidence is unavailable.

## Unblock the live run

Provide the evidence and configuration through the approved project environment:

1. A non-production deployment prepared under `SH-INFRA-01`, with a confirmed
   deployed commit and endpoint availability for Discovery, Booking/Negotiation,
   and Chat.
2. Isolated test accounts and seeded Provider, Booking, and accepted-Booking
   records covering the participant roles in the profile.
3. A run-specific manifest outside Git and bearer tokens supplied through
   environment variables or an approved secret store; never through
   `backend/env` or a committed file.
4. A documented test-data cleanup method and safe test window.

After those prerequisites exist, run the profile with an explicit target match;
mutating profiles also require `--allow-test-writes`. Record each run's source
commit, data reference, configuration, timestamp, p50/p95, failures, bottlenecks,
and environment limitations. Do not load-test Production.
