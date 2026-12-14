# Home Services Marketplace — Quality Gates

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Source baseline:** SRS v2.1, Architecture v1.0.1 EN (especially Sections 20–22), `TASK_REGISTER.md`, `GOVERNANCE.md`, and Implementation Handoff v1.0.1.

> This document consolidates the project's test and release gates. `TASK_REGISTER.md` owns Agent-facing task acceptance criteria and dependencies; the Architecture owns technical validation requirements; the SRS owns user-visible requirements and NFR targets; `GOVERNANCE.md` records shared milestone and ownership policy. This guide does not mark any gate as passed.

## 1. Gate policy

A gate defines technical evidence and readiness boundaries; it is not a human approval step. In the Agent workflow, only applicable checks the Agent can actually execute are mandatory for Agent completion and PR handoff. Checks not executed by the Agent are optional/non-blocking and remain Not Run/Not Verified. This does not authorize bypassing a technical security/architecture guardrail or claiming a gate is satisfied without its evidence.

- Agent workflow completion depends on the Agent-executable checks and evidence. External CI/CD, E2E, physical-device/manual checks, provider-side checks, and third-party reviews that the Agent cannot execute are not mandatory and do not block task handoff. The only required human review is the Team Leader's PR review for PRs authored by other team members.
- A planned task, configuration file, generated test, mock, local build, Git commit, or target date is not proof that a gate passed.
- If an evidenced technical prerequisite is genuinely required for safe dependent implementation/integration, stop only that dependent work. Checks unavailable to the Agent do not block Agent handoff; record them as unverified and do not claim the related integration/release is proven.
- Do not misrepresent results. Run the negative/security/device checks the Agent can execute; checks that require external access, a physical device, manual action, or another person are optional and non-blocking for Agent completion. Record them as Not Run/Blocked/Skipped.
- An Agent must execute relevant checks it can actually run and accurately report results. It cannot claim external/manual checks passed when it did not execute them. No separate team-member approval is required.
- Record failures, skipped checks, environmental limits, unresolved defects, and the exact evidence location.

## 2. Task-level Definition of Done

Before starting or handing off any WBS task, confirm:

1. Exact WBS ID and single human Owner from `TASK_REGISTER.md`.
2. Dependencies and start gate satisfied with evidence.
3. Deliverable, acceptance criteria, and Definition of Done understood.
4. Implementation remains within approved MVP scope and the task/module boundary.
5. Relevant positive, negative, boundary, failure, and conflict tests are added/run.
6. Any integration, device, provider, or manual verification the Agent cannot execute is listed as optional/unverified; it does not block Agent task completion or PR handoff.
7. Diff is reviewed for secrets, privacy, ownership, scope creep, regressions, and prohibited architecture.
8. The Owner receives the Agent's completion report and evidence for final handoff; Team Leader PR review applies only to PRs authored by other team members.

A WBS task does not become Done merely because its target date passed or code was generated.

## 3. API Capability Gate

**Primary WBS:** `SH-API-01` — Capability API contract freeze and OpenAPI baseline (Owner: Fahd).  
**Applies before:** Backend and Flutter implementation proceed in parallel for a capability; dependent integration uses that contract.

### Entry requirements

- Relevant SRS behavior and Architecture ownership boundary identified.
- The capability has an identified human Owner and WBS dependencies.
- Read/write path is known: Flask mutation or approved direct Firestore read/listener.
- Cross-module contract dependencies are identified.

### Required artifacts

- Frozen capability-level request/response DTOs and field validation.
- Success and error response behavior, including consistent field errors and stable error codes.
- Pagination contract for list paths.
- Authentication/authorization expectation and resource ownership/eligibility rules.
- Mutation semantics, including `Idempotency-Key` and Booking `expectedVersion` where applicable.
- OpenAPI document, representative request/response examples, and contract tests.
- No approval or owner sign-off record is required; retain the frozen contract, OpenAPI, examples and Agent-executable validation evidence.

### Shared API decisions already approved

- Base prefix: `/api/v1`.
- Protected requests use `Authorization: Bearer <Firebase ID Token>`.
- Successful response envelope: `data`, optional `pagination`, and `meta.requestId`.
- Error envelope: `error.code`, `error.message`, optional `error.details`, and `meta.requestId`.
- List pagination uses opaque cursors; Firestore cursor fields/document IDs are not exposed as the API contract.
- Mutation replay protection uses `Idempotency-Key`, 24-hour retention, same-key/same-payload replay, same-key/different-payload Conflict, and atomic concurrent duplicate handling.
- Booking Aggregate mutations use `expectedVersion`; initial Booking creation starts at version 1. Version comparison and write are atomic; mismatch returns 409 `VERSION_CONFLICT`.
- Protected operations independently verify token, trusted UserAccount, role, ownership/participation, and current business-state eligibility.

