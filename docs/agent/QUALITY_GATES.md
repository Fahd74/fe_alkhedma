# Home Services Marketplace — Quality Gates

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Source baseline:** SRS v2.1, Architecture v1.0.1 EN (especially Sections 20–22), `TASK_REGISTER.md`, `GOVERNANCE.md`, and Implementation Handoff v1.0.1.

> This document consolidates the project's test and release gates. `TASK_REGISTER.md` owns Agent-facing task acceptance criteria and dependencies; the Architecture owns technical validation requirements; the SRS owns user-visible requirements and NFR targets; `GOVERNANCE.md` records shared milestone and ownership policy. This guide does not mark any gate as passed.

## 1. Gate policy

A gate is a mandatory prerequisite, not a calendar milestone or a checklist that can be waived by an Agent.

- A gate passes only when its required artifacts and evidence exist, the evidence is relevant to the current build/environment, and the responsible human Owner/reviewer accepts it.
- A planned task, configuration file, generated test, mock, local build, Git commit, or target date is not proof that a gate passed.
- If a required dependency or gate is not evidenced, stop the dependent work/integration. Independent work may continue only when it does not rely on the blocked boundary.
- Do not lower an acceptance criterion or skip a required negative/security/device test to make a report appear green.
- An Agent can prepare/run tests and recommend a result; it cannot approve its own work or accept a gate on behalf of the human Owner.
- Record failures, skipped checks, environmental limits, unresolved defects, and the exact evidence location.

## 2. Task-level Definition of Done

Before starting or handing off any WBS task, confirm:

1. Exact WBS ID and single human Owner from `TASK_REGISTER.md`.
2. Dependencies and start gate satisfied with evidence.
3. Deliverable, acceptance criteria, and Definition of Done understood.
4. Implementation remains within approved MVP scope and the task/module boundary.
5. Relevant positive, negative, boundary, failure, and conflict tests are added/run.
6. Required integration, device, provider, or manual verification is complete—or explicitly marked Not Run / Blocked.
7. Diff is reviewed for secrets, privacy, ownership, scope creep, regressions, and prohibited architecture.
8. Human Owner and required reviewer have enough evidence to accept or reject the task.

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
- Approval / owner record for the contract freeze.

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
- Every in-scope capability has a frozen contract or a documented approved direct-read path.
- Flutter and Backend agree on DTOs, error mapping, pagination, and mutation semantics.
- No core DTO/error ambiguity remains for the dependent implementation.
- Contract tests and approval evidence are retained.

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
- Evidence/report is repeatable locally or in CI and is reviewed by the human security reviewer.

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
- Offline acceptance evidence is reviewed by the human Owner and included in release evidence.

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

`TASK_REGISTER.md` assigns the major system-test tasks as follows:

| WBS | Test deliverable | Owner | Required evidence |
|---|---|---|---|
| `TEST-UNIT-01` | Backend domain, transaction, API test suite | Fares | Critical positive/negative domain rules, rollback, idempotency, version conflict, validation; CI/test output and critical-domain coverage report. |
| `TEST-SEC-01` | Security Rules + authorization positive/negative suite | Ramez | Repeatable Emulator matrix, allowed/denied cases, denied client business writes, ownership/participant checks. |
| `TEST-OFF-01` | Offline, TTL, Draft and Conflict suite | Omnia | TTL boundaries, refresh deduplication, stale fallback, no auto-send, version conflicts, retained drafts, scenario report. |
| `TEST-E2E-01` | Core Customer and Provider end-to-end journeys | Fahd | Test-environment run, logs/screenshots, seeded accounts, negative branches, Android target result, defect list. |
| `TEST-PERF-01` | 25-concurrent-user performance workload | Amir | Repeatable scripts, test data/environment/run parameters, p50/p95, failures, bottlenecks, SRS acceptance assessment. |
| `TEST-REG-01` | Android, connectivity and regression verification | Aya | Device/API level/RAM/screen/network state, offline indicator, stale cache/draft persistence, crashes/regressions, pass/fail evidence. |

### 9.1 Required test pyramid

- Many deterministic unit/domain tests.
- Backend integration/API tests with Firebase Emulator for Auth/Firestore; mocks/fakes for routine external-service behavior.
- Flutter Repository/Use Case/Mapper tests, Bloc/Cubit tests, and widget tests for key UI states.
- A smaller critical E2E suite that includes negative, authorization, conflict, and failure scenarios, not happy paths only.
- Limited real-service smoke tests for Brevo, Supabase Storage, and FCM before release.
- Manual/physical Android checks for platform permission, real push receipt, network toggling, install/build, and demo rehearsal where specified.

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

### Before `REL-01`

All required system-testing results must be recorded, including TEST-UNIT, TEST-SEC, TEST-OFF, TEST-PERF, TEST-REG, and TEST-E2E. Use the already prepared non-production environment from `SH-INFRA-01`; do not treat final RC deployment as a prerequisite for performance testing.

### Release Candidate exit evidence

- Reachable HTTPS Backend and passed health/log checks.
- Documented environment/configuration, secrets handling, and rollback/redeploy notes.
- Build/backend identifiers and deployment evidence.
- No committed secrets.
- All required system-test reports are available and reviewed.

### Final Go/No-Go — `REVIEW-01`

- No unresolved critical/high defects.
- All exceptions and non-blocking defects are explicit, with Owner and disposition.
- E2E, security, Offline, performance, regression, and device evidence reviewed.
- Scope still matches SRS v2.1 and Scope Baseline v1.1.
- No Firebase Blaze/Billing dependency.
- Fahd records the final human Go/No-Go decision.

