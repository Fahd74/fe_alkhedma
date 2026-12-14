# Home Services Marketplace — Open Decisions & Validation Register

**Status:** Approved / Active (register baseline)  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Source snapshot:** Handoff Pack README v1.2 (07 Dec 2026), Architecture v1.0.1 EN (07 Dec 2026), Task Board v1.2 Reconciled, Implementation Handoff v1.0.1.

> This register distinguishes unresolved human decisions from technical work that has an approved design but still needs implementation or evidence. It records the source-pack snapshot; it is not a live tracker. Update entries only from current evidence and explicit approvals. Never turn a selected direction into a verified integration, or a planned target date into a completed task.

## 1. How to read this register

### 1.1 Status categories

| Status | Meaning | What an Agent may do |
|---|---|---|
| **OPEN — Project Owner decision** | A policy/product decision has not been made. | Preserve safe invariants; do not choose either policy. Escalate before implementing behavior that depends on the choice. |
| **OPEN — technical contract/design** | A technical artifact or detailed design is not frozen. | Continue independent work; do not implement dependent capabilities against invented contracts. |
| **APPROVED DESIGN — implementation pending** | The intended design is selected/approved, but code/schema/migrations/tests remain. | Implement within the approved boundary and task; retain required tests/evidence. |
| **OPEN — implementation validation** | A design exists, but executable artifacts or evidence are incomplete. | Complete the specified WBS deliverable and gate; do not claim the gate passed. |
| **NOT VERIFIED / NOT TESTED** | No successful current proof is recorded in the source snapshot. | Run the named PoC/test in a safe non-production environment; report actual result. |
| **ADMIN REVIEW PENDING** | Document control/sign-off remains; approved requirements are not reopened by that status. | Continue using the current requirements unless a formal version/change says otherwise. |
| **Historical snapshot** | A statement was true when a dated pack was prepared, but is not a live status. | Inspect current repo/service/task evidence before relying on it. |

### 1.2 Rules

- The SRS v2.1 records that functional behavior decisions are settled and Section 15 contains technical design/implementation selections, not unresolved functional behavior.
- The Scope Baseline v1.1 defines current MVP scope and Production-only treatment.
- Architecture v1.0.1 is a living technical baseline. Its status legend in Section 21.1 differentiates approved design from implementation pending, open validation, not verified/not tested, and administrative review.
- Task Board v1.2 is the execution register. Exact WBS Owners, dependencies, deliverables, and acceptance criteria must be checked there before action.
- This file cannot approve a new product/architecture decision, reassign a WBS task, or mark a task complete.
- A completed PoC closes only the specific validation it covers; it does not automatically close other tasks or release gates.

### 1.3 Locked MVP constraint — not an open decision

**Firebase Spark only. No Firebase Blaze, Firebase Billing account, or required paid Firebase dependency is permitted for the MVP.** The handoff and Scope Baseline treat this as a fixed constraint, not an unresolved option. If a proposed service or feature requires a paid Firebase tier, do not enable it; stop and propose a compliant alternative for human approval.

## 2. OPEN — Project Owner decision

### DEC-01 — Logout retain-vs-clear policy for encrypted local cache and drafts

| Field | Current record |
|---|---|
| Status | **OPEN — Project Owner decision** |
| Decision needed | After logout/account switch, should the previous account's encrypted on-disk cache/drafts be retained in its isolated namespace or cleared? |
| Approved invariants | Immediate in-memory/session isolation; every cache/draft belongs to `owner_uid`; a different UID must never access previous-account data; no passwords, OTPs, ID/refresh tokens or service credentials in Drift. |
| Not approved | Automatic destructive deletion policy; indefinite retention policy. |
| Affected area | Flutter Offline & Sync, local database, account/session boundary and privacy. |
| Related WBS | `FL-OFF-01`, `FL-OFF-02`, `INT-OFF-01`, `TEST-OFF-01` (Task Board v1.2 lists Omnia as Owner). |
| Decision authority | Project Owner. |
| Safe interim rule | Lock old-account data immediately and isolate by UID. Do not delete it automatically or expose it to the next account until the policy is approved. |

**Agent instruction:** Do not decide retain-vs-clear on behalf of the Project Owner. Do not block independent encryption, UID-keying, and session-isolation work that does not require choosing the retention policy.

## 3. OPEN — technical contract / design

### TECH-01 — Capability API contracts and OpenAPI freeze