These shared choices do not mean every capability DTO, validation schema, or error mapping is already frozen.

### Exit criteria

- OpenAPI validates.
- Every in-scope capability has a frozen contract or a documented approved direct-read path, verified through Agent-executable inspection/tests where available.
- Flutter and Backend DTOs, error mapping, pagination, and mutation semantics are aligned and validated by Agent-executable checks where available; do not require a separate team-member sign-off.
- No core DTO/error ambiguity remains for the dependent implementation.
- Agent-run contract tests and validation evidence are retained. No capability-owner approval is required.

**Do not proceed:** Do not invent a private endpoint contract or silently let Flutter and Backend implement different DTOs.

## 4. Firestore Security Gate

**Dependency chain:** `SH-DB-01 → SH-SEC-01 → TEST-SEC-01`.  
**Owners in the `TASK_REGISTER.md` baseline:** SH-DB-01 — Amir; SH-SEC-01 — Ramez; TEST-SEC-01 — Ramez.  
**Applies before:** Protected direct Firestore read/listener integration.

### Required artifacts

- Approved Firestore collection/query/read-path mapping and required index manifest for the paths in use.
- Executable Firestore Security Rules.
- Role/resource/action authorization matrix.
- Backend authorization checks for identity, role, account state, ownership, Booking participant access, and current state.
- Repeatable Firebase Emulator setup/fixtures and positive/negative tests.

### Required positive cases

- Authorized Customer accesses only their own permitted data.
- Authorized Provider accesses only their own permitted data and Bookings for which they are a participant.
- Approved read/listener paths work for the intended role/state.
- Valid Backend operations pass the independent Backend authorization checks.

### Required negative cases

- Non-participant cannot read Booking, address, or Booking Chat data.
- Customer/Provider cannot access the other role's private resources.
- Wrong owner, wrong role, invalid account state, and invalid Booking state are denied.
- Direct client business writes are denied.
- Unauthorized media/resource access is rejected by the relevant Backend path.

### Exit criteria

- Rules compile and Emulator positive/negative tests pass.
- Deny cases fail closed.
- Client business writes remain denied.
- Backend authorization tests pass independently of Rules.
- Evidence/report is repeatable locally or in an available execution environment. The Agent runs the checks it can execute; no separate human security-review approval is required under the Agent workflow policy.

**Do not proceed:** File presence or Rules compilation alone does not pass this gate. Do not integrate protected reads before the executable tests pass.

## 5. External Services Gate

**Related WBS:** `POC-HOST-01`, `POC-EMAIL-01`, `POC-FCM-01`, `POC-MEDIA-01`.  
Their Owners in the `TASK_REGISTER.md` baseline are Amir, Ramez, Bilal, and Monir respectively.

Each provider requires a focused proof of concept (PoC) using test identities/data, secure credentials, and the MVP no-billing constraint.

### 5.1 Hosting — `POC-HOST-01`

Required evidence:
- Test Flask deployment reachable over HTTPS.
- Health check works and startup/runtime logs are captured.
- Cold-start measurements and test timestamps recorded.
- Outbound connectivity, process/worker/scheduler limits, persistent storage constraints, and other relevant free-tier limitations evaluated.
- Render Free candidate assessed; PythonAnywhere Free fallback evaluated if required.
- No billing enabled or paid dependency introduced.

Exit: a clear pass/fail recommendation with URL, timestamps, logs, observed limits, and fallback conclusion.

### 5.2 Email / OTP — `POC-EMAIL-01`

Required evidence:
- Authorized test inbox receives the test OTP.
- Sender/domain verification and provider limits are recorded.
- Success and failure behavior are exercised.
- OTP is not exposed in application logs or error output.
- Free-tier suitability and no-billing fit are assessed.
- No production credential is committed.

Exit: retained delivery/failure samples and a verified-or-blocked free-tier conclusion.

### 5.3 FCM — `POC-FCM-01`

