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

**Firebase Spark only. No Firebase Blaze, Firebase Billing account, or required paid Firebase dependency is permitted for the MVP.** The handoff and Scope Baseline treat this as a fixed constraint, not an unresolved option. If a proposed service or feature requires a paid Firebase tier, do not enable it; stop and propose a compliant alternative. Escalate any genuinely unresolved project-level decision only to the Team Leader.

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
| Remaining | Create/track Agent-executable follow-up work to validate endpoint DTOs, field-level validation, authorization, errors, idempotency coverage and list ordering/limits; align Flutter consumer implementation through `SH-API-02` (Owner: Omnia) using the approved contract and Agent-run checks. Do not request capability-owner or Flutter-consumer approval. The API Capability Gate remains open only for missing implementation/Agent-executable evidence, not for absent team-member sign-offs. |
| Related WBS | `SH-API-01` (Owner: Fahd); affected capability WBS dependencies per Task Board. |
| Gate | API Capability Gate. |
| Decision/review | Shared baseline: Fahd / `SH-API-01`. Capability-specific contract validation: Agent-executable checks within the assigned WBS tasks. No capability-owner or Flutter-consumer approval is required. |

**Capability-specific implementation and Agent-run validation ownership (no approval/sign-off)**

| Assigned task Owner | Related capability contracts to implement/validate within the WBS scope (no peer review or approval requested) |
|---|---|
| Ramez | `BE-AUTH-01`, `BE-ACCOUNT-01`, `BE-CHAT-01`, `BE-NOTIF-01` |
| Amir | `BE-PROV-01`, `BE-DISC-01`, `BE-MEDIA-01` |
| Fares | `BE-BOOK-01`, `BE-BOOK-02`, `BE-BOOK-03`, `BE-REV-01` |
| Omnia (Flutter consumer alignment) | `SH-API-02` |

**Capability implementation and Agent-executable validation topics**

- Auth / Accounts: endpoint DTOs and public errors/validation; account/profile projections, writable fields and field-level authorization; verify registration request alignment with Architecture §17.13.
- Provider Management / Discovery: field validation and error mapping; per-list filters, ordering/tie-breakers, cursor behavior and pagination; Provider/Media boundary.
- Booking / Negotiation / Lifecycle: request/response fields and validation for each command; operation-specific error codes and authorization; idempotency-required command coverage; active/history/schedule/offer/clarification/proposal ordering and page behavior. Booking expectedVersion rules are shared; validate command coverage in the implementation.
- Chat: send/read payload validation, Accepted/participant eligibility, cursor ordering and limits, and the independent Chat Aggregate boundary without Booking `expectedVersion`.
- Reviews: publish/reply/list DTOs, eligibility and error mapping, review ordering/pagination, and independent duplicate-protection semantics.
- Shared Media / Devices: upload-session and completion DTO validation, failure mapping, deletion semantics, device token registration/deactivation fields and retry/idempotency requirements.

The Agent inspects approved sources and implementation, runs applicable checks it can execute, and records assumptions or unresolved technical issues. No capability-owner, Flutter-consumer, database-owner or other teammate review/approval is requested or required. Escalate only a genuinely unresolved project-level decision to the Team Leader.

**Agent instruction:** Do not invent DTOs or endpoint behavior where the contract is not frozen. Implement a dependent capability only after its required contract is available and accepted.

### TECH-02 — Firestore field catalogue, final composite indexes, and query verification

| Field | Current record |
|---|---|
| Status | **OPEN — implementation validation; distributed field-catalogue completion pending** |
| Designed | Collection/document mapping, key conventions, relationships and major query/read paths are documented in Architecture v1.0.1 Section 18. |
| Remaining | Distributed implementation field catalogue for affected Backend capabilities. Composite-index manifest comparison and representative Emulator query evidence are recorded; see the remaining items below. |
| Related WBS | `SH-DB-01` (Owner: Amir) and consuming Backend query tasks. |
| Gate | Database/query validation prerequisite for protected integration. |

**Evidence update — 13 December 2026 (reported by Fahd):**