### Usable MVP handoff — `READY-01`

The intended handoff includes:
- Installable APK and build/version identifier.
- Reachable test Backend and health check.
- Prepared Customer/Provider demo accounts and seeded data, transferred securely.
- Rehearsed core journey: registration/login → Provider setup → Discovery → Booking/offer → negotiation/clarification → Accepted → chat → completion → review.
- Test reports and known limitations.
- Setup/run quick guide and deployment/restart/rollback information.

A successful build alone is not a usable MVP handoff.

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
| Human decision | Reviewed/accepted/rejected by the appropriate Owner/reviewer. |

Use only these statuses:
- Not Started
- In Progress
- Implemented — Not Verified
- Verified — Evidence Available
- Blocked
- Accepted by Human Owner / Reviewer

## 12. Source references

- Architecture v1.0.1 EN: Sections 20–22, especially 21.1–21.3 and 22.5–22.6.
- SRS v2.1: NFR performance, reliability, security/privacy, Offline, requirements and Booking flows.
- [`TASK_REGISTER.md`](TASK_REGISTER.md): WBS task records and task-level acceptance.
- [`GOVERNANCE.md`](GOVERNANCE.md): shared ownership rules, schedule assumptions, start rules and milestones.
- [`modules/cross-cutting/offline-and-sync.md`](modules/cross-cutting/offline-and-sync.md): Offline cache, drafts, TTL and conflict design.
- [`CODEX_PLAYBOOK.md`](CODEX_PLAYBOOK.md): Codex testing/review capabilities, prompts and manual verification boundaries.
- Implementation Handoff v1.0.1: Sections 5–9 (Mandatory Gates, Owner/Review, Offline, Release).
- See [START_HERE.md](START_HERE.md), [ARCHITECTURE_GUARDRAILS.md](ARCHITECTURE_GUARDRAILS.md), [ENGINEERING_STANDARDS.md](ENGINEERING_STANDARDS.md), and [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md).


## Controlling Agent Workflow Policy — 14 December 2026

This section records the Project Owner / Team Leader's approved workflow decision and takes precedence over any older, conflicting Agent-facing wording in this file or another `docs/agent/**` file. It does not amend product requirements, MVP scope, architecture, or the WBS itself.

### Human review and decision authority

- The only required human PR review is the Team Leader's review of PRs authored by other team members. The Agent must request the Team Leader (`Fahd74`) as reviewer on those PRs and verify the request.
- A PR authored by the Team Leader requires no reviewer request and no separate PR review. The Team Leader may approve/merge their own PR under the established repository exception.
- No other teammate's review, approval, sign-off, domain-owner confirmation, dependency-owner approval, or team decision may be requested or treated as a workflow prerequisite. Escalate human decisions only to the Team Leader.
- A task Owner remains accountable for their assigned implementation and final handoff, but is not an additional reviewer/approver gate. Do not block work waiting for a non-Leader teammate's approval.
- Preserve the agreed `Accepted by Human Owner` meaning: after all Agent-required implementation, Agent self-review, Agent-executable required tests, and the Agent handoff report are complete, the human task Owner's final handoff and PR submission records Owner acceptance. This is a handoff/acceptance event, not an extra review request. For a Team-Leader-authored PR, no separate PR reviewer stage follows. For another member's PR, the Team Leader's PR review is the only required human review.
- If the Team Leader requests changes, the Agent addresses the findings, reruns affected Agent-executable checks, and updates the same PR. Do not solicit another teammate's approval.

### Agent-executable verification only

- Mandatory Agent verification consists of the applicable checks/tests the Agent can actually execute with the available repository, tools, permissions, and non-production environment, plus the task's implementation review and self-review.
- Tests, reviews, and operational checks that the Agent does not execute are not automatic prerequisites for Agent completion or Owner handoff. Examples include externally operated CI/CD, full E2E runs, physical-device/manual checks, external service sign-offs, deployment validation, and other checks unavailable to the Agent.
- Record every applicable unexecuted check honestly as `Not Run`, `Not Available`, or `Not Verified`, with the reason and any known limitation. Never mark it Passed, imply it was performed, or fabricate evidence.
- An unexecuted external check alone does not block Agent completion, Owner acceptance, PR creation, or the Agent's handoff. Do not wait for external test results or another teammate to perform them unless the Team Leader explicitly makes a specific check a required condition.
- The Team Leader may explicitly designate an additional test, external validation, review, or decision as mandatory. Only then does it become a blocker, and the Agent must identify the exact instruction and missing evidence.
- Keep Quality Gate status separate from Task, PR, and Owner-acceptance status. Record unperformed external gate evidence as pending/not verified; do not claim the gate passed. Do not independently demand a non-Leader approval to close it. Escalate any gate decision that genuinely requires human judgment to the Team Leader.

### Required completion and reporting

- Complete all applicable Agent implementation work, Agent self-review, and Agent-executable tests; record exact commands, environment, date, result, details, evidence, and executor. Report external/manual checks that were not run without treating them as automatic blockers.
- Do not add approval steps for module owners, dependency owners, peer reviewers, or other teammates. The Team Leader is the sole human decision and review authority in this workflow.
- Gate evidence must distinguish Agent-executable checks from external/manual checks. Only checks actually executed by the Agent are mandatory by default for Agent completion; unexecuted external checks remain Not Run/Not Verified and do not automatically block task handoff.
- A Gate must not demand sign-off from a module owner, dependency owner, or teammate. Any required human judgment or explicit exception is escalated only to the Team Leader. Do not mark a Gate passed without its defined evidence; non-blocking Not Verified status is not a Passed status.