Required evidence:
- Android test app registers a device token and physically receives a test push.
- Permission is requested after login with a contextual explanation.
- Denied permission does not trigger automatic repeated prompts on each launch.
- Token registration/update and invalid/unregistered token behavior are recorded.
- Backend is the only business-event sender.
- Send occurs after business commit; failures are logged and do not roll back the business change.
- No queue, outbox, worker, Cloud Function, or scheduled retry is introduced.

Exit: real-device receipt evidence, permission-denial evidence, and token/send outcome evidence.

### 5.4 Storage — `POC-MEDIA-01`

Required evidence:
- Private test bucket / storage path.
- Permitted upload/download with short-lived signed URLs.
- Signed URL expiry behavior checked.
- Unauthorized access is denied.
- Ownership/path policies, quotas, privacy, reliability, and free-tier/no-billing fit recorded.
- File metadata, approved format/size, and Media ownership boundaries respected.

Exit: repeatable upload/download and access-denial evidence, expiry result, and a documented free-tier/privacy conclusion.

**Common rule:** A selected vendor, SDK adapter, mock, or configured test account is not proof of an accepted integration. Verify live provider behavior and current free-tier constraints before calling the gate passed.

## 6. Domain and capability verification gate

Every Backend/Flutter capability must prove its own `TASK_REGISTER.md` acceptance criteria plus its relevant domain invariants.

### Backend domain / API test coverage

- Booking: creation atomicity, mandatory initial offer/appointment, immutable snapshots, minimum Starting Price, first-response lock, allowed/denied transitions, no expiry/deadline, concurrency/version conflicts, idempotency.
- Provider Management: one service, atomic replace, EGP 300 minimum, at least one governorate, no duplicates, working-period validation, future-only effect of edits.
- Discovery: name/service matching, governorate-only filtering, combined AND filters, unrated providers last for rating sort, price sorting, opaque cursor pagination.
- Chat: accepted-only access, participant authorization, text-only, 1,000-character limit, immutable messages, read-only after closure, no chat push.
- Reviews: completed-booking eligibility, one review per Booking, immutable publication, one Provider reply, atomic RatingSummary update, idempotency.
- Notifications: device registration per installation, send after business commit, failure isolation, invalid-token deactivation, technical outcome log, no queue/worker/retry.
- Shared Media: ownership, usage context, file limits, signed URL authorization/expiry, and cleanup eligibility.
- Identity: role fixed at registration, exactly one matching role profile, pending verification blocked from app access, Backend token and ownership checks.

### Flutter unit / Bloc / widget coverage

- Loading, success, empty, validation, network failure, offline/stale, forbidden, and conflict states where applicable.
- Form validation and field-level errors match the approved contract.
- Bloc/Cubit does not claim mutation success before a confirmed Backend response.
- Arabic RTL and approved Design System components remain intact.
- 409 conflict shows latest server state and requires user review; no silent retry/overwrite.
- Direct Firestore read integration uses only the approved allowlist after the Security Gate.

## 7. Offline Gate

**Related WBS:** `FL-OFF-01`, `FL-OFF-02`, `INT-OFF-01`, `TEST-OFF-01`.  
**Owner in the `TASK_REGISTER.md` baseline:** Omnia for all four.

### Entry requirements

- Offline logical schema and lifecycle are aligned with Architecture v1.0.1 Section 22 and the the [Offline & Sync context](modules/cross-cutting/offline-and-sync.md).
- API client and Booking version contracts are available for mutation review.
- Logout retain-vs-clear remains an explicit Project Owner decision; until decided, immediate in-memory/session isolation and `owner_uid` separation are mandatory.

### Required implementation evidence

- Versioned Drift schema and deterministic migrations.
- SQLCipher encryption with Android Keystore-protected key; no plaintext fallback.
- Every cached/draft row is scoped to `owner_uid`; account switch cannot expose prior-account data.
- Draft media remains encrypted in app-private storage.
- Cache TTLs: discovery 15m; provider details/reviews 30m; active Booking 5m; closed history 24h; account/profile 30m; Chat history not cached; drafts have no TTL.
- Refresh on connectivity restoration while active, app resume, screen entry, and pull-to-refresh; deduplicate by cache key.
- Failed read refresh preserves stale cache, marks it stale, and shows last successful sync.
- Drafts remain local and require explicit user submission.
- Before a Booking mutation, current server state/version is refreshed; submit with `expectedVersion` and `Idempotency-Key`.
- 409 retains draft, fetches latest Booking, and requires user review.
- Ambiguous timeout retains draft and original idempotency key; retry is explicit only.
- Connectivity restoration refreshes reads only; it never auto-submits any Booking, Offer, Clarification, Chat, Review, or Provider change.