- The seed script was updated to parse fixture JSON timestamps as strings (`ConvertFrom-Json -DateKind String`), preventing PowerShell from converting ISO timestamps to local `DateTime` values.
- On PowerShell 7.7.1 with the Firestore Emulator at `127.0.0.1:8080`, `pwsh -File .\tools\seed_firestore_emulator.ps1` succeeded and seeded 11 fixture documents.
- `pwsh -File .\tools\test_firestore_queries.ps1` passed for Customer Active Bookings, Provider Booking Requests, Provider Schedule month filtering/order, and Booking History participant/status/order.
- `corepack pnpm dlx firebase-tools@15.39.0 firestore:indexes --project alkhedma-test --pretty` reported 12 compound indexes, all `[READY]`, and no field overrides.
- The command output was supplied in the task conversation; a separate saved test report was not provided. Cloud index readiness was directly shown by the CLI output.

**Still open / deferred:**

- The Owners of `BE-BOOK-03`, `BE-CHAT-01`, `BE-REV-01`, `BE-NOTIF-01`, and `BE-MEDIA-01` complete the relevant implementation-backed catalogue sections as part of their own task handoffs. Do not invent fields or constraints; document unresolved details as open.
- `SH-DB-01` completion/closure is distributed across those affected task Owners: once their assigned catalogue sections and SH-DB-01's other acceptance evidence are present, the task may be recorded complete without separate catalogue review/acceptance from Amir. Amir remains the registered WBS Owner; this decision delegates remaining schema deliverables and closure evidence, not WBS ownership.

**Resolved Project Owner decision — 14 December 2026:**

- **Approval source:** Fahd's explicit written instruction in the Codex task conversation on 14 Dec 2026.
- **Decision:** Distribute the remaining SH-DB-01 field-catalogue work and its completion evidence to the Owners of `BE-BOOK-03`, `BE-CHAT-01`, `BE-REV-01`, `BE-NOTIF-01`, and `BE-MEDIA-01`, limited to fields and document paths implemented by each task. Add catalogue documentation to each affected task's deliverable/Definition of Done. Close SH-DB-01 when those assigned sections and its other acceptance evidence are complete; no separate Amir catalogue acceptance is required.
- **Boundary:** No product schema, API contract, WBS ID, dependency, or technical ownership boundary is changed by this decision.

**Agent instruction:** Reuse the Architecture/Task Board mapping. Do not introduce a competing collection/field/index naming model; record any true gap against the exact query/task. Apply the resolved 14 Dec 2026 Project Owner decision above for distributed field-catalogue completion and SH-DB-01 closure.

### TECH-03 — Firebase sign-in protection and notification technical records

**Resolved Project Owner decision — 16 December 2026:**

- **Approval source:** Fahd's explicit written instruction in the Codex task conversation on 16 Dec 2026.
- **Sign-in:** Keep email/password sign-in directly on the Firebase Authentication client SDK. Rely on Firebase-managed abuse protection and provider responses; remove the fixed five-attempt/15-minute and 1/5/15-minute delay promise. The client displays Firebase responses and does not implement a UI-only security timer. App Check remains optional technical evaluation, not an MVP requirement or acceptance dependency.
- **Notification send logs:** Use Firestore path `notificationSendLogs/{sendLogId}` for technical `Attempted`/`Sent`/`Failed` records. There is no automatic 30-day deletion, TTL policy, scheduled cleanup, worker, or retry. No fixed retention duration is defined. Keep logged fields minimal and monitor usage within Firebase Spark.
- **Installation identity:** Generate a random UUID v4 once per app installation, persist it locally independently of account identity, and send it as `deviceId` to the existing `PUT`/`DELETE /api/v1/devices/{deviceId}` contract. Reuse it for token refresh and across logout/login; logout deactivates the registration while retaining the local installation ID.
- **Boundary:** Firebase Auth stays client-SDK based; protected Flask authorization, OTP flows, post-commit best-effort FCM, invalid-token deactivation, and the no-Queue/Outbox/Worker/scheduled-retry constraint remain unchanged. This decision does not claim that implementation or external Firebase/FCM behavior is verified.
- **Related WBS:** `BE-AUTH-01` (Owner: Ramez), `BE-NOTIF-01` (Owner: Ramez), and `FL-NOTIF-01` (Owner: Alaa).