| Field | Current record |
|---|---|
| Status | **SH-API-01 ACCEPTED BY HUMAN OWNER — API CAPABILITY GATE OPEN** |
| Shared baseline completed by SH-API-01 | `/api/v1`; success/error envelopes with `meta.requestId`; opaque cursor pagination (default 20, maximum 50); `Idempotency-Key` same-key/same-canonical-payload replay, different-payload `409 IDEMPOTENCY_KEY_REUSED`, atomic duplicate handling and 24-hour retention; Booking `expectedVersion`, initial version 1, atomic comparison/write and `409 VERSION_CONFLICT`; Firebase Bearer authentication and standard HTTP error envelope/status mapping. |
| Evidence | Owner handoff / merged PRs [#3](https://github.com/Fahd74/fe_alkhedma/pull/3), [#15](https://github.com/Fahd74/fe_alkhedma/pull/15), and [#20](https://github.com/Fahd74/fe_alkhedma/pull/20). PR #15 records OpenAPI 3.1 validation, JSON Schema example validation, 6/6 contract tests, and shared invariants across 50 operations. |
| Owner decision | Under the approved acceptance rule, Fahd's final Owner handoff and submission of the SH-API-01 PR constitute `Accepted by Human Owner` for the shared-baseline scope. This does not imply capability-owner approvals or API Capability Gate passage. |
| Remaining | Create/track follow-up work for capability-owner review of endpoint DTOs, field-level validation, authorization, errors, idempotency coverage and list ordering/limits; obtain Flutter consumer agreement through `SH-API-02` (Owner: Omnia); resolve endpoint-specific details flagged below. These follow-ups do not revoke SH-API-01 Owner acceptance, but the API Capability Gate remains OPEN until all required reviews are recorded. |
| Related WBS | `SH-API-01` (Owner: Fahd); affected capability WBS dependencies per Task Board. |
| Gate | API Capability Gate. |
| Decision/review | Shared baseline: Fahd / `SH-API-01`. Capability-specific contracts: the owner of each listed Backend task. Flutter agreement: Omnia / `SH-API-02`. |

**Capability-owner review assignments**

| Owner | Related WBS contracts to review |
|---|---|
| Ramez | `BE-AUTH-01`, `BE-ACCOUNT-01`, `BE-CHAT-01`, `BE-NOTIF-01` |
| Amir | `BE-PROV-01`, `BE-DISC-01`, `BE-MEDIA-01` |
| Fares | `BE-BOOK-01`, `BE-BOOK-02`, `BE-BOOK-03`, `BE-REV-01` |
| Omnia (Flutter consumer alignment) | `SH-API-02` |

**Known endpoint-detail topics for owner review**

- Auth / Accounts (Ramez): endpoint DTOs and public errors/validation; account/profile projections, writable fields and field-level authorization; confirm registration request aligns with Architecture §17.13.
- Provider Management / Discovery (Amir): field validation and error mapping; per-list filters, ordering/tie-breakers, cursor behavior and whether every reference-data list needs pagination; Provider/Media boundary.
- Booking / Negotiation / Lifecycle (Fares): request/response fields and validation for each command; operation-specific error codes and authorization; idempotency-required command coverage; active/history/schedule/offer/clarification/proposal ordering and page behavior. Booking expectedVersion rules are shared and already documented, but command coverage needs owner confirmation.
- Chat (Ramez): send/read payload validation, Accepted/participant eligibility, cursor ordering and limits, and explicit confirmation that Chat is an independent Aggregate without Booking `expectedVersion`.
- Reviews (Fares): publish/reply/list DTOs, eligibility and error mapping, review ordering/pagination, and independent duplicate-protection semantics.
- Shared Media / Devices (Amir / Ramez): upload-session and completion DTO validation, failure mapping, deletion semantics, device token registration/deactivation fields and retry/idempotency requirements.

Do not infer owner approval from PR existence, test success, or the current endpoint catalog. Add a dated owner decision/review link for each capability before closing TECH-01.

**Agent instruction:** Do not invent DTOs or endpoint behavior where the contract is not frozen. Implement a dependent capability only after its required contract is available and accepted.

### TECH-02 — Firestore field catalogue, final composite indexes, and query verification

| Field | Current record |
|---|---|
| Status | **OPEN — implementation validation; SH-DB-01 Owner acceptance pending** |
| Designed | Collection/document mapping, key conventions, relationships and major query/read paths are documented in Architecture v1.0.1 Section 18. |
| Remaining | Final implementation field catalogue, complete composite-index manifest and representative production-like query tests in Emulator/test project. |
| Related WBS | `SH-DB-01` (Owner: Amir) and consuming Backend query tasks. |
| Gate | Database/query validation prerequisite for protected integration. |

**Evidence update — 13 December 2026 (reported by Fahd):**

- The seed script was updated to parse fixture JSON timestamps as strings (`ConvertFrom-Json -DateKind String`), preventing PowerShell from converting ISO timestamps to local `DateTime` values.
- On PowerShell 7.7.1 with the Firestore Emulator at `127.0.0.1:8080`, `pwsh -File .\tools\seed_firestore_emulator.ps1` succeeded and seeded 11 fixture documents.
- `pwsh -File .\tools\test_firestore_queries.ps1` passed for Customer Active Bookings, Provider Booking Requests, Provider Schedule month filtering/order, and Booking History participant/status/order.
- `corepack pnpm dlx firebase-tools@15.39.0 firestore:indexes --project alkhedma-test --pretty` reported 12 compound indexes, all `[READY]`, and no field overrides.
- The command output was supplied in the task conversation; a separate saved test report was not provided. Cloud index readiness was directly shown by the CLI output.

**Still open / deferred:**

- Review commit 6 and repeat the seed to confirm repeatability are deferred until after `POC-HOST-01`, at Fahd's request.
- Final implementation field catalogue and comparison of the deployed index definitions against the approved manifest still need explicit closure evidence.
- Amir, the `SH-DB-01` Owner, must review the task evidence and decide acceptance. This evidence update does not mark the WBS task accepted or close the database/query gate.

**Agent instruction:** Reuse the Architecture/Task Board mapping. Do not introduce a competing collection/field/index naming model; record any true gap against the exact query/task.

## 4. OPEN — security implementation and validation

### SEC-01 — Executable Firestore Security Rules and authorization evidence

| Field | Current record |
|---|---|
| Status | **OPEN — security gate** |
| Designed | Authorized client read/listener allowlist and security principles are documented. |
| Remaining | Dependency/gate records, review of the Discovery query shape, and human security review. Firestore Emulator tests pass 10/10 after the Customer read-policy update; Backend authorization helpers are implemented and their 12/12 unit tests pass. |
| Resolved decision (14 Dec 2026) | The Project Owner approved Customer reads of the complete Booking document, including its embedded full address. Architecture §12.3 and the SH-SEC-01 matrix were updated; role-specific ownership continues to deny unrelated accounts. |
| Related WBS | `SH-SEC-01` (Owner: Ramez), then `TEST-SEC-01` (Owner: Ramez); `SH-DB-01` (Amir) is a predecessor. |
| Gate | Firestore Security Gate. |
| Required boundary | Client business writes are denied. Backend independently verifies token, role, ownership/participation and state. |

**Agent instruction:** Do not integrate protected direct Firestore reads/listeners before the executable Rules positive/negative tests pass. Do not use Admin credentials in Flutter.

## 5. NOT VERIFIED — external services

### EXT-01 — Supabase Storage Free: privacy, policies, signed URLs and free-tier proof

| Field | Current record |
|---|---|
| Status | **NOT VERIFIED** |
| Selected direction | Supabase Storage Free for MVP; Flutter compresses; Flask validates and mediates signed upload/download URLs. |
| Remaining | Private bucket/path policies, owner/participant authorization, signed URL lifetime/expiry/renewal, unauthorized denial, cleanup behavior, quotas, privacy, reliability and no-billing evidence. Exact compression parameters also remain to test. |
| Related WBS | `POC-MEDIA-01` (Owner: Monir); `BE-MEDIA-01` (Owner: Amir) and `FL-MEDIA-01` / `INT-MEDIA-01` per Task Board. |
| Gate | External Services Gate / Media integration prerequisite. |

Do not report a successful Storage integration based on SDK setup, mocks, or a successful local file selection.

### EXT-02 — Brevo email OTP delivery and free-tier proof

| Field | Current record |
|---|---|
| Status | **NOT VERIFIED** |
| Approved design | Flask-generated custom OTP; Backend-only HMAC/hash secret (pepper); Brevo through an email provider adapter. |
| Approved OTP policy | Separate Email Verification / Password Reset purposes; six numeric digits; five-minute validity; single use; resend after 60 seconds; maximum five messages/hour/email/purpose; maximum five attempts per code; new code invalidates the previous code. |
| Remaining | Sender/domain setup, delivery to an authorized test inbox, success/failure handling, provider rate limits, free-tier suitability, and secret-safe logging. |
| Related WBS | `POC-EMAIL-01` (Owner: Ramez); `BE-AUTH-01` follows its dependency. |
| Gate | External Services Gate / Authentication prerequisite. |

OTP policy parameters are approved; provider deliverability and free-tier proof are not. Do not reopen the OTP policy without an explicit decision.

### EXT-03 — FCM physical delivery, token lifecycle and Android permission PoC

| Field | Current record |
|---|---|
| Status | **NOT VERIFIED** |
| Approved design | Backend direct best-effort FCM after business commit; separate technical outcome log; failure does not roll back business state; invalid/unregistered tokens are deactivated immediately; no Queue/Outbox/Worker/scheduled retry. |
| Remaining | Physical Android receipt; device token registration/update/deactivation; failed-send behavior; permission after login with contextual explanation; no automatic repeated prompt after denial. |
| Related WBS | `POC-FCM-01` (Owner: Bilal); `BE-NOTIF-01` (Owner: Ramez); Flutter notification task(s) per Task Board. |
| Gate | External Services Gate / Notification integration. |

Do not change the approved notification architecture to add a retry queue or worker to compensate for an unverified PoC.

### EXT-04 — Backend hosting candidate and free-tier behavior

| Field | Current record |
|---|---|
| Status | **NOT VERIFIED** |
| Candidate | Render Free is the primary testing candidate; PythonAnywhere Free is the fallback. |
| Remaining | HTTPS reachability, health check, cold-start timings, outbound connectivity, process/worker/scheduler limits, runtime constraints and recommendation. |
| Related WBS | `POC-HOST-01` (Owner: Amir), followed by `SH-INFRA-01` as defined by Task Board. |
| Gate | External Services Gate / infrastructure prerequisite. |

Do not claim a final production hosting selection from the candidate designation alone. Keep all MVP choices within the no-billing constraint.

## 6. APPROVED DESIGN — implementation pending / NOT TESTED

### OFF-01 — Drift, SQLCipher, Keystore and account isolation

| Field | Current record |
|---|---|
| Status | **APPROVED DESIGN — implementation and verification pending** |
| Approved design | SQLite via Drift; SQLCipher encryption; Android Keystore-protected key; owner-scoped cache/drafts; no plaintext fallback; schema versioning and tested migrations. |
| Remaining | Final SQL column types/indexes/constraints; deterministic migrations; encryption/key handling; encrypted draft media; UID isolation and physical Android compatibility proof. |
| Related WBS | `FL-OFF-01` (Owner: Omnia); `FL-OFF-02`, `INT-OFF-01`, `TEST-OFF-01` follow. |
| Gate | Offline Gate. |

This is not an open technology choice: SQLCipher + Android Keystore is selected. Implementation and verification are still required.

### OFF-02 — Cache refresh, drafts and stale-version conflict flow

| Field | Current record |
|---|---|
| Status | **DESIGN BASELINE — implementation pending** |
| Approved behavior | Per-type TTL; refresh on connectivity restoration while active, app resume, screen entry and pull-to-refresh; deduplicate by cache key; stale cache remains read-only; drafts require explicit submission; 409 requires user review; no automatic mutation replay or Last Write Wins. |
| Remaining | Refresh coordinator, TTL boundaries, stale fallback, draft lifecycle, media retention, idempotency retry handling, conflict UI/state, deterministic race/timeout tests, and physical connectivity tests. |
| Related WBS | `FL-OFF-02`, `INT-OFF-01`, `TEST-OFF-01` (Owner: Omnia in Task Board v1.2). |
| Gate | Offline Gate. |

Do not treat the selected design as already implemented. Do not auto-submit drafts or automatically retry uncertain mutations.

## 7. NOT TESTED — system, device and release evidence

### TEST-01 — 25-user performance report

| Field | Current record |
|---|---|
| Status | **NOT TESTED** |
| Required workload | Up to 25 concurrent users: 10 Discovery, 8 Booking/Negotiation, 4 Chat, 3 Booking details/history. Measure cold starts separately. |
| SRS targets | 95% page/data display operations within 3 seconds; 95% Booking/negotiation/chat operations within 2 seconds under normal connectivity and agreed workload; image upload and external-service latency excluded from operation target. |
| Evidence | Non-production environment, data set, run parameters, p50/p95, failures, bottlenecks, environmental limits, and failed-threshold Owner/fix/retest disposition. |
| Related WBS | `TEST-PERF-01` (Owner: Amir), requires `SH-INFRA-01` and relevant capability tasks. |

### TEST-02 — Android physical device and connectivity regression

| Field | Current record |
|---|---|
| Status | **NOT TESTED** |
| Required matrix | Android 10 / API 29+; 3 GB RAM reference baseline plus newer device; multiple screen sizes; Arabic RTL; Wi-Fi/mobile data; weak/intermittent connection; disconnect/reconnect; offline cache/drafts/conflicts; notification permission where relevant. |
| Evidence | Device/API/RAM/network states, critical journey results, crash/regression log, offline indicator and last-sync correctness, draft persistence/no auto-submit result. |
| Related WBS | `TEST-REG-01` (Owner: Aya). |

### TEST-03 — End-to-end core journeys

| Field | Current record |
|---|---|
| Status | **NOT TESTED** |
| Required journeys | Customer and Provider test accounts complete registration/verification, Provider setup, Discovery, Booking, price/appointment negotiation, Clarification, Accepted Booking, Chat, execution, completion and review. Include negative/authorization/conflict scenarios. |
| Evidence | Agreed Android target, test environment, seeded accounts/data, run logs/screenshots, failures/flaky cases, defect disposition. |
| Related WBS | `TEST-E2E-01` (Owner: Fahd). |

### TEST-04 — Unit/API/security/offline regression suites

| WBS | Status in source snapshot | Owner | Remaining |
|---|---|---|---|
| `TEST-UNIT-01` | Not evidenced as passed | Fares | Backend domain/API, transaction rollback, idempotency, expectedVersion, positive/negative validation. |
| `TEST-SEC-01` | Not evidenced as passed | Ramez | Firestore Rules and Backend authorization positive/negative suite. |
| `TEST-OFF-01` | Not tested | Omnia | TTL, refresh, stale cache, drafts, conflict and no-auto-send suite. |

These source-snapshot statuses are not live assertions; confirm current artifacts and results before updating.

### TEST-05 — Release Candidate, final review and usable MVP handoff

| WBS | Current responsibility | Remaining evidence |
|---|---|---|
| `REL-01` | Owner: Amir | Release candidate Backend deployment, HTTPS health/log checks, environment config, secrets safety, rollback/redeploy notes; only after required test results are recorded. |
| `REVIEW-01` | Owner: Fahd | Final defect register, explicit exceptions/non-blocking dispositions, evidence review, scope/no-billing check, human Go/No-Go. |
| `READY-01` | Owner: Omnia | Installable APK/build ID, reachable test Backend, prepared Customer/Provider demo accounts/data, setup/run guide, rehearsed core journey, known limitations. |

No task in this table is complete merely because its target date passed.

## 8. Repository baseline — verify current state separately

The Handoff Pack README v1.2 records that repository creation/connection and implementation were not performed **as part of preparing that pack on 07 Dec 2026**. That is a historical note, not a live statement about the repository.

The repository has since been connected as `Fahd74/fe_alkhedma`, default branch `main`, and the Agent Context Framework files have been added. The `SH-BE-01` WBS task is now recorded as **Accepted by Human Owner** based on Fahd's final task PR handoff and merged implementation/evidence PRs [#1](https://github.com/Fahd74/fe_alkhedma/pull/1), [#2](https://github.com/Fahd74/fe_alkhedma/pull/2), and supplemental security audit [#17](https://github.com/Fahd74/fe_alkhedma/pull/17). This acceptance is limited to the repository baseline and Flask foundation acceptance criteria; it does not imply downstream tasks or production hosting are complete.

- Related WBS: `SH-BE-01` (Owner: Fahd).
- Required task deliverable includes a verified repository baseline and runnable Flask Modular Monolith skeleton.
- Acceptance includes documented repository URL/default branch/branch-PR convention; Flutter/Backend workspace layout; root `.gitignore`; `.env.example`; `AGENTS.md`; runnable Backend health endpoint; environment-based secret handling; pytest setup/smoke test; no committed privileged credential.
- Inspect the current GitHub tree and working environment, then compare against the entire WBS acceptance criteria.
- Do not mark SH-BE-01 complete based on the Agent Context files or repository connection alone.

## 9. SRS document-control note

Architecture v1.0.1 and the Handoff record SRS v2.1 as the current MVP requirements reference while noting **ADMIN REVIEW PENDING** / final administrative review pending. This is document-control status only; it does not reopen settled functional requirements. Continue to use the current approved SRS v2.1 until a formally approved later source supersedes it.



## 10. PR audit traceability — 13 December 2026

### PR-22 — Flutter foundation contribution mapped to SH-FL-01

| Field | Current record |
|---|---|
| PR | [#22 — Merge branche](https://github.com/Fahd74/fe_alkhedma/pull/22) — merged 13 December 2026. |
| WBS mapping | `SH-FL-01` — Flutter application foundation (Human Owner: Omnia). |
| Mapping basis | Fahd explicitly confirmed that the PR represents merging Flutter changes and setup for `SH-FL-01`. |
| Contribution interpretation | Partial Flutter foundation integration/setup evidence. The PR merge alone does not prove that the complete project structure, routing, dependency injection, BLoC/Cubit conventions, Arabic RTL shell, environment configuration, Android build, analyzer, emulator launch and smoke-test criteria are all satisfied. |
| Task status | `In Progress — partial Flutter changes/setup merged; Owner acceptance pending`. Do not mark `SH-FL-01` Accepted by Human Owner based only on PR #22. |
| Remaining evidence | Verify the complete SH-FL-01 deliverable and acceptance criteria; record actual `flutter analyze`, Android build/launch and base smoke-test results; obtain Omnia's final Owner handoff/acceptance under the approved acceptance rule. |
| Governance note | PR #22 was authored by Fahd; the approved Team Leader author exception removes the requirement for another reviewer on Fahd-authored PRs, but does not waive task evidence, tests, Owner acceptance or quality gates. |

This PR mapping is traceability only. It does not change any dependency/gate status and does not imply that downstream Flutter tasks may skip their own start gates.

## 11. Update protocol

When any item changes:

1. Re-read the current authoritative source and the exact WBS row.
2. Check the current test/PoC/deployment evidence; do not rely on target dates or previous chat text.
3. For a Project Owner decision, obtain explicit approval and record it in the correct canonical source/change log before changing implementation.
4. For technical validation, record exact test environment, date, command/scenario, result and artifact location.
5. Update the item's status and source evidence here; keep the previous status/history if useful.
6. Update related module/task context and Quality Gates only after the new evidence or approved decision exists.
7. Do not update SRS, Scope Baseline, Architecture or Task Board through this register alone.

## 11. Source references

- SRS v2.1 — Section 15 and requirements/NFR catalogue.
- Scope Baseline v1.1 — MVP boundary and no-billing constraints.
- Architecture v1.0.1 EN — Sections 19–22, especially 21.1–21.3 and 22.
- Task Board v1.2 — Dashboard, Task Board, Offline & Sync, Codex Playbook and Governance.
- Implementation Handoff v1.0.1 — Sections 5–10.
- README Handoff Pack v1.2 — Current Open / Unverified Items and date caveat.
- See [DOCUMENT_AUTHORITY.md](DOCUMENT_AUTHORITY.md) for source authority and escalation.

Last reconciled against the above source snapshot: 08 December 2026. Recheck live evidence before treating any item as closed.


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
### Approved workflow decision — sole human review authority and Agent-run verification

**Decision date:** 14 December 2026  
**Decision authority:** Project Owner / Team Leader (Fahd).

- The Team Leader is the only required human reviewer/decision-maker. The Leader reviews PRs from other team members; Leader-authored PRs need no reviewer request or separate review.
- No review, approval, sign-off, or decision is to be requested from another teammate. Task Owner labels indicate delivery accountability, not an additional approval gate.
- Agent-executable applicable tests and self-review are required. Checks the Agent does not execute (including external CI/CD, E2E, physical-device/manual, deployment, or service checks) are not mandatory by default. Record them as Not Run/Not Verified; do not claim success. They become mandatory only if the Team Leader explicitly says so.
- Owner acceptance remains the agreed final handoff plus PR submission after Agent-required work is complete. For non-Leader-authored PRs, the Team Leader's PR review is the only required human review. For Leader-authored PRs, no separate PR review is required.
- This decision changes Agent workflow and approval routing only; it does not rewrite product scope, architecture, technical acceptance criteria, or evidence truthfulness. Quality Gates remain separately tracked and must never be falsely marked Passed.