### Required negative scenarios

- No automatic draft submission on reconnect/app start.
- No offline Booking state mutation.
- No Last Write Wins.
- No hidden background mutation retry.
- No data leakage across account/UID switch.
- No plaintext database fallback if SQLCipher/Keystore cannot initialize.
- No offline Chat history cache.

### Exit criteria

- Drift migrations and local repository/state tests pass.
- SQLCipher/Keystore behavior is verified on supported Android versions.
- UID isolation, cache TTL/fallback/refresh, draft lifecycle, and conflict behavior pass automated tests.
- Physical Android connectivity-switching/device evidence is captured.
- Offline acceptance evidence and its execution results are recorded and included in the handoff/release evidence; no separate team-member review is required.

## 8. Integration and Feature Freeze Gate

**Related tasks:** all required `INT-*` WBS items; exact dependencies and Owners are in `TASK_REGISTER.md`.

Before feature freeze:
- Required Backend and Flutter capabilities are integrated against frozen contracts.
- Integration paths respect Firestore Security, Media, Booking, Chat, Reviews, and Notifications ownership.
- Cross-role Customer/Provider journeys work in a test environment.
- Negative paths are covered (clarification, cancellation eligibility, stale version, unauthorized participant, invalid media, closed chat).
- No new feature scope is introduced during/after the planned Feature Freeze.
- Open high-risk dependencies are recorded with explicit disposition.

`GOVERNANCE.md` records 19 Dec 2026 as the Feature Freeze target. This is a planning date, not proof the gate has passed.

## 9. System Testing Gate

`TASK_REGISTER.md` retains the following test workstream records for planning/ownership traceability. Under the approved Agent Workflow Governance Decision, only checks the Agent can actually execute are mandatory for Agent completion; the other listed workstreams are optional evidence/follow-up and do not block handoff:

| WBS | Test deliverable | Owner | Required evidence |
|---|---|---|---|
| `TEST-UNIT-01` | Backend domain, transaction, API test suite | Fares | Critical positive/negative domain rules, rollback, idempotency, version conflict, validation; CI/test output and critical-domain coverage report. |
| `TEST-SEC-01` | Security Rules + authorization positive/negative suite | Ramez | Repeatable Emulator matrix, allowed/denied cases, denied client business writes, ownership/participant checks. |
| `TEST-OFF-01` | Offline, TTL, Draft and Conflict suite | Omnia | TTL boundaries, refresh deduplication, stale fallback, no auto-send, version conflicts, retained drafts, scenario report. |
| `TEST-E2E-01` | Core Customer and Provider end-to-end journeys | Fahd | Test-environment run, logs/screenshots, seeded accounts, negative branches, Android target result, defect list. |
| `TEST-PERF-01` | 25-concurrent-user performance workload | Amir | Repeatable scripts, test data/environment/run parameters, p50/p95, failures, bottlenecks, SRS acceptance assessment. |
| `TEST-REG-01` | Android, connectivity and regression verification | Aya | Device/API level/RAM/screen/network state, offline indicator, stale cache/draft persistence, crashes/regressions, pass/fail evidence. |

### 9.1 Recommended test pyramid (Agent-executable checks only are mandatory for Agent completion)

- Many deterministic unit/domain tests.
- Backend integration/API tests with Firebase Emulator for Auth/Firestore; mocks/fakes for routine external-service behavior.
- Flutter Repository/Use Case/Mapper tests, Bloc/Cubit tests, and widget tests for key UI states.
- A smaller critical E2E suite is recommended when the Agent can execute it in the available environment; otherwise it is optional and non-blocking.
- Limited real-service smoke tests for Brevo, Supabase Storage, and FCM are optional when they require provider-side access the Agent cannot execute; disclose the unverified behavior.
- Manual/physical Android checks for platform permission, real push receipt, network toggling, install/build, and demo rehearsal are optional when the Agent cannot execute them; disclose the limitation.

### 9.2 Performance acceptance

SRS v2.1 targets under normal connectivity and agreed workload:
- 95% of page/data display operations within 3 seconds.
- 95% of Booking, negotiation, and chat operations within 2 seconds.
- Image-upload time and external-service latency are excluded from the stated operation target.