**Implementation follow-up (16 Dec 2026):** The BE-NOTIF-01 follow-up removes the legacy `retentionExpiresAt` field. Focused unit/API/business tests (39) and Firestore Emulator persistence tests (2) passed. No automatic deletion, TTL, or fixed retention was introduced. Physical FCM delivery remains Not Verified; see `docs/evidence/notifications/BE-NOTIF-01-policy-fix-2026-12-16.md`.

## 4. OPEN — security implementation and validation

### SEC-01 — Executable Firestore Security Rules and authorization evidence

| Field | Current record |
|---|---|
| Status | **OPEN — Firestore Security Gate; SH-SEC-01 task accepted** |
| Designed | Authorized client read/listener allowlist and security principles are documented. |

| Remaining | Dependency/gate records and Agent-executable review/validation of the Discovery query shape and security boundaries. Firestore Emulator tests pass 10/10 after the Customer read-policy update; Backend authorization helpers are implemented and their 12/12 unit tests pass. No separate human security review or teammate sign-off is required. |

| Resolved decision (14 Dec 2026) | The Project Owner approved Customer reads of the complete Booking document, including its embedded full address. Architecture §12.3 and the SH-SEC-01 matrix were updated; role-specific ownership continues to deny unrelated accounts. |
| Human review (14 Dec 2026) | Fahd confirmed all human reviews complete and accepted the updated implementation; PR #31 was merged at `af38f0e805613e9346438e196620ee18aa38e1b5`. This task acceptance does not close the broader Firestore Security Gate. |
| Related WBS | `SH-SEC-01` (Owner: Ramez), then `TEST-SEC-01` (Owner: Ramez); `SH-DB-01` (Amir) is a predecessor. |
| Gate | Firestore Security Gate. |
| Required boundary | Client business writes are denied. Backend independently verifies token, role, ownership/participation and state. |

**Agent instruction:** Do not integrate protected direct Firestore reads/listeners before the executable Rules positive/negative tests pass. Do not use Admin credentials in Flutter.

## 5. NOT VERIFIED — external services

### EXT-01 — Supabase Storage Free: privacy, policies, signed URLs and free-tier proof

| Field | Current record |
|---|---|
| Status | **NOT VERIFIED — provider/integration evidence remains outstanding; runtime design decisions are recorded below.** |
| Selected direction | Supabase Storage Free for MVP; Flutter compresses; Flask validates and mediates signed upload/download URLs. |
| Remaining | Live Flask-to-Supabase server-key path, runtime private-bucket configuration, authorization/denial and expiry tests, upload-session idempotency replay after URL expiry, cleanup-job hosting fit, current project quota/no-billing evidence, and longer-term reliability remain Not Verified. Flutter compression still requires implementation and quality validation. |
| Related WBS | `POC-MEDIA-01` (Owner: Monir); `BE-MEDIA-01` (Owner: Amir) and `FL-MEDIA-01` / `INT-MEDIA-01` per Task Board. |
| Gate | External Services Gate / Media integration prerequisite. |

**Approved Project Owner decisions — 17 December 2026**

**Decision source:** Fahd's explicit approval in the Codex conversation on 17 Dec 2026. These decisions settle MVP implementation defaults; they do not mark provider-side behavior, the External Services Gate, or any WBS task as Verified/Accepted.

