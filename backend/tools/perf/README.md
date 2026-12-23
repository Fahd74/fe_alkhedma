# TEST-PERF-01 load runner

`load_25_users.py` uses only the Python standard library. It drives HTTP steps
from a local profile, applies the approved 10/8/4/3 virtual-user mix, and writes
a sanitized JSON summary. It does not seed or delete backend data.

## Safety and prerequisites

- Use only a dedicated non-production backend prepared under `SH-INFRA-01`.
- Confirm that the deployed code and test data are suitable for the API operations
  in the profile. A health check or a PythonAnywhere PoC alone does not establish
  a representative performance environment.
- Put the profile outside Git and keep Firebase ID tokens in environment
  variables outside Git. Each virtual user must name a distinct `tokenEnv`.
- The runner refuses a profile not marked `environment.kind: non-production`.
  Every live invocation must repeat the exact target with
  `--expected-base-url`. Mutations also require `--allow-test-writes`.
- The explicit flags and profile label are safeguards, not proof that the host is
  non-production. Verify the environment before running.
- Do not put credentials in `backend/env`. Do not include token values, request
  bodies, response bodies, private addresses, or personal data in the report.
- This runner does not perform cleanup. Use only isolated records and the
  project's approved test-data cleanup process.

## Profile shape

The local JSON profile must contain:

```json
{
  "environment": {
    "kind": "non-production",
    "baseUrl": "https://<approved-test-host>",
    "deploymentCommit": "<deployed-commit-sha>",
    "testDataReference": "<non-sensitive-fixture-reference>",
    "testDataVolume": "<non-sensitive-counts-and-shape>",
    "networkConditions": "<normal test-network description>",
    "hostConstraints": "<worker/runtime limits relevant to the run>"
  },
  "durationSeconds": 60,
  "rampUpSeconds": 15,
  "thinkTimeMs": 250,
  "timeoutSeconds": 30,
  "maxIterationsPerUser": 20,
  "actors": []
}
```

`actors` must have exactly 25 entries:

| `group` | Entries |
|---|---:|
| `discovery` | 10 |
| `booking_negotiation` | 8 |
| `chat` | 4 |
| `booking_details_history` | 3 |

Each virtual user stops at `durationSeconds` or `maxIterationsPerUser`, whichever
comes first. This puts a finite bound on mutating test commands and records. Tune
both values to the planned workload and check the expected test-data volume
before enabling writes.

Each entry has a unique `name`, a unique environment-variable name in `tokenEnv`,
and one or more sequential `steps`. A token value is read only from the named
environment variable. A step uses the approved OpenAPI operation's `method`, a
relative `path`, a short `name`, and `srsTarget` (`display`, `transaction`, or
`excluded`). Optional fields are `body`, `headers`, `expectedStatus`,
`idempotencyKey`, and `capture` (a map of names to JSON Pointers).

The `variables` object on an actor holds non-secret test IDs and values. String
templates support `{{runId}}`, `{{actor}}`, `{{iteration}}`, `{{stepIndex}}`,
actor variables, and values captured from earlier successful steps. The runner
generates `X-Request-ID` for every request. Set `idempotencyKey: true` only for
commands whose OpenAPI contract requires `Idempotency-Key`; the generated key is
unique per run, actor, iteration, and step.

Example step (replace the path and variable names with the exact frozen API
contract and isolated test data):

```json
{
  "name": "provider-search",
  "method": "GET",
  "path": "/api/v1/discovery/providers?governorateId={{governorateId}}&limit=10",
  "srsTarget": "display",
  "expectedStatus": [200]
}
```

Mark any operation whose timing includes excluded external-service latency as
`srsTarget: excluded`. Its latency and errors still appear in the report, but it
is not compared with an SRS time threshold. Client-observed timings do not
separate server time from external-service time.

## Commands

From the repository root:

```powershell
python backend/tools/perf/load_25_users.py --self-test
```

The self-test starts a synthetic HTTP server on loopback and never contacts a
project service. It validates the runner mechanics only; it is not performance
evidence for the app.

For an approved live test, set token environment variables in the current shell
or an approved secret store, then run with an external profile path:

```powershell
python backend/tools/perf/load_25_users.py `
  --config C:\path\outside\repo\perf-profile.json `
  --expected-base-url https://<approved-test-host> `
  --allow-test-writes `
  --report C:\path\outside\repo\perf-result.json
```

Omit `--allow-test-writes` only when every step is read-only. The report includes
the target host (not credentials), deployed commit, test data reference/volume,
network and host constraints, run parameters, request/error counts, p50/p95 per
workload group and operation, success/failure rates, and the share of successful
requests completed within each SRS time threshold. Cold starts must be
measured separately; this runner's duration metrics are steady-state
client-observed HTTP timings. Firestore read/write counts must be added from
approved server-side evidence; the HTTP runner cannot infer them.
The command exits non-zero if any unexpected request fails or any assessed SRS
threshold fails; expected HTTP statuses listed in `expectedStatus` are not
counted as failures.