`TASK_REGISTER.md` / Architecture performance design:
- Representative workload up to 25 concurrent users.
- Mix: 10 Discovery, 8 Booking/Negotiation, 4 Chat, and 3 Booking details/history.
- Measure cold starts separately.
- Run in representative non-production environment with safe test data; record p50/p95, error/failure rates, environment limitations and bottlenecks.
- Do not run destructive load against Production.

### 9.3 Android/device and network matrix

Test at least:
- Android 10 / API 29 or later, with the 3 GB RAM reference support baseline; include a newer device.
- Multiple screen sizes and Arabic RTL.
- Wi-Fi and mobile data.
- Weak/intermittent connectivity, disconnect/reconnect, offline cache, unsent drafts, refresh, and conflicts.
- Physical notification permission and push receipt behavior where required.

## 10. Release Gate

**Related WBS:** `REL-01` (Owner: Amir), `REVIEW-01` (Owner: Fahd), `READY-01` (Owner: Omnia).

### Agent workflow completion and `REL-01`

- The Agent runs the applicable checks it can execute with the available repository, tools, permissions, test data and non-production environment.
- TEST-PERF, TEST-REG, TEST-E2E, external CI/CD, physical-device/manual and provider-side checks that the Agent cannot execute are optional/non-blocking for Agent completion and PR handoff.
- Record unexecuted checks as Not Run / Not Available / Not Verified with the reason. Never claim they passed or fabricate evidence.
- Use a non-production environment for any check the Agent actually runs. Do not perform deployments or privileged live operations without the required explicit authorization.

### Available Release Candidate evidence

- Record reachable HTTPS Backend and health/log results only when the Agent actually performs the authorized check.
- Document environment/configuration, secrets handling and rollback/redeploy notes from available evidence.
- Record build/backend identifiers and deployment evidence only when verified.
- No committed secrets.
- Non-Agent-executable test reports are not mandatory Agent-handoff prerequisites. Their absence is a disclosed limitation, not a Passed result or proof of release readiness.

### Final evidence report — `REVIEW-01`

- Prepare the defect/readiness report from evidence actually available to the Agent.
- List critical/high defects, exceptions and non-blocking issues with their status and disposition; do not infer that none exist when the relevant checks were not run.
- Disclose unavailable E2E, performance, regression, physical-device or external validation as Not Run/Not Verified.
- Confirm scope against SRS v2.1 and Scope Baseline v1.1; confirm no Firebase Blaze/Billing dependency.
- Any release Go/No-Go is a separate release decision, not an additional human review or Agent-handoff approval gate.

### Usable MVP handoff — `READY-01`

The intended handoff includes available evidence for:
- Installable APK and build/version identifier.
- Reachable test Backend and health check.
- Prepared Customer/Provider demo accounts and seeded data, transferred securely.
- Core journey evidence where the Agent can execute it; otherwise disclose the unverified portions.
- Test reports and known limitations.
- Setup/run quick guide and deployment/restart/rollback information.

A successful build alone is not a usable MVP handoff; equally, unavailable external checks do not block the Agent's own task/PR handoff.

## 11. Evidence format

Every gate/task evidence report should identify:

| Field | Required content |
|---|---|
| WBS / Gate | Exact task and gate name. |
| Human Owner | Single named Owner from `TASK_REGISTER.md`. |
| Build / commit | Commit SHA, app version/build ID, or API deployment identifier relevant to the run. |
| Environment | Emulator/device, Android version, backend URL/environment, Firebase project/emulator, provider test account (never secret). |
| Command / scenario | Exact executed command or manual scenario. |
| Result | Pass/fail/blocked/not run, exit code, test counts, skipped cases. |
| Artifacts | Logs, screenshots, test report, performance output, PoC notes, timestamps. |
| Limitations | Unavailable device/service, mock-only coverage, environmental constraints, flaky tests. |
| Defects | Severity, reproduction, affected WBS, Owner and disposition. |
| Human decision | Escalated only to the Team Leader when an actual unresolved project-level decision requires it. No other team-member approval is required. |

Use only these statuses:
- Not Started
- In Progress
- Implemented — Not Verified
- Verified — Evidence Available
- Blocked
- Task acceptance: Accepted by Human Owner only after Agent-required work and handoff are complete and the Owner submits the PR.
- PR review: Not Required (Team Leader-authored), Pending Team Leader Review, Changes Requested, Accepted by Team Leader Review, or Merged.
- Gate status: Not Satisfied, Partially Satisfied, Not Verified, or Gate Satisfied based on actual technical evidence only.