- **Bucket:** use `media-private` for runtime media. Keep it private, disable object versioning, enforce a 5 MiB maximum, and allow only `image/jpeg`, `image/png`, and `image/webp`. The `media-poc` bucket remains isolated PoC/test setup and is not the runtime bucket.
- **Object path:** use prefix `media/v1` and a server-generated opaque `MediaAssetId` plus the validated extension. Do not put original filenames, Firebase UIDs, account IDs, or Booking IDs in object keys. Give each asset a unique path and do not overwrite it.
- **Download URL:** set signed-download lifetime to **600 seconds (10 minutes)**. Issue/renew only after fresh Flask authentication and authorization. Do not persist signed URLs in the app's cache or include them in logs.
- **Upload URL:** accept Supabase's provider-native **2-hour** signed-upload lifetime used by the current REST upload-sign flow; issue the URL only after the file is selected/compressed and immediately before upload, use a unique non-overwrite path, and validate the stored object at completion. Current Supabase documentation states signed upload URLs are valid for two hours; reducing that lifetime requires a separately approved upload mechanism change. The PoC's 12-second download expiry was only an expiry test, not the runtime setting. [Supabase upload FAQ](https://supabase.com/docs/guides/storage/uploads/faq)
- **Idempotency behavior:** the API stores the upload URL only in the server-side idempotency response retained for 24 hours; it is not stored on the MediaAsset or logged. A same-key/same-payload replay returns the original response and original `expiresAt`, even after that URL expires, consistent with the frozen replay-original-result contract. A caller must use a new key for a fresh upload session. A clock-controlled API test and a Firestore Emulator test cover replay after expiry and the record location. Provider acceptance of an expired upload URL and client handling remain live-service verification items. Do not claim a replayed URL remains live after expiry.
- **Compression:** Flutter resizes while preserving aspect ratio to at most **1600 px on the longest edge** and uses **quality 80** for JPEG/WebP. Preserve PNG when transparency is needed. Keep the approved source limit and verify the compressed output; record quality issues rather than silently changing these parameters.
- **Cleanup:** attempt eligible immediate deletion and run an idempotent orphan cleanup once daily. Delete only after confirming no valid business reference remains and any upload capability has expired. Use a platform-native scheduler only if verified available without a paid service; until hosting fit is evidenced, scheduled cleanup remains Not Verified.
- **Plan and quota:** remain on Supabase Free and do not enable paid add-ons for MVP. At each PoC/release readiness check, record the project's actual Dashboard plan, storage and egress usage against the then-current published quota. Current Supabase documentation reports 1 GB Free storage and 10 GB monthly Free bandwidth; these are dated provider limits, not evidence of this project's actual remaining quota. [Storage pricing](https://supabase.com/docs/guides/storage/pricing), [bandwidth limits](https://supabase.com/docs/guides/storage/serving/bandwidth)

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
| Remaining | Agent-executable token registration/update/deactivation and failed-send checks where available; physical Android receipt and device-only permission checks are optional/non-blocking when the Agent cannot execute them. Keep unavailable evidence Not Run/Not Verified. |
| Related WBS | `POC-FCM-01` (Owner: Bilal); `BE-NOTIF-01` (Owner: Ramez); Flutter notification task(s) per Task Board. |
| Gate | External Services Gate / Notification integration. |

Do not change the approved notification architecture to add a retry queue or worker to compensate for an unverified PoC.

### EXT-04 — Backend hosting and free-tier behavior

| Field | Current record |
|---|---|
| Status | **PARTIALLY VERIFIED — test/demo host in use; production hosting NOT VERIFIED** |
| Current host | PythonAnywhere Free: PoC deployed and `/health` verified over HTTPS, no payment method; test/demo only. Render Free route blocked: creating the free web service required payment-card details. Evidence and limits: [POC-HOST-01](../ops/POC-HOST-01.md). |
| Remaining | Cold-start/idle-wake evidence (partial), monthly expiry/renewal, one-web-worker and outbound-allowlist limits, full Backend deployment with application secrets, and production hosting selection. |
| Related WBS | `POC-HOST-01` (Owner: Amir), followed by `SH-INFRA-01` as defined by Task Board. |
| Gate | External Services Gate / infrastructure prerequisite. |

Do not claim a final production hosting selection from the test/demo PoC alone. Keep all MVP choices within the no-billing constraint.

## 6. APPROVED DESIGN — implementation pending / NOT TESTED

### OFF-01 — Drift, SQLCipher, Keystore and account isolation

| Field | Current record |
|---|---|
| Status | **APPROVED DESIGN — implementation and verification pending** |
| Approved design | SQLite via Drift; SQLCipher encryption; Android Keystore-protected key; owner-scoped cache/drafts; no plaintext fallback; schema versioning and tested migrations. |
| Remaining | Final SQL column types/indexes/constraints; deterministic migrations; encryption/key handling; encrypted draft media and UID isolation. Physical Android compatibility proof is optional/non-blocking when the Agent cannot execute it; keep it Not Verified until actual evidence exists. |
| Related WBS | `FL-OFF-01` (Owner: Omnia); `FL-OFF-02`, `INT-OFF-01`, `TEST-OFF-01` follow. |
| Gate | Offline Gate. |

This is not an open technology choice: SQLCipher + Android Keystore is selected. Implementation and verification are still required.

### OFF-02 — Cache refresh, drafts and stale-version conflict flow

| Field | Current record |
|---|---|
| Status | **DESIGN BASELINE — implementation pending** |
| Approved behavior | Per-type TTL; refresh on connectivity restoration while active, app resume, screen entry and pull-to-refresh; deduplicate by cache key; stale cache remains read-only; drafts require explicit submission; 409 requires user review; no automatic mutation replay or Last Write Wins. |
| Remaining | Refresh coordinator, TTL boundaries, stale fallback, draft lifecycle, media retention, idempotency retry handling, conflict UI/state and deterministic race/timeout tests the Agent can execute. Physical connectivity tests unavailable to the Agent are optional/non-blocking and remain Not Run/Not Verified. |
| Related WBS | `FL-OFF-02`, `INT-OFF-01`, `TEST-OFF-01` (Owner: Omnia in Task Board v1.2). |
| Gate | Offline Gate. |

Do not treat the selected design as already implemented. Do not auto-submit drafts or automatically retry uncertain mutations.

## 7. NOT TESTED — system, device and release evidence

**Agent workflow rule:** A test/review is mandatory for Agent completion only when the Agent can and does execute it with available tools, permissions and environment. Any check the Agent does not execute—including external E2E platforms, physical-device/manual checks, unavailable performance environments, CI/CD and provider-side checks—is optional/non-blocking for Agent handoff. Keep its status Not Run/Not Verified; never mark it Passed. This does not prove a quality gate or release readiness.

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
| Related WBS | `TEST-REG-01` (Owner: Ramez). |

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
| `REL-01` | Owner: Amir | Release candidate Backend deployment, HTTPS health/log checks, environment config, secrets safety and rollback/redeploy notes, based on actions/evidence the Agent can actually execute. Unavailable external test reports are optional/non-blocking for Agent handoff. |
| `REVIEW-01` | Owner: Fahd | Agent-prepared defect/readiness report, explicit exceptions and unverified checks, scope/no-billing check. Any release Go/No-Go is separate from task/PR acceptance and is not an additional review gate. |
| `READY-01` | Owner: Omnia | Installable APK/build ID, reachable test Backend, prepared Customer/Provider demo accounts/data, setup/run guide, rehearsed core journey, known limitations. |

No task in this table is complete merely because its target date passed.

## 8. Repository baseline — verify current state separately

The Handoff Pack README v1.2 records that repository creation/connection and implementation were not performed **as part of preparing that pack on 07 Dec 2026**. That is a historical note, not a live statement about the repository.

The repository has since been connected as `Fahd74/fe_alkhedma`, default branch `main`, and the Agent Context Framework files have been added. The `SH-BE-01` WBS task is now recorded as **Accepted by Human Owner** based on Fahd's final task PR handoff and merged implementation/evidence PRs [#1](https://github.com/Fahd74/fe_alkhedma/pull/1), [#2](https://github.com/Fahd74/fe_alkhedma/pull/2), and supplemental security audit [#17](https://github.com/Fahd74/fe_alkhedma/pull/17). This acceptance is limited to the repository baseline and Flask foundation acceptance criteria; it does not imply downstream tasks or production hosting are complete.

- Related WBS: `SH-BE-01` (Owner: Fahd).
- Required task deliverable includes a verified repository baseline and runnable Flask Modular Monolith skeleton.
- Acceptance includes documented repository URL/default branch/branch-PR convention; Flutter/Backend workspace layout; root `.gitignore`; `backend/.env.example`; `AGENTS.md`; runnable Backend health endpoint; environment-based secret handling; pytest setup/smoke test; no committed privileged credential.
- Inspect the current GitHub tree and working environment, then compare against the entire WBS acceptance criteria.
- Do not mark SH-BE-01 complete based on the Agent Context files or repository connection alone.

### Team Leader decision — backend environment example path (15 Dec 2026)

Fahd74 directed that the backend environment template live at `backend/.env.example`. The SH-BE-01 acceptance record names that path; README setup instructions and the tracked template location follow it. The template contains placeholders only; the local `backend/.env` remains ignored and is not included.

## 9. SRS document-control note

Architecture v1.0.1 and the Handoff record SRS v2.1 as the current MVP requirements reference while noting **ADMIN REVIEW PENDING** / final administrative review pending. This is document-control status only; it does not reopen settled functional requirements. Continue to use the current approved SRS v2.1 until a formally approved later source supersedes it.



## 10. PR audit traceability — 13 December 2026

### PR-22 — Flutter foundation contribution mapped to SH-FL-01

| Field | Current record |
|---|---|
| PR | [#22 — Merge branche](https://github.com/Fahd74/fe_alkhedma/pull/22) — merged 13 December 2026. |
| WBS mapping | `SH-FL-01` — Flutter application foundation (Human Owner: Omnia). |
| Mapping basis | Fahd explicitly confirmed that the PR represents merging Flutter changes and setup for `SH-FL-01`. |
| Contribution interpretation | PR #22 supplied the Flutter foundation integration/setup. Fahd, as Team Leader, subsequently confirmed that `flutter analyze`, Android build/launch, and the foundation smoke check were completed manually and succeeded without errors. Exact counts/results were not recorded. |
| Task status | `Accepted by Team Leader (Fahd) — manual verification reported successful with no errors` (15 Dec 2026). Omnia remains the registered WBS Owner. |
| Remaining evidence | No further evidence was reported as outstanding for the Flutter foundation handoff. Exact numerical results were not recorded. |
| Governance note | PR #22 was authored by Fahd, so no separate PR reviewer was required. The Team Leader's recorded acceptance is based on the manual checks stated above; it does not waive other dependencies or gates for downstream tasks. |

This record reflects the Team Leader's 15 Dec 2026 confirmation of successful manual checks and acceptance of the foundation handoff. Downstream Flutter tasks must still satisfy their other recorded dependencies and start gates.

## 11. Update protocol

When any item changes:

1. Re-read the current authoritative source and the exact WBS row.
2. Check the current test/PoC/deployment evidence; do not rely on target dates or previous chat text.
3. For a genuinely unresolved Project Owner / Team Leader decision, obtain that decision from the Team Leader and record it in the correct canonical source/change log before changing implementation. Do not request routine technical approval from another team member.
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


## 12. Approved Agent Workflow Governance Decisions — 14 and 17 December 2026

**Status: APPROVED — applies to Agent workflow and team delivery process.** The canonical text of both decisions is recorded in [GOVERNANCE.md](GOVERNANCE.md); this section is a summary and must not drift from it.

- **14 December 2026 (historical, partly superseded):** the only mandatory human PR review was the Team Leader's review of PRs authored by other team members; a PR authored by Fahd74 required no reviewer; no other team member could be made an approval dependency for API/DTO contracts, database, security, cross-module integration, UI, or test decisions; Agents must execute relevant tests/checks they can actually run, and checks unavailable to the Agent are not mandatory Agent-handoff blockers, recorded honestly as Not Run/Blocked/Skipped; Task Owner final handoff is a delivery declaration, not a peer-review gate.
- **17 December 2026 (current):** the human PR reviewers are Fahd (Team Leader, `Fahd74`), Ramez (`RamezKhaled77`) or Amir (`unseenameer`); any one reviewing and accepting is final, only one is required, and no other team-member approval is required. A Fahd-, Ramez- or Amir-authored PR requires no reviewer. Ramez and Amir cannot change SRS, scope or architecture decisions. A task may have multiple PRs only when its dependencies are incomplete; if dependencies are fully complete, the task is finished entirely in one PR. See [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) and [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).
- Section 2 of the 14 December decision (Agent-executable verification only) remains in force. These decisions change Agent workflow approval and handoff policy only; they do not amend SRS, product requirements, or technical behavior, and they do not permit claims of external integration or release readiness without evidence.

## 13. Approved task Owner change — 20 December 2026

Fahd (Project Owner / Team Leader) approved reassignment of `TEST-REG-01` from Aya to Ramez. The approval was conveyed by Ramez in this conversation on 20 December 2026. The task scope, dependencies, acceptance criteria, and status are unchanged. `TASK_REGISTER.md` is reconciled to show Ramez as the single human Owner.