## 12. Source references

- Architecture v1.0.1 EN: Sections 20–22, especially 21.1–21.3 and 22.5–22.6.
- SRS v2.1: NFR performance, reliability, security/privacy, Offline, requirements and Booking flows.
- [`TASK_REGISTER.md`](TASK_REGISTER.md): WBS task records and task-level acceptance.
- [`GOVERNANCE.md`](GOVERNANCE.md): shared ownership rules, schedule assumptions, start rules and milestones.
- [`modules/cross-cutting/offline-and-sync.md`](modules/cross-cutting/offline-and-sync.md): Offline cache, drafts, TTL and conflict design.
- [`CODEX_PLAYBOOK.md`](CODEX_PLAYBOOK.md): Codex testing/review capabilities, prompts and manual verification boundaries.
- Implementation Handoff v1.0.1: Sections 5–9 (Mandatory Gates, Owner/Review, Offline, Release).
- See [START_HERE.md](START_HERE.md), [ARCHITECTURE_GUARDRAILS.md](ARCHITECTURE_GUARDRAILS.md), [ENGINEERING_STANDARDS.md](ENGINEERING_STANDARDS.md), and [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md).


## Agent Workflow Governance Decision — 14 December 2026

This policy is the approved team-wide interpretation for Agent execution, human review, task handoff, and quality evidence. If older Agent-workflow wording in this file conflicts with this section, this section takes precedence. It does not silently amend product requirements, SRS/Architecture behavior, WBS scope, or security boundaries.

### 1. The only required human PR review

- The only mandatory human review in the team delivery workflow is the Team Leader / Technical Lead review of PRs authored by other team members.
- For a PR authored by a team member other than the Team Leader, the Agent must request the Team Leader's GitHub review (Fahd74). The PR remains pending that review before it is treated as technically reviewed/ready for merge.
- For a PR authored by the Team Leader (Fahd74), no reviewer is requested, no second reviewer is required, and no separate human PR approval is expected. The Team Leader is the author and final reviewer of that PR.
- Do not request review, approval, sign-off, or confirmation from any other team member for API contracts, DTOs, database design, security design, cross-module integration, UI, test results, or other technical decisions. The Agent must use the approved sources, inspect the implementation, explain its reasoning, and record material assumptions or conflicts.
- The Team Leader remains the only person from whom a project-level decision or explicit authorization may be requested when an actual unresolved decision or privileged operation requires it. This is not a reason to seek routine approval for implementation details already covered by approved sources.

### 2. Agent-executable verification only

- The Agent must run the relevant tests, static checks, builds, and code/diff reviews that it can actually execute with the available repository, tools, environment, permissions, and test data.
- A check that the Agent cannot execute itself is not a mandatory Agent-completion or handoff blocker. Examples include unavailable CI/CD pipelines, external E2E platforms, physical-device/manual checks, third-party dashboards, provider-side verification, or reviews requiring an external person/tool.
- Record every relevant check accurately as Passed, Failed, Blocked, Skipped, or Not Run, including the command/environment and reason where applicable. Never claim a check passed unless the Agent actually ran it and observed the result.
- Do not create a new human approval dependency merely because an external check or review is unavailable. List it as a limitation or optional follow-up when useful; it does not prevent the Agent from completing its own work and preparing the PR.
- This rule governs the Agent workflow and its completion claims. It does not rewrite product behavior or make an unverified external integration safe to claim as working. The Agent must clearly disclose what remains unverified and must not claim production/release readiness where the authoritative release requirements are not evidenced.

### 3. No additional team-member approvals

- No task, dependency, technical contract, quality record, or gate may require a separate approval/review from a capability owner, database owner, security owner, Flutter consumer, or any other team member beyond the Team Leader PR review described above.
- Task Owners remain accountable for their assigned work and must complete their own final handoff. Owner handoff is a delivery declaration, not an additional peer-review gate.
- A team member may contribute evidence or perform work for another task when the Owner/Team Leader has assigned or accepted that contribution; record who performed it and reuse valid evidence. Do not seek a ceremonial approval from the original Owner solely to validate that contribution.
- Keep task status, PR review status, and gate/evidence status distinct. A PR review by the Team Leader does not automatically prove every test or release gate passed; equally, an unavailable non-Agent check does not block Agent handoff under this policy.
