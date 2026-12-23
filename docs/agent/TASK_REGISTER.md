# Home Services Marketplace — Agent Task Register

**Status:** Active Agent execution register  
**Version:** 1.0  
**Source snapshot:** Final Task Board v1.2 Reconciled, planning baseline dated 07 December 2026.  
**Coverage:** 51 WBS tasks.  
**Last reconciled from source snapshot:** 08 December 2026.

> This Markdown register is the Agent-facing execution source for WBS task identity, ownership, dependencies, deliverables, acceptance criteria, Definition of Done, start gates, Codex guidance, planning dates, status and complexity. Agents must use this file instead of reading the workbook's **Task Board** sheet. The spreadsheet may remain a human-facing planning/reporting artifact; it is not an Agent execution dependency. This is a dated baseline, not a live status service: verify repository artifacts and evidence before treating any predecessor or task as complete.

## 1. Operating rules

- One exact WBS ID and exactly one named human Owner per task. No shared ownership or buddy assignment.
- The human Owner remains accountable for requirements, implementation, applicable Agent-executable tests, fixes, evidence and final handoff. Codex/AI Agents assist but do not own tasks; Owner handoff/PR submission is not a peer-review gate.
- Fahd (`Fahd74`), Ramez (`RamezKhaled77`) or Amir (`unseenameer`) is the required PR reviewer for PRs authored by other team members (any one final); Fahd-, Ramez- and Amir-authored PRs require no reviewer. No other team-member approval is required. `TEST-E2E-01` is assigned to Fahd in this baseline.
- Task dependencies and start gates must be verified using actual deliverables and evidence. A due date passing, a status label, or an informal statement is not proof of completion.
- Do not change WBS IDs, Owner allocations, dependencies, deliverables, acceptance criteria, or scope without an approved project change.
- Status values below are copied from the dated planning snapshot. Update this register when task status changes and record evidence; do not infer live progress.
- Sizes S/M/L/XL and Complexity Points are relative planning heuristics, not hours or duration estimates. No individual weekly-hour capacity is assumed.
- Update this register first when an approved WBS/task-record change occurs. Any human-facing spreadsheet copy is secondary and should be reconciled from this file; do not let the workbook and this register become competing authorities.

## 2. Task inventory

| WBS ID | Workstream | Task | Owner | Size | Target date | Dependencies | Status | Points |
|---|---|---|---|---|---|---|---|---:|
| `SH-BE-01` | Shared Foundation | Repository baseline & Flask Backend foundation | Fahd | L | 2026-12-09 | — | Accepted by Human Owner | 5 |
| `SH-API-01` | Shared Foundation | Capability API contract freeze and OpenAPI baseline | Fahd | M | 2026-12-10 | — | Accepted by Human Owner | 3 |
| `SH-FL-01` | Shared Foundation | Flutter application foundation | Omnia | L | 2026-12-10 | — | In Progress — partial Flutter changes/setup merged; Owner acceptance pending | 5 |
| `SH-DB-01` | Database Foundation | Firestore indexes, reference data and test fixtures | Amir | M | 2026-12-11 | SH-BE-01, SH-API-01 | Implemented — Verification Incomplete | 3 |
| `SH-SEC-01` | Security Foundation | Firestore Security Rules and authorization matrix implementation | Ramez | L | 2026-12-14 | SH-DB-01, SH-API-01 | Accepted by Human Owner / Reviewer (14 Dec 2026; PR #31 merged) | 5 |
| `SH-API-02` | Shared Foundation | Flutter API client and integration layer | Omnia | M | 2026-12-13 | SH-FL-01, SH-API-01 | Implemented — Not Verified | 3 |
| `SH-DS-01` | Shared UI | Design System implementation from completed Figma | Alaa | M | 2026-12-12 | — | Not Started | 3 |
| `POC-HOST-01` | Technical Spike | PythonAnywhere Free hosting PoC (Render Free blocked) | Amir | M | 2026-12-11 | SH-BE-01 | Accepted by Human Owner / Reviewer (17 Dec 2026; PR #6 merged) — cold-start evidence partial | 3 |
| `POC-EMAIL-01` | Technical Spike | Brevo OTP email delivery PoC | Ramez | S | 2026-12-11 | SH-BE-01 | Not Started | 2 |
| `POC-FCM-01` | Technical Spike | FCM delivery and Android permission PoC | Bilal | S | 2026-12-13 | SH-FL-01 | Implemented — Not Verified | 2 |
| `POC-MEDIA-01` | Technical Spike | Supabase Storage Free upload/download PoC | Monir | S | 2026-12-12 | SH-FL-01 | Not Started | 2 |
| `SH-INFRA-01` | Shared Operations | CI/CD, environment configuration, health checks and logs | Amir | L | 2026-12-18 | POC-HOST-01, SH-BE-01 | Not Started | 5 |
| `BE-AUTH-01` | Backend Capability | Authentication, OTP and password-reset lifecycle | Ramez | L | 2026-12-14 | SH-BE-01, SH-API-01, POC-EMAIL-01 | Not Started | 5 |
| `BE-ACCOUNT-01` | Backend Capability | UserAccount and role-specific profile APIs | Ramez | M | 2026-12-15 | BE-AUTH-01, SH-DB-01, SH-API-01 | Implemented — Not Verified | 3 |
| `BE-PROV-01` | Backend Capability | Provider Management APIs | Amir | L | 2026-12-14 | SH-BE-01, SH-DB-01, SH-API-01 | Not Started | 5 |
| `BE-DISC-01` | Backend Capability | Discovery and Provider Details APIs | Amir | M | 2026-12-16 | BE-PROV-01, SH-DB-01, SH-API-01 | Implemented — Not Verified | 3 |
| `BE-BOOK-01` | Backend Capability | Booking creation, initial offer and booking read APIs | Fares | L | 2026-12-14 | SH-BE-01, SH-DB-01, SH-API-01 | Implemented — Not Verified | 5 |
| `BE-BOOK-02` | Backend Capability | Booking negotiation and acceptance APIs | Fares | L | 2026-12-15 | BE-BOOK-01 | Not Started | 5 |
| `BE-BOOK-03` | Backend Capability | Booking clarification, cancellation and lifecycle transitions | Fares | L | 2026-12-16 | BE-BOOK-02 | Not Started | 5 |
| `BE-CHAT-01` | Backend Capability | Chat message send and authorized realtime read path | Ramez | M | 2026-12-16 | BE-BOOK-02, SH-SEC-01, SH-API-01 | Implemented — Not Verified / Owner Acceptance Pending | 3 |
| `BE-REV-01` | Backend Capability | Reviews and Provider replies APIs | Fares | M | 2026-12-17 | BE-BOOK-03, SH-API-01 | Not Started | 3 |
| `BE-NOTIF-01` | Backend Capability | Device registration and business-event push delivery | Ramez | M | 2026-12-16 | BE-AUTH-01, POC-FCM-01, SH-API-01 | Implemented — Not Verified / Owner Acceptance Pending | 3 |
| `BE-MEDIA-01` | Backend Capability | Shared Media signed-URL and metadata lifecycle | Amir | M | 2026-12-17 | SH-BE-01, SH-API-01, POC-MEDIA-01 | Implemented — Not Verified | 3 |
| `FL-AUTH-01` | Flutter Capability | Authentication, onboarding and OTP screens | Bilal | M | 2026-12-15 | SH-FL-01, SH-API-02, SH-DS-01, BE-AUTH-01 | Not Started | 3 |
| `FL-PROV-01` | Flutter Capability | Provider setup and profile management UI | Alaa | M | 2026-12-15 | SH-FL-01, SH-API-02, SH-DS-01, BE-PROV-01 | Not Started | 3 |
| `FL-DISC-01` | Flutter Capability | Discovery, search, filters and Provider Details UI | Doaa | M | 2026-12-17 | SH-FL-01, SH-API-02, SH-DS-01, BE-DISC-01 | Implemented — Not Verified | 3 |
| `FL-BOOK-01` | Flutter Capability | Customer booking request and initial offer UI | Aya | M | 2026-12-15 | SH-FL-01, SH-API-02, SH-DS-01, BE-BOOK-01 | Not Started | 3 |
| `FL-BOOK-02` | Flutter Capability | Provider response, negotiation and booking lifecycle UI | Omnia | L | 2026-12-17 | FL-BOOK-01, BE-BOOK-02, BE-BOOK-03 | Not Started | 5 |
| `FL-CHAT-01` | Flutter Capability | Text-only chat UI and local message draft | Bilal | M | 2026-12-17 | FL-AUTH-01, BE-CHAT-01, SH-API-02, FL-OFF-01 | Not Started | 3 |
| `FL-NOTIF-01` | Flutter Capability | Notification permission, device token and notification routing | Alaa | S | 2026-12-17 | POC-FCM-01, BE-NOTIF-01, SH-API-02 | Not Started | 2 |
| `FL-REV-01` | Flutter Capability | Review submission and Provider reply UI | Aya | S | 2026-12-18 | BE-REV-01, SH-API-02, SH-DS-01 | Not Started | 2 |
| `FL-MEDIA-01` | Flutter Capability | Image selection, compression and signed media flow | Alaa | M | 2026-12-18 | BE-MEDIA-01, POC-MEDIA-01, SH-DS-01 | Not Started | 3 |
| `FL-OFF-01` | Offline Capability | Drift local schema and encrypted persistence | Omnia | L | 2026-12-12 | SH-FL-01 | Not Started | 5 |
| `FL-OFF-02` | Offline Capability | Cache TTL, refresh triggers and stale-draft conflict flow | Omnia | L | 2026-12-17 | FL-OFF-01, SH-API-02, BE-BOOK-01, BE-BOOK-02 | Not Started | 5 |
| `INT-AUTH-01` | Integration | Authentication and account journey integration | Ramez | M | 2026-12-16 | BE-AUTH-01, BE-ACCOUNT-01, FL-AUTH-01, SH-SEC-01 | Not Started | 3 |
| `INT-PROV-01` | Integration | Provider setup and listing integration | Amir | M | 2026-12-19 | BE-PROV-01, FL-PROV-01, BE-MEDIA-01, FL-MEDIA-01 | Not Started | 3 |
| `INT-DISC-01` | Integration | Discovery API and Flutter integration | Monir | S | 2026-12-18 | BE-DISC-01, FL-DISC-01 | Implemented — Not Verified | 2 |
| `INT-BOOK-01` | Integration | Booking, negotiation and clarification integration | Fares | L | 2026-12-18 | BE-BOOK-01, BE-BOOK-02, BE-BOOK-03, FL-BOOK-01, FL-BOOK-02 | Not Started | 5 |
| `INT-CHAT-01` | Integration | Chat and notification integration | Ramez | M | 2026-12-18 | BE-CHAT-01, BE-NOTIF-01, FL-CHAT-01, FL-NOTIF-01, SH-SEC-01 | Not Started | 3 |
| `INT-MEDIA-01` | Integration | Booking and Clarification media integration | Alaa | M | 2026-12-19 | BE-MEDIA-01, FL-MEDIA-01, POC-MEDIA-01 | Not Started | 3 |
| `INT-REV-01` | Integration | Reviews and Provider reply integration | Fares | S | 2026-12-19 | BE-REV-01, FL-REV-01, INT-BOOK-01 | Implemented — Not Verified | 2 |
| `INT-OFF-01` | Integration | Offline, cache and draft integration across features | Omnia | L | 2026-12-19 | FL-OFF-02, INT-BOOK-01, INT-CHAT-01, FL-REV-01 | Not Started | 5 |
| `TEST-UNIT-01` | Quality & Testing | Backend domain, transaction and API test suite | Fares | L | 2026-12-19 | BE-BOOK-01, BE-BOOK-02, BE-BOOK-03, BE-REV-01 | Not Started | 5 |
| `TEST-SEC-01` | Quality & Testing | Security Rules and authorization negative/positive suite | Ramez | L | 2026-12-18 | SH-SEC-01, BE-AUTH-01, BE-ACCOUNT-01, BE-CHAT-01 | Not Started | 5 |
| `TEST-OFF-01` | Quality & Testing | Offline, TTL, Draft and Conflict test suite | Omnia | L | 2026-12-20 | INT-OFF-01, FL-OFF-02 | Not Started | 5 |
| `TEST-E2E-01` | Quality & Testing | End-to-end core Customer and Provider journeys | Fahd | XL | 2026-12-20 | INT-AUTH-01, INT-PROV-01, INT-DISC-01, INT-BOOK-01, INT-CHAT-01, INT-MEDIA-01, INT-REV-01 | Not Started | 8 |
| `TEST-PERF-01` | Quality & Testing | 25-concurrent-user performance workload | Amir | M | 2026-12-20 | SH-INFRA-01, BE-DISC-01, BE-BOOK-02, BE-CHAT-01 | Not Started | 3 |
| `TEST-REG-01` | Quality & Testing | Android, connectivity and regression verification | Ramez | M | 2026-12-20 | INT-AUTH-01, INT-PROV-01, INT-DISC-01, INT-BOOK-01, INT-CHAT-01, INT-REV-01, INT-OFF-01 | Not Started | 3 |
| `REL-01` | Release & Readiness | Release candidate backend deployment and release checklist | Amir | L | 2026-12-20 | SH-INFRA-01, TEST-UNIT-01, TEST-SEC-01, TEST-OFF-01, TEST-PERF-01, TEST-REG-01, TEST-E2E-01 | Not Started | 5 |
| `REVIEW-01` | Release & Readiness | Final technical review and Go/No-Go decision | Fahd | L | 2026-12-21 | TEST-E2E-01, TEST-PERF-01, TEST-REG-01, TEST-SEC-01, TEST-OFF-01, REL-01 | Not Started | 5 |
| `READY-01` | Release & Readiness | Usable MVP handoff and professor demo package | Omnia | L | 2026-12-22 | REL-01, REVIEW-01, INT-OFF-01, TEST-OFF-01 | Not Started | 5 |

## 3. Task records

### `SH-BE-01` — Repository baseline & Flask Backend foundation

**Workstream:** Shared Foundation  
**Human Owner:** Fahd  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-09  
**Dependencies:** —  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (13 Dec 2026 audit):** `Accepted by Human Owner` — Fahd submitted the task PR and the task work was merged. The initial implementation PR #1 records the runnable Flask foundation and `pytest` smoke test (1 passed); PR #2 is a follow-up merge of the same task branch; PR #17 adds supplemental secret-audit evidence. No separate GitHub review is expected for a Fahd-authored PR under the approved author exception. Acceptance is limited to SH-BE-01; it does not imply hosting, authentication, or other downstream tasks are complete.  
**Evidence:** [PR #1](https://github.com/Fahd74/fe_alkhedma/pull/1), [PR #2](https://github.com/Fahd74/fe_alkhedma/pull/2), [supplemental audit PR #17](https://github.com/Fahd74/fe_alkhedma/pull/17).  
**Start gate:** Start immediately — shared repository + backend foundation

**Deliverable**

Verified or newly initialized project repository baseline plus runnable Flask Modular Monolith skeleton; environment/configuration, health endpoint, logging and pytest setup.

**Acceptance criteria**

Repository URL/identity is recorded; default branch and branch/PR convention are documented; Flutter/Backend workspace layout, root .gitignore, `backend/.env.example` and AGENTS.md are present. Backend starts locally, health endpoint succeeds, environment variables carry secrets, and no privileged credential is committed.

**Definition of Done**

Baseline branch runs; one smoke test passes; repository/setup steps and remote URL are documented; no secrets are committed; reviewed by Fahd.

**Codex support**

High: Codex can scaffold the monorepo baseline, backend skeleton, .gitignore, .env.example, AGENTS.md, pytest and smoke checks; human Owner verifies repository access, secret safety and branch/PR conventions.

### `SH-API-01` — Capability API contract freeze and OpenAPI baseline

**Workstream:** Shared Foundation  
**Human Owner:** Fahd  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-10  
**Dependencies:** —  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (13 Dec 2026 audit):** `Accepted by Human Owner` — Fahd submitted the SH-API-01 contract baseline through PRs #3/#15 and the later merged PR #20. PR #15 records the OpenAPI build, 6 contract tests, OpenAPI 3.1 validation, JSON Schema examples, and `git diff --check` as passed. Remaining work is Agent-executable DTO/field-validation/authorization validation and Flutter consumer implementation/alignment; no capability-owner or Flutter-consumer review/approval is required. The API Capability Gate remains open only for missing technical implementation or Agent-executable evidence.
**Evidence:** [PR #3](https://github.com/Fahd74/fe_alkhedma/pull/3), [PR #15](https://github.com/Fahd74/fe_alkhedma/pull/15), [PR #20](https://github.com/Fahd74/fe_alkhedma/pull/20).  
**Start gate:** Start immediately — contract gate

**Deliverable**

Capability-level request/response DTOs, validation catalogue, HTTP errors, pagination, idempotency and expectedVersion rules in OpenAPI.

**Acceptance criteria**

Every in-scope capability has a frozen request/response contract or documented direct-read path; error envelope and 409 behavior are consistent; Flutter and Backend agree on DTOs.

**Definition of Done**

OpenAPI validates; sample requests/responses exist; no core DTO/error ambiguity remains; per-capability contract changes are controlled.

**Codex support**

High: Codex can validate OpenAPI, generate contract tests and inspect DTO drift.

### `SH-FL-01` — Flutter application foundation

**Workstream:** Shared Foundation  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-10  
**Dependencies:** —  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (15 Dec 2026):** `Accepted by Team Leader — manual verification reported successful with no errors`. Fahd, as Team Leader, confirmed that `flutter analyze`, Android build/launch, and the foundation smoke check were completed manually and succeeded without errors. Exact counts/results were not recorded. The Team Leader confirmed the task handoff as delivered based on this verification. Omnia remains the registered WBS Owner.
**Evidence:** [PR #22](https://github.com/Fahd74/fe_alkhedma/pull/22) — merged Flutter changes and setup contribution; Team Leader confirmation (15 Dec 2026) that manual analyzer, Android build/launch, and foundation smoke checks succeeded without errors. Exact counts/results were not recorded.
**Start gate:** Start immediately — foundation

**Deliverable**

Flutter project structure, routing, dependency injection, BLoC/Cubit conventions, Arabic RTL app shell and environment configuration.

**Acceptance criteria**

App builds on Android; navigation shell works; RTL is enabled; feature structure and error/state conventions are documented.

**Definition of Done**

flutter analyze passes; app launches on emulator; base smoke test passes.

**Codex support**

High: Codex can scaffold, run analyzer/tests and review architecture.

### `SH-DB-01` — Firestore indexes, reference data and test fixtures

**Workstream:** Database Foundation  
**Human Owner:** Amir  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-11  
**Dependencies:** SH-BE-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (14 Dec 2026 audit):** `Implemented — Verification Incomplete` — PR #18 reports 12/12 compound indexes `[READY]`; the deployed-index/manifest comparison is recorded in the 13 Dec evidence. The 14 Dec follow-up repeated the 11-document Emulator seed and passed all four representative queries with the Emulator owner token, while confirming anonymous reads still return 403. PR #37 reports implementation-backed Provider Management and Booking-creation catalogue additions; its diff remains separate from this register update. The catalogue is still partial for later capability schemas. Under the approved Project Owner decision in [OPEN_DECISIONS.md](OPEN_DECISIONS.md#tech-02--firestore-field-catalogue-final-composite-indexes-and-query-verification), the Owners of BE-BOOK-03, BE-CHAT-01, BE-REV-01, BE-NOTIF-01, and BE-MEDIA-01 complete their own catalogue sections and closure evidence as part of those task handoffs. SH-DB-01 is complete when those sections and its other acceptance evidence are present; separate catalogue acceptance from Amir is not required. Amir remains the registered SH-DB-01 WBS Owner; the decision delegates remaining schema deliverables and closure evidence, not WBS ownership.
**Evidence:** [PR #13](https://github.com/Fahd74/fe_alkhedma/pull/13), [PR #18](https://github.com/Fahd74/fe_alkhedma/pull/18), [14 Dec follow-up PR #37](https://github.com/Fahd74/fe_alkhedma/pull/37), [13 Dec verification](../evidence/database/SH-DB-01-verification-2026-12-13.md), [14 Dec follow-up](../evidence/database/SH-DB-01-followup-2026-12-14.md), [approved distribution and closure decision](OPEN_DECISIONS.md#tech-02--firestore-field-catalogue-final-composite-indexes-and-query-verification).
**Start gate:** After Backend foundation and API contract

**Deliverable**

Firestore index manifests, static reference-data seed, emulator fixtures and documented query/index mapping.

**Acceptance criteria**

All approved query patterns have required indexes or documented exemptions; original service categories and governorates are seeded consistently; fixtures cover Customer and Provider roles.

**Definition of Done**

Indexes deploy to test project/emulator; seed is repeatable; representative queries pass; the field-catalogue sections assigned by the 14 Dec 2026 Project Owner decision are completed through the affected Backend task handoffs.

**Codex support**

High: Codex can check index files, run emulator scripts and query tests.

### `SH-SEC-01` — Firestore Security Rules and authorization matrix implementation

**Workstream:** Security Foundation  
**Human Owner:** Ramez  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-14  
**Dependencies:** SH-DB-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (14 Dec 2026):** `Accepted by Human Owner / Reviewer` — Fahd confirmed that human reviews were complete; PR #31 was accepted and merged to `main` at `af38f0e805613e9346438e196620ee18aa38e1b5`. PR #11 was closed without merge after Fahd directed acceptance of the updated PR #31.

**Evidence:** [PR #31](https://github.com/Fahd74/fe_alkhedma/pull/31); merged-main Firestore Emulator tests 10/10 and Backend identity/access tests 12/12 on 14 Dec 2026.
**Start gate:** Security gate before protected direct-read integration

**Deliverable**

Executable Firestore Rules plus role/resource/action authorization matrix and Backend authorization test helpers.

**Acceptance criteria**

Client direct access is limited to the approved read allowlist; client business writes are denied; Booking/Chat/address reads enforce role and participant ownership; Backend checks token, role, ownership and state.

**Definition of Done**

Rules compile and pass emulator positive/negative tests; unauthorized access attempts are denied; no Admin credential exists in Flutter.

**Codex support**

High: Codex can author and run emulator security tests and inspect threat boundaries. Any review the Agent cannot perform is optional/non-blocking and must be disclosed.

### `SH-API-02` — Flutter API client and integration layer

**Workstream:** Shared Foundation  
**Human Owner:** Omnia  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-13  
**Dependencies:** SH-FL-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  

**Current status (20 Dec 2026):** `Implemented — Not Verified` — reusable `ApiClient`, Firebase ID-token interceptor, typed API error mapping, pagination, `Idempotency-Key`, `expectedVersion`, timeout and safe retry behavior are present in `lib/core/network/` with coverage in `test/core/network/api_client_test.dart`. The implementation is also recorded in merged PRs [#57](https://github.com/Fahd74/fe_alkhedma/pull/57) and [#86](https://github.com/Fahd74/fe_alkhedma/pull/86). Clean analyzer evidence and final task handoff are not recorded; `flutter analyze --no-pub` currently reports repository-wide info diagnostics, including an `ApiClient` style diagnostic.
**Start gate:** After Flutter foundation and API contract

**Deliverable**

Reusable API client, Firebase ID-token interceptor, JSON/error mapping, pagination support, idempotency key and expectedVersion request support.

**Acceptance criteria**

All protected requests attach a valid token; 401/403/404/409 and validation errors map to typed app states; mutation retries never create a new key silently.

**Definition of Done**

Unit tests cover token injection, error mapping, timeout and retry behavior; analyzer passes.

**Codex support**

High: Codex can generate client tests and verify contract consistency.

### `SH-DS-01` — Design System implementation from completed Figma

**Workstream:** Shared UI  
**Human Owner:** Alaa  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-12  
**Dependencies:** —  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** Start immediately — Figma is already complete

**Deliverable**

Flutter theme, typography, colors, spacing, reusable fields, buttons, cards, dialogs and loading/empty/error states matching the approved Figma.

**Acceptance criteria**

Shared components are implemented from the completed Figma; no new Figma design scope is introduced; RTL and accessibility labels are supported.

**Definition of Done**

Reusable components compile and preview/demo screen exists. The Agent compares the rendered result with supplied Figma where it can; otherwise visual comparison is Not Run/Not Verified and non-blocking for Agent handoff.

**Codex support**

Medium: Codex can implement components, run widget tests and compare available renders with Figma; unavailable visual comparison is optional/non-blocking.

### `POC-HOST-01` — PythonAnywhere Free hosting PoC (Render Free blocked)

**Workstream:** Technical Spike  
**Human Owner:** Amir  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-11  
**Dependencies:** SH-BE-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (17 Dec 2026):** `Accepted by Human Owner / Reviewer` (PR #6 merged). The Render Free route is blocked because creating the free web service required payment-card details; the PythonAnywhere Free PoC is deployed at https://ameerunseen.pythonanywhere.com with `/health` verified over HTTPS and no payment method. Test/demo only: monthly expiry/renewal, one web worker, outbound allowlist, cold-start evidence partial, not production approval.  
**Evidence:** [PR #6](https://github.com/Fahd74/fe_alkhedma/pull/6) and [docs/ops/POC-HOST-01.md](../ops/POC-HOST-01.md) record the deployment, health check, limits and recommendation.  
**Start gate:** Start immediately — independent spike

**Deliverable**

Documented deployment smoke test, cold-start measurements, outbound connectivity, process/worker limits and hosting recommendation (PythonAnywhere Free test/demo; Render Free blocked).

**Acceptance criteria**

One Flask test deployment is reachable over HTTPS; health checks work; cold-start and free-tier constraints are recorded; no billing is enabled.

**Definition of Done**

Evidence includes test URL, timestamps, observed limits, logs and a clear pass/fail recommendation; the Render Free blockage and PythonAnywhere Free PoC result are recorded in [docs/ops/POC-HOST-01.md](../ops/POC-HOST-01.md).

**Codex support**

Medium: Codex can deploy/check endpoints and collect logs when authorized and accessible; record account/free-tier limits from available evidence. Unavailable provider-side checks are Not Verified and non-blocking for Agent handoff.

### `POC-EMAIL-01` — Brevo OTP email delivery PoC

**Workstream:** Technical Spike  
**Human Owner:** Ramez  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-11  
**Dependencies:** SH-BE-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** Start immediately — independent spike

**Deliverable**

Successful and failed OTP email delivery samples, sender verification and provider-limit notes.

**Acceptance criteria**

A test OTP can be sent to an authorized test inbox; delivery failure is handled without exposing the code in logs; no production credentials are committed.

**Definition of Done**

Success/failure results and limitations are recorded; free-tier suitability is marked verified or blocked.

**Codex support**

Medium: Codex can run adapter tests; sender/domain and inbox delivery must be checked by a person.

### `POC-FCM-01` — FCM delivery and Android permission PoC

**Workstream:** Technical Spike  
**Human Owner:** Bilal  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-13  
**Dependencies:** SH-FL-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — Flutter FCM permission/token implementation and automated permission-state coverage are present. Physical Android permission behavior, token retrieval and test-push receipt remain unverified: the Android build attempt was blocked before an APK was produced or installed. Evidence: [FL-NOTIF-01 verification, 16 Dec 2026](../evidence/notifications/FL-NOTIF-01-verification-2026-12-16.md). No separate POC-FCM evidence report or Owner handoff is recorded.
**Start gate:** After Flutter foundation — independent spike

**Deliverable**

Android test app registers a device token and receives a test push; permission behavior and denied-permission state are documented.

**Acceptance criteria**

A test notification is received on a supported Android test device; denied permission does not cause repeated prompting; only backend code initiates business-event sends.

**Definition of Done**

Token registration and notification receipt evidence are saved; a denied-permission scenario is verified.

**Codex support**

Medium: Codex can build/run tests; actual push receipt and OS permission need a device.

### `POC-MEDIA-01` — Supabase Storage Free upload/download PoC

**Workstream:** Technical Spike  
**Human Owner:** Monir  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-12  
**Dependencies:** SH-FL-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** Start immediately — independent spike

**Deliverable**

Test bucket and private upload/download flow, signed URL behavior and free-tier/privacy evidence.

**Acceptance criteria**

A permitted test file uploads and downloads using short-lived signed URLs; unauthorized access is denied; no Firebase Storage/Blaze dependency is introduced.

**Definition of Done**

PoC includes file metadata, URL expiry check, access-denial test and documented free-tier limits.

**Codex support**

Medium: Codex can run API/storage tests and inspect account quotas/privacy settings when accessible; unavailable provider-side checks are Not Verified and non-blocking.

### `SH-INFRA-01` — CI/CD, environment configuration, health checks and logs

**Workstream:** Shared Operations  
**Human Owner:** Amir  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-18  
**Dependencies:** POC-HOST-01, SH-BE-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After hosting PoC and Backend foundation

**Deliverable**

Repeatable test deployment workflow, environment matrix, secret handling, health checks, structured logs and rollback instructions.

**Acceptance criteria**

A clean deployment can be repeated from documented steps; no secrets are stored in Git or Flutter; logs and health checks identify startup/runtime failures.

**Definition of Done**

Pipeline succeeds from a clean commit; rollback path is documented and tested once; the recorded hosting decision (PythonAnywhere Free test/demo; Render Free blocked) is followed.

**Codex support**

High: Codex can prepare workflow files and run deployment checks when authorized. Live provider actions unavailable to the Agent are optional/non-blocking; escalate only a genuinely unresolved project decision to the Team Leader.

### `BE-AUTH-01` — Authentication, OTP and password-reset lifecycle

**Workstream:** Backend Capability  
**Human Owner:** Ramez  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-14  
**Dependencies:** SH-BE-01, SH-API-01, POC-EMAIL-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After API contract and email PoC

**Deliverable**

Flask flows for registration OTP, OTP verification/account creation, email/password sign-in integration and password reset.

**Acceptance criteria**

OTP follows approved expiry/resend/attempt rules; Firebase identity and UserAccount lifecycle remain consistent; pending verification has no app access; errors follow API contract.

**Definition of Done**

Unit/API tests cover valid, expired, reused, incorrect and rate-limited OTP; Firebase Auth test flow passes.

**Codex support**

High: Codex can write/run pytest and emulator-backed auth tests; email delivery requires live PoC.

### `BE-ACCOUNT-01` — UserAccount and role-specific profile APIs

**Workstream:** Backend Capability  
**Human Owner:** Ramez  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-15  
**Dependencies:** BE-AUTH-01, SH-DB-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — current-account/profile read and permitted profile-update APIs are implemented; PR #110 fixes the profile-picture media TOCTOU gap (a falsy transactional-validator result now raises `ProfilePictureNotUsable` instead of attaching an unusable asset). Live Firestore/device proof remains Not Verified. Evidence: [BE-ACCOUNT-01 TOCTOU fix, 20 Dec 2026](../evidence/BE-ACCOUNT-01-profile-media-toctou-2026-12-20.md).  
**Start gate:** After Auth, DB fixtures and API contract

**Deliverable**

Current-account/profile read and permitted profile-update operations for shared UserAccount and matching role profile.

**Acceptance criteria**

Each account has one fixed role and only the matching profile; shared name/photo/basic data stay in UserAccount; bio/experience and customer default address remain in their approved profiles.

**Definition of Done**

API tests cover role/profile boundaries, ownership and invalid role mutation; response DTO matches OpenAPI.

**Codex support**

High: Codex can generate DTO/unit/API tests and review ownership checks.

### `BE-PROV-01` — Provider Management APIs

**Workstream:** Backend Capability  
**Human Owner:** Amir  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-14  
**Dependencies:** SH-BE-01, SH-DB-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After DB model and API contract

**Deliverable**

Provider service replacement, coverage-set replacement, weekly working-schedule replacement and ProviderProfile update APIs.

**Acceptance criteria**

One service per Provider; minimum starting price is EGP 300; at least one governorate remains; schedule rules and prospective-only effect on future discovery/requests are enforced.

**Definition of Done**

Tests cover atomic replacement, duplicate governorates, last coverage removal, schedule validation and preservation of existing bookings.

**Codex support**

High: Codex can run domain/API tests and test boundary cases.

### `BE-DISC-01` — Discovery and Provider Details APIs

**Workstream:** Backend Capability  
**Human Owner:** Amir  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-16  
**Dependencies:** BE-PROV-01, SH-DB-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — provider search, category/governorate filtering, rating/price sorting, provider details and signed cursor pagination are implemented. On 20 Dec 2026 three audited defects were fixed (deleted-account details 404, any-word name search with a precondition-safe one-time backfill tool, and cursor paging surviving cursor-document deletion) plus review follow-ups (`last_update_time` conflict safety, CLI Emulator support, finite rating cursor check). Agent-executed evidence: 30 Discovery/OpenAPI unit tests passed, 2/2 `test_discovery_emulator.py` passed on Firestore Emulator, and the backfill CLI passed dry-run/apply/re-run smoke on Emulator. Live Firestore (`fe-alkhedma`) and the live backfill run remain Not Verified (no live credentials on this machine). Evidence: [BE-DISC-01 fixes, 20 Dec 2026](../evidence/discovery/BE-DISC-01-fixes-2026-12-20.md).  
**Start gate:** After Provider Management API and DB indexes

**Deliverable**

Provider search, category/governorate filtering, sorting, provider details and paginated results.

**Acceptance criteria**

Optional `name` searches the normalized provider name by prefix of any word or of the full name; optional `serviceCategoryId` and required `governorateId` filters combine with AND when supplied. Governorate is the only geographic filter; rating sort puts no-review providers last; price sort uses starting price; cursor is opaque. *(Clarified 20 Dec 2026 per approved decision `D-04`; see [BE-DISC-01 decision evidence](../evidence/discovery/BE-DISC-01-fixes-2026-12-20.md) and the [OpenAPI contract](../api/openapi.json).)*

**Definition of Done**

Query tests cover combined AND filters, sorting ties, no-review providers and pagination without duplicates.

**Codex support**

High: Codex can run query/API tests and detect pagination errors.

### `BE-BOOK-01` — Booking creation, initial offer and booking read APIs

**Workstream:** Backend Capability  
**Human Owner:** Fares  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-14  
**Dependencies:** SH-BE-01, SH-DB-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — booking creation/initial offer/participant reads are implemented; PR #113 adds `POST /bookings/party-display/batch`, passes clarification media `purpose=`, dispatches the 6 missing approved notifications post-commit, and fixes party-display edge cases (third participant 404, deleted-counterpart placeholder, non-document IDs 422, batch reads instead of N+1). Merge after PR #112 (BE-NOTIF-01 payload). Live Firestore/device proof remains Not Verified. Evidence: [BE-BOOK-01 party-display and notifications, 20 Dec 2026](../evidence/booking/BE-BOOK-01-party-display-notifications-2026-12-20.md).  
**Start gate:** After DB and API contract

**Deliverable**

Atomic Booking creation with Customer request details, BookingAddressSnapshot, ProviderServiceSnapshot, initial offer and requested appointment; participant reads/lists.

**Acceptance criteria**

A booking cannot be created without its initial offer and requested appointment; snapshots are immutable; images and description obey SRS limits; server owns state and price checks.

**Definition of Done**

Tests prove transaction atomicity, authorization, minimum-price validation, immutable snapshots and duplicate-request idempotency.

**Codex support**

High: Codex can write transaction/API tests and inspect Firestore emulator evidence.

### `BE-BOOK-02` — Booking negotiation and acceptance APIs

**Workstream:** Backend Capability  
**Human Owner:** Fares  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-15  
**Dependencies:** BE-BOOK-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Booking core

**Deliverable**

PriceOffer and AppointmentProposal creation/response plus atomic acceptance when both price and appointment are agreed.

**Acceptance criteria**

Accepted is reached only when both price and appointment are agreed; proposal history is retained; current appointment remains until a reschedule proposal is accepted.

**Definition of Done**

Tests cover both-party actions, invalid transitions, proposal history, expectedVersion conflicts and idempotent retries.

**Codex support**

High: Codex can generate state-machine and concurrency tests.

### `BE-BOOK-03` — Booking clarification, cancellation and lifecycle transitions

**Workstream:** Backend Capability  
**Human Owner:** Fares  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-16  
**Dependencies:** BE-BOOK-02  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After negotiation/acceptance core

**Deliverable**

Clarification flow, rejection, cancellation, post-acceptance rescheduling and provider execution status commands.

**Acceptance criteria**

Only one Clarification is open; one Customer response is accepted; cancellation follows allowed stages; no cancellation after On The Way; On The Way is optional; only Provider completes; no expiry/deadline logic.

**Definition of Done**

Tests cover each allowed/denied transition and clarify no Expired status, no time-based reminders and no automatic overlap prevention.

Update the shared [Firestore field catalogue](../database/SH-DB-01-field-catalogue.md) with implementation-backed fields and approved contract constraints for Booking clarification and status-history documents implemented by this task. Include field types, required/optional/null behavior, validation constraints, allowed values and timestamps when evidenced; flag unresolved details instead of guessing. This catalogue section is part of this task's handoff and the approved distributed SH-DB-01 closure evidence.

**Codex support**

High: Codex can automate state-transition matrix and API tests.

### `BE-CHAT-01` — Chat message send and authorized realtime read path

**Workstream:** Backend Capability  
**Human Owner:** Ramez  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-16  
**Dependencies:** BE-BOOK-02, SH-SEC-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (15 Dec 2026):** `Implemented — Not Verified` on branch `task/BE-CHAT-01-chat-message-send` — `POST` and `GET /api/v1/bookings/{bookingId}/chat/messages` are implemented against the frozen `MessageCreate`/`Message`/`listChatMessagesResponse` contracts with participant-only access, Booking-status revalidation inside the transaction, message creation plus `latestActivityAt` atomicity, Idempotency-Key replay, and signed cursor pagination. The `bookingChats` catalogue section is complete. Agent-executable evidence: 21 Chat API tests, 15 Chat Emulator tests, 274 passed in the Emulator-backed Backend suite, and a Security Rules suite of 11 passed / 0 failed. The authorized Security Rules change splits the `bookingChats/{bookingId}/messages` rule into `allow get` (keeping the `isSafeMessage` projection guard) plus `allow list` authorized by participant identity and Booking state, so the approved participant realtime listener path works; the message shape stays enforced on `get` and by the Backend writer. Deployed-index confirmation and physical-device listener behavior are Not Verified. Evidence: `docs/evidence/chat/BE-CHAT-01-verification-2026-12-15.md`. Owner acceptance is pending.
**Start gate:** After Booking acceptance and Security Rules gate

**Deliverable**

Text-only message command through Flask plus approved participant-only Firestore realtime read path.

**Acceptance criteria**

Chat is writable only after Accepted and read-only after booking closure; only participants can read; no chat attachments or chat-message push; client cannot write directly.

**Definition of Done**

Positive/negative rules and API tests cover non-participant, pre-acceptance, closed booking and message-length limit.

Update the shared [Firestore field catalogue](../database/SH-DB-01-field-catalogue.md) with implementation-backed fields and approved contract constraints for the BookingChat aggregate and messages implemented by this task. Include field types, required/optional/null behavior, validation constraints, allowed values and timestamps when evidenced; flag unresolved details instead of guessing. This catalogue section is part of this task's handoff and the approved distributed SH-DB-01 closure evidence.

**Evidence:** [15 Dec verification](../evidence/chat/BE-CHAT-01-verification-2026-12-15.md); Chat catalogue section in [SH-DB-01 field catalogue](../database/SH-DB-01-field-catalogue.md#be-chat-01--chat-fields-implemented); query row in [SH-DB-01 query/index mapping](../database/SH-DB-01-query-index-mapping.md).

**Codex support**

High: Codex can run emulator rules/API tests; protected direct-read integration waits for security gate.

### `BE-REV-01` — Reviews and Provider replies APIs

**Workstream:** Backend Capability  
**Human Owner:** Fares  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-17  
**Dependencies:** BE-BOOK-03, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Booking completion transitions

**Deliverable**

Review publication and one immutable Provider reply; RatingSummary update.

**Acceptance criteria**

Review is allowed only after Completed; one review per booking; no edit/delete after publication; one Provider reply; publication and rating update are atomic.

**Definition of Done**

Tests cover eligibility, duplicate attempts, immutable records and transaction rollback.

Update the shared [Firestore field catalogue](../database/SH-DB-01-field-catalogue.md) with implementation-backed fields and approved contract constraints for Review and Provider Rating Summary documents implemented by this task. Include field types, required/optional/null behavior, validation constraints, allowed values and timestamps when evidenced; flag unresolved details instead of guessing. This catalogue section is part of this task's handoff and the approved distributed SH-DB-01 closure evidence.

**Codex support**

High: Codex can run API and transaction tests.

### `BE-NOTIF-01` — Device registration and business-event push delivery

**Workstream:** Backend Capability  
**Human Owner:** Ramez  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-16  
**Dependencies:** BE-AUTH-01, POC-FCM-01, SH-API-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — device registration and direct post-commit best-effort FCM delivery are implemented (16 Dec status: emulator verified, physical FCM Not Verified, owner acceptance pending; evidence in `docs/evidence/notifications/BE-NOTIF-01-verification-2026-12-14.md`, `BE-NOTIF-01-followup-2026-12-15.md`, `BE-NOTIF-01-policy-fix-2026-12-16.md`). PR #112 adds the generic Arabic notification payload (title/body per approved event type, zero private details) with Android `booking_updates` channel/default sound and APNS alert/sound fields, keeping the minimal `data` payload unchanged; merge before PR #113. Physical FCM delivery remains Not Verified. Evidence: [BE-NOTIF-01 FCM payload, 20 Dec 2026](../evidence/notifications/BE-NOTIF-01-fcm-payload-2026-12-20.md).

**Start gate:** After Auth and FCM PoC

**Deliverable**

Device registration endpoints and direct post-commit best-effort FCM send adapter for approved business events; technical send outcome logging and immediate invalid-token deactivation.

**Acceptance criteria**

FCM is attempted only after business Commit; failure never rolls back business state; no notification Queue, Outbox, Worker or scheduled retry exists; invalid/unregistered tokens are deactivated and outcomes logged.

**Definition of Done**

Positive/negative device-registration and FCM-send tests pass; failed-send log and invalid-token deactivation are evidenced; no queue/worker/retry code is introduced.

Update the shared [Firestore field catalogue](../database/SH-DB-01-field-catalogue.md) with implementation-backed fields and approved contract constraints for device-registration and notification-send-log documents implemented by this task. Include field types, required/optional/null behavior, validation constraints, allowed values and timestamps when evidenced; flag unresolved physical paths or schema details instead of guessing. This catalogue section is part of this task's handoff and the approved distributed SH-DB-01 closure evidence.

**Codex support**

High: Codex can run adapter/unit tests; live delivery is verified in PoC.

### `BE-MEDIA-01` — Shared Media signed-URL and metadata lifecycle

**Workstream:** Backend Capability  
**Human Owner:** Amir  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-17  
**Dependencies:** SH-BE-01, SH-API-01, POC-MEDIA-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — shared media signed-URL/metadata lifecycle is implemented; PR #111 requires a clarification asset to be attached to a clarification request/response before the counterpart can download it (draft uploads stay owner-only). Live Flask→Supabase upload/download proof remains Not Verified, and clarification E2E additionally needs PR #113 (BE-BOOK-01 clarification `purpose=`). Evidence: [BE-MEDIA-01 clarification draft privacy, 20 Dec 2026](../evidence/media/BE-MEDIA-01-clarification-draft-privacy-2026-12-20.md).  
**Start gate:** After storage PoC and API contract

**Deliverable**

Authenticated media metadata validation and signed upload/download URL endpoints; ownership and cleanup eligibility checks.

**Acceptance criteria**

Private objects are not public; upload/download URLs expire according to the approved TTL; only eligible owner/participant can obtain access; file count/type/size limits are enforced.

**Definition of Done**

API tests cover ownership, expiry, metadata and unauthorized access; live upload/download proof is attached.

Update the shared [Firestore field catalogue](../database/SH-DB-01-field-catalogue.md) with implementation-backed fields and approved contract constraints for MediaAsset documents implemented by this task. Include field types, required/optional/null behavior, validation constraints, allowed values and timestamps when evidenced; flag unresolved details instead of guessing. This catalogue section is part of this task's handoff and the approved distributed SH-DB-01 closure evidence.

**Codex support**

High: Codex can run API/contract tests; provider limits require live PoC.

### `FL-AUTH-01` — Authentication, onboarding and OTP screens

**Workstream:** Flutter Capability  
**Human Owner:** Bilal  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-15  
**Dependencies:** SH-FL-01, SH-API-02, SH-DS-01, BE-AUTH-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Flutter base, API client, Design System and Auth API

**Deliverable**

Arabic RTL registration, OTP verification, sign-in and password-reset user journeys.

**Acceptance criteria**

Required fields/role constraints are represented; email OTP is mandatory before app access; sign-in uses email/password; no phone OTP/sign-in is introduced.

**Definition of Done**

Widget tests cover field validation, loading, API errors, OTP retry and navigation; Android flow passes.

**Codex support**

High: Codex can run widget tests and analyzer; email delivery must be live-verified separately.

### `FL-PROV-01` — Provider setup and profile management UI

**Workstream:** Flutter Capability  
**Human Owner:** Alaa  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-15  
**Dependencies:** SH-FL-01, SH-API-02, SH-DS-01, BE-PROV-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Provider APIs and shared Flutter layer

**Deliverable**

Provider profile, one service, coverage and recurring weekly schedule screens.

**Acceptance criteria**

User can complete setup only with one valid service, at least one governorate and one valid working period; edits do not rewrite existing bookings.

**Definition of Done**

Widget/repository tests cover setup validation, replacement behavior and API errors; RTL screens are reviewed against Figma.

**Codex support**

High: Codex can run widget/repository tests and inspect available renders against Figma; unavailable visual comparison is optional/non-blocking.

### `FL-DISC-01` — Discovery, search, filters and Provider Details UI

**Workstream:** Flutter Capability  
**Human Owner:** Doaa  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-17  
**Dependencies:** SH-FL-01, SH-API-02, SH-DS-01, BE-DISC-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — customer discovery home tab with governorate/category/name filters, rating/price sorting, cursor pagination, stale-cache display, provider details with published reviews/replies, booking handoff, and PR #115 review fixes (logout, Firebase `ownerUid` alignment, race-safe cache paging, dropdown/avatar/a11y/deep-link hardening) are implemented (on Doaa's behalf with Team Leader approval). Agent-executed evidence: 43 discovery tests and the full Flutter suite (221) passed, analyze 0 errors / 0 warnings. Live backend/device journey (INT-DISC-01) and Figma file comparison remain Not Verified. Evidence: [FL-DISC-01, 20 Dec 2026](../evidence/discovery/FL-DISC-01-2026-12-20.md).  
**Start gate:** After Discovery API and shared UI

**Deliverable**

Search list, provider cards/details, category and governorate filters, sorting and pagination UI.

**Acceptance criteria**

Only approved filters are exposed; no city/distance/GPS filters; rating/price sorting and empty/loading/error states behave as specified.

**Definition of Done**

Widget tests cover filter combinations, sort controls, pagination and stale-cache display. The Agent performs available visual comparison; unavailable visual comparison is recorded as Not Run/Not Verified and is non-blocking.

**Codex support**

High: Codex can run widget tests and inspect available renders; any unavailable visual review is optional/non-blocking.

### `FL-BOOK-01` — Customer booking request and initial offer UI

**Workstream:** Flutter Capability  
**Human Owner:** Aya  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-15  
**Dependencies:** SH-FL-01, SH-API-02, SH-DS-01, BE-BOOK-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Booking API and shared Flutter layer

**Deliverable**

Customer booking form with required problem description, optional single image and initial price offer.

**Acceptance criteria**

Booking draft includes required fields; image limit is one in MVP; user sees server validation; local save does not imply a submitted booking.

**Definition of Done**

Widget/repository tests cover form validation, draft save, image count and submission outcomes.

**Codex support**

High: Codex can run widget/repository tests and simulate API failures.

### `FL-BOOK-02` — Provider response, negotiation and booking lifecycle UI

**Workstream:** Flutter Capability  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-17  
**Dependencies:** FL-BOOK-01, BE-BOOK-02, BE-BOOK-03  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Booking core APIs and initial booking UI

**Deliverable**

Provider booking inbox/details, offer and appointment proposals, clarification request/reply, cancellation, rescheduling and execution status screens.

**Acceptance criteria**

UI actions match allowed statuses/actors; it does not add expiry, deadlines, automatic reminders or unsupported cancellation actions; server remains authoritative.

**Definition of Done**

Widget tests cover role-specific actions and all principal status branches; API 409 and validation states are visible.

**Codex support**

High: Codex can run state/widget tests and inspect available interaction behavior; any review the Agent cannot perform is optional/non-blocking.

### `FL-CHAT-01` — Text-only chat UI and local message draft

**Workstream:** Flutter Capability  
**Human Owner:** Bilal  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-17  
**Dependencies:** FL-AUTH-01, BE-CHAT-01, SH-API-02, FL-OFF-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Auth, Chat API and local Draft store

**Deliverable**

Chat screen for Accepted bookings, realtime message display and locally retained unsent text draft.

**Acceptance criteria**

Chat opens only for eligible participants after Accepted; it becomes read-only after closure; no file attachments; failed send retains the text draft.

**Definition of Done**

Widget tests cover empty/loading/new message/read-only and failed-send states; message length limit is enforced client-side and server-side.

**Codex support**

High: Codex can run widget and repository tests.

### `FL-NOTIF-01` — Notification permission, device token and notification routing

**Workstream:** Flutter Capability  
**Human Owner:** Alaa  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-17  
**Dependencies:** POC-FCM-01, BE-NOTIF-01, SH-API-02  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After FCM PoC and backend notification endpoint

**Deliverable**

Contextual Android notification permission prompt, device registration and notification tap routing.

**Acceptance criteria**

Contextual Android notification permission explanation appears after login; request is not automatically repeated after denial; Flutter registers/updates the device token and routes received notifications.

**Definition of Done**

Android permission flow and no-repeat-after-denial state pass tests; token registration and notification routing are verified on target Android versions.

**Codex support**

Medium: Codex can test state logic; actual permission/push receipt needs Android device or emulator.

### `FL-REV-01` — Review submission and Provider reply UI

**Workstream:** Flutter Capability  
**Human Owner:** Aya  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-18  
**Dependencies:** BE-REV-01, SH-API-02, SH-DS-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Reviews API

**Deliverable**

Customer review form after Completed and Provider single-reply form.

**Acceptance criteria**

Review is available only after Completed; comment optional; published review/reply is immutable; UI reflects one-per-booking rules.

**Definition of Done**

Widget tests cover eligibility, validation, duplicate/immutable response and error states.

**Codex support**

High: Codex can run widget tests and API mocks.

### `FL-MEDIA-01` — Image selection, compression and signed media flow

**Workstream:** Flutter Capability  
**Human Owner:** Alaa  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-18  
**Dependencies:** BE-MEDIA-01, POC-MEDIA-01, SH-DS-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After storage PoC and Media API

**Deliverable**

Image selection/preview/compression and signed upload/download adapter for Booking and Clarification use cases.

**Acceptance criteria**

Supported formats and 5 MB input limit are enforced; image count follows actor/scenario limits; compressed file is uploaded privately using signed URL; chat/review attachments are absent.

**Definition of Done**

Tests cover invalid format/size, compression output, cancelled upload and retry; live Storage PoC passes.

**Codex support**

High: Codex can run local processing and mocked API tests; live upload check needs provider credentials.

### `FL-OFF-01` — Drift local schema and encrypted persistence

**Workstream:** Offline Capability  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-12  
**Dependencies:** SH-FL-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Flutter foundation — Offline design baseline is defined

**Deliverable**

Versioned Drift schema for cache metadata, provider/search cache, reviews, booking snapshots, account profile, drafts and draft-media metadata; SQLCipher key protected by Android Keystore.

**Acceptance criteria**

Only permitted cached read models and unsent drafts are stored; no server transaction is treated as completed; private rows are account-scoped; passwords/OTP/service secrets are not stored.

**Definition of Done**

Migration tests pass; encrypted DB opens after restart; wrong/missing key fails safely; draft files are encrypted in app-private storage.

**Codex support**

High: Codex can build schema/migrations and run Drift tests; Keystore behavior needs Android verification.

### `FL-OFF-02` — Cache TTL, refresh triggers and stale-draft conflict flow

**Workstream:** Offline Capability  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-17  
**Dependencies:** FL-OFF-01, SH-API-02, BE-BOOK-01, BE-BOOK-02  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Local DB, API client and Booking version contracts

**Deliverable**

Refresh coordinator, TTL enforcement, deduplicated read refresh, draft base-version metadata and manual conflict-review UI/logic.

**Acceptance criteria**

Connectivity restore, app resume and screen entry refresh stale cache; failed reads preserve stale cache; business drafts are never auto-submitted; changed Booking.version produces explicit review and 409 handling.

**Definition of Done**

Tests cover TTL boundaries, deduplicated refresh, stale read fallback, unchanged/changed version, blocked action and uncertain network result.

**Codex support**

High: Codex can run deterministic offline/conflict tests; network toggling on real Android needs device test.

### `INT-AUTH-01` — Authentication and account journey integration

**Workstream:** Integration  
**Human Owner:** Ramez  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-16  
**Dependencies:** BE-AUTH-01, BE-ACCOUNT-01, FL-AUTH-01, SH-SEC-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Auth/Account APIs, Auth UI and Security gate

**Deliverable**

Integrated registration → email OTP → account/profile creation → sign-in → password reset journey.

**Acceptance criteria**

Verified Customer and Provider accounts can enter only their permitted app flows; unverified account cannot access protected resources.

**Definition of Done**

Integration tests pass in test environment; at least one Customer and one Provider test account are verified end-to-end.

**Codex support**

High: Codex can run emulator/API/UI tests; email inbox receipt requires PoC.

### `INT-PROV-01` — Provider setup and listing integration

**Workstream:** Integration  
**Human Owner:** Amir  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-19  
**Dependencies:** BE-PROV-01, FL-PROV-01, BE-MEDIA-01, FL-MEDIA-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Provider and Media capabilities

**Deliverable**

Integrated provider profile, service, coverage, schedule and profile-media setup.

**Acceptance criteria**

A Provider can finish setup and become discoverable only after required service, coverage and working schedule are valid.

**Definition of Done**

Test Provider is searchable after setup; invalid setup remains undiscoverable; changes do not alter existing booking snapshots.

**Codex support**

High: Codex can run API/UI integration tests; image upload needs live Storage test.

### `INT-DISC-01` — Discovery API and Flutter integration

**Current status (20 Dec 2026):** `Implemented — Not Verified` — guarded representative seed (dry-run default, non-production guard, cleanup), Flask-route integration tests over seeded data (AND filters incl. any-word Arabic name, rating sort with unreviewed last, price sort, 3-page cursor pagination without duplicates, details journey), and INT gap fixes (fresh-cache restart pagination recovery, stuck `isLoadingMore`, manual governorate overwrite, Android INTERNET/cleartext-debug) are implemented (on Monir's behalf with Team Leader approval; local LAN backend first, Amir redeploy later). Agent-executed evidence: backend 398 passed/47 skipped, Flutter 256 passed, analyze 0 errors/0 warnings. Live Firestore/device journey and PythonAnywhere redeploy remain Not Verified. Evidence: [INT-DISC-01, 20 Dec 2026](../evidence/discovery/INT-DISC-01-2026-12-20.md).

**Workstream:** Integration  
**Human Owner:** Monir  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-18  
**Dependencies:** BE-DISC-01, FL-DISC-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Discovery API and UI

**Deliverable**

Working search/filter/sort/provider-detail journey connected to backend.

**Acceptance criteria**

Results match governorate/category/name filters; cursor pagination and sorting work; no unsupported geographic filter is exposed.

**Definition of Done**

Integration tests cover representative data, no-review provider sorting and next-page behavior.

**Codex support**

High: Codex can run integration tests against fixtures.

### `INT-BOOK-01` — Booking, negotiation and clarification integration

**Workstream:** Integration  
**Human Owner:** Fares  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-18  
**Dependencies:** BE-BOOK-01, BE-BOOK-02, BE-BOOK-03, FL-BOOK-01, FL-BOOK-02  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Booking Backend and Flutter features

**Deliverable**

Connected Customer and Provider flow from booking creation through negotiation/clarification to accepted and execution statuses.

**Acceptance criteria**

Initial offer is created atomically; Accepted requires price and appointment agreement; state transitions obey SRS; history is consistent for both participants. The Customer and Provider booking flow is verified end to end across the Flutter app and Backend, including the relevant successful and negative paths.

**Scope update (14 Dec 2026):** Added the end-to-end Customer/Provider app-and-Backend flow verification criterion at Fahd's explicit instruction. Fares remains the task Owner and completes the remaining work under `INT-BOOK-01`.

**Definition of Done**

Main path and negative transition tests pass; booking version conflicts display latest server state; no unsupported Expired/deadline behavior appears.

**Codex support**

High: Codex can run API + emulator + Flutter integration tests.

### `INT-CHAT-01` — Chat and notification integration

**Workstream:** Integration  
**Human Owner:** Ramez  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-18  
**Dependencies:** BE-CHAT-01, BE-NOTIF-01, FL-CHAT-01, FL-NOTIF-01, SH-SEC-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Chat/Notification APIs, UI and Security gate

**Deliverable**

Participant-only realtime chat and approved business-event push delivery connected to Flutter.

**Acceptance criteria**

Only Accepted participants can chat; closed booking chat is read-only; no Chat push is sent; FCM token delivery is backend-initiated.

**Definition of Done**

Rules tests and one real device notification test pass; send-failure behavior is logged and does not roll back booking.

**Codex support**

High: Codex can run rule/API/widget suites; push receipt needs device verification.

### `INT-MEDIA-01` — Booking and Clarification media integration

**Workstream:** Integration  
**Human Owner:** Alaa  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-19  
**Dependencies:** BE-MEDIA-01, FL-MEDIA-01, POC-MEDIA-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Media API, Flutter flow and Storage PoC

**Deliverable**

End-to-end upload, attach-reference, authorized download and cleanup eligibility flow.

**Acceptance criteria**

Initial Booking and Customer clarification response each allow at most one optional image; Provider clarification request keeps up to three; regular Chat/Review has no attachments.

**Definition of Done**

Live upload/download passes; invalid and unauthorized files are rejected; temporary URLs expire as configured.

**Codex support**

High: Codex can run integration tests with authorized provider test credentials; record free-tier evidence when accessible. Unavailable account/dashboard checks are optional/non-blocking and remain Not Verified.

### `INT-REV-01` — Reviews and Provider reply integration

**Workstream:** Integration  
**Human Owner:** Fares  
**Size / Complexity:** S / 2 points  
**Planning target date:** 2026-12-19  
**Dependencies:** BE-REV-01, FL-REV-01, INT-BOOK-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Current status (20 Dec 2026):** `Implemented — Not Verified` — PR [#127](https://github.com/Fahd74/fe_alkhedma/pull/127) connects the Customer review entry (completed Booking details + History) and the Provider reply entry (own Provider Details from the dashboard). The `hasReview` Booking contract (Team Leader decision 20 Dec 2026) hides the entry once rated: Backend batch-resolves it per list page, Flutter reloads after the form returns, and a racing 409 `DUPLICATE_REVIEW` is terminal in the form. Full Flutter suite 266/266 and Backend suite 399 passed / 47 emulator-skipped on the PR branch; live Firestore/device proof remains Not Verified. Evidence: [INT-REV-01 verification, 20 Dec 2026](../evidence/reviews/INT-REV-01-verification-2026-12-20.md).  
**Start gate:** After completed Booking flow and Reviews UI

**Deliverable**

Customer review and Provider reply are connected to completed booking state.

**Acceptance criteria**

Review can be submitted once only after Completed; Provider can reply once; published content is immutable; rating summary updates.

**Definition of Done**

Two-role integration tests pass and review appears in Provider details.

**Codex support**

High: Codex can run API/widget/emulator tests.

### `INT-OFF-01` — Offline, cache and draft integration across features

**Workstream:** Integration  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-19  
**Dependencies:** FL-OFF-02, INT-BOOK-01, INT-CHAT-01, FL-REV-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Offline engine, Booking and Chat integrations, and Review/Provider reply UI; no dependency on full Reviews backend integration because local Draft wiring is a UI/local-storage concern.

**Deliverable**

Shared offline behavior wired into Booking, Chat, Review and Provider reply forms plus cached browsing/booking screens.

**Acceptance criteria**

Offline cache and Draft behavior is wired across Booking/Chat forms, Review and Provider-reply forms, and cached browsing/booking screens; no business mutation is replayed automatically.

**Definition of Done**

Cross-feature scenarios pass with airplane mode and reconnection; no draft or transaction is auto-sent.

**Codex support**

High: Codex can automate app/integration tests and run available emulator connectivity checks; physical-device transitions unavailable to the Agent are optional/non-blocking.

### `TEST-UNIT-01` — Backend domain, transaction and API test suite

**Workstream:** Quality & Testing  
**Human Owner:** Fares  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-19  
**Dependencies:** BE-BOOK-01, BE-BOOK-02, BE-BOOK-03, BE-REV-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After core Booking and Review APIs

**Deliverable**

Automated pytest coverage for critical domain rules, transactions, idempotency, version conflicts and API validation.

**Acceptance criteria**

Booking/Negotiation/Clarification/Reviews critical rules have positive and negative tests; transaction rollback and duplicate command behavior are tested.

**Definition of Done**

Agent runs the suite in the available local/test environment and records actual results; CI execution is optional when the Agent cannot operate the external pipeline. Failures from checks actually run are triaged; coverage is reported when available.

**Codex support**

Very high: Codex can author, run and repair deterministic tests; record findings and evidence without requiring owner sign-off.

### `TEST-SEC-01` — Security Rules and authorization negative/positive suite

**Workstream:** Quality & Testing  
**Human Owner:** Ramez  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-18  
**Dependencies:** SH-SEC-01, BE-AUTH-01, BE-ACCOUNT-01, BE-CHAT-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After Security Rules and relevant Backend paths

**Deliverable**

Automated emulator matrix for valid/invalid role, owner, participant, resource and booking-state access.

**Acceptance criteria**

All approved allow cases pass and deny cases fail closed; direct Flutter business writes are denied; non-participants cannot read protected Booking/Chat/address data.

**Definition of Done**

Agent runs the Rules suite repeatably in the available local Emulator environment and records evidence. External CI execution is optional when unavailable to the Agent; an unrun check is not marked Passed.

**Codex support**

Very high: Codex can generate/run emulator tests and inspect security boundaries; any review unavailable to the Agent is optional/non-blocking.

### `TEST-OFF-01` — Offline, TTL, Draft and Conflict test suite

**Workstream:** Quality & Testing  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-20  
**Dependencies:** INT-OFF-01, FL-OFF-02  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After INT-OFF-01 and FL-OFF-02; execute as part of System Testing on 20 Dec.

**Deliverable**

Automated test matrix for cache freshness, refresh triggers, drafts, stale booking versions and retry outcomes.

**Acceptance criteria**

All TTLs are honored; refresh is deduplicated; stale cache is preserved on read failure; no mutation is auto-sent; stale state requires user review.

**Definition of Done**

Drift, repository, state-management and integration tests pass; scenario evidence is attached.

**Codex support**

Very high: Codex can execute deterministic offline/conflict tests; Android network toggling needs device verification.

### `TEST-E2E-01` — End-to-end core Customer and Provider journeys

**Workstream:** Quality & Testing  
**Human Owner:** Fahd  
**Size / Complexity:** XL / 8 points  
**Planning target date:** 2026-12-20  
**Dependencies:** INT-AUTH-01, INT-PROV-01, INT-DISC-01, INT-BOOK-01, INT-CHAT-01, INT-MEDIA-01, INT-REV-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After all core integrations

**Deliverable**

Automated E2E suite and execution report covering registration, provider setup, discovery, booking, negotiation, chat, completion and review.

**Acceptance criteria**

A Customer and Provider can complete the core journey in the test environment; key negative branches include clarification, cancellation eligibility, unauthorized participant and stale-version rejection.

**Definition of Done**

The Agent runs the automated E2E suite on an available agreed test target and attaches actual logs/screenshots and seeded test-data references. If the target/platform or test accounts are unavailable to the Agent, record the run as Not Run/Not Verified; this does not block Agent handoff. No unrun journey is reported as passed.

**Codex support**

Very high: Codex can write/run the suite and review failures; Fahd owns test design, execution acceptance and final interpretation.

### `TEST-PERF-01` — 25-concurrent-user performance workload

**Workstream:** Quality & Testing  
**Human Owner:** Amir  
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-20  
**Dependencies:** SH-INFRA-01, BE-DISC-01, BE-BOOK-02, BE-CHAT-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** Use the non-production test environment prepared by SH-INFRA-01 by 18 Dec; do not wait for the final Release Candidate deployment.

**Deliverable**

Repeatable load-test scripts and report for Discovery, Booking, Negotiation and Chat under 25 concurrent users.

**Acceptance criteria**

Run a representative workload up to 25 concurrent users; record p50/p95, failures, environment constraints and SRS response-time acceptance; do not run destructive load against Production.

**Definition of Done**

When the Agent can access a safe representative environment, record test data, run parameters, percentile results and bottlenecks. If the required environment/workload is unavailable, record Not Run/Not Verified and the limitation; it is non-blocking for Agent handoff. Do not invent performance results.

**Codex support**

High: Codex can create/run load scripts; result validity depends on representative deployment and test data.

### `TEST-REG-01` — Android, connectivity and regression verification

**Workstream:** Quality & Testing  
**Human Owner:** Ramez<br>
**Size / Complexity:** M / 3 points  
**Planning target date:** 2026-12-20  
**Dependencies:** INT-AUTH-01, INT-PROV-01, INT-DISC-01, INT-BOOK-01, INT-CHAT-01, INT-REV-01, INT-OFF-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After all feature integrations

**Deliverable**

Regression checklist and execution evidence across Android 10+ supported emulator/device and normal/poor/offline network cases.

**Acceptance criteria**

Critical journeys pass; offline indicator and last successful sync are correct; drafts persist; app does not auto-submit; no release-blocking crash/regression remains.

**Definition of Done**

The Agent runs available emulator/automated regression checks and records Android profile/network conditions and actual outcomes. Physical-device, manual network-switching or other checks the Agent cannot execute are optional/non-blocking and remain Not Run/Not Verified.

**Codex support**

High: Codex can automate repeatable emulator checks. Physical-device and real-network interruption checks are optional/non-blocking when the Agent cannot execute them.

**Owner change (20 Dec 2026):** Reassigned from Aya to Ramez with Team Leader Fahd's approval, as conveyed by Ramez. See [OPEN_DECISIONS.md](OPEN_DECISIONS.md#13-approved-task-owner-change-20-december-2026).<br>

### `REL-01` — Release candidate backend deployment and release checklist

**Workstream:** Release & Readiness  
**Human Owner:** Amir  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-20  
**Dependencies:** SH-INFRA-01, TEST-UNIT-01, TEST-SEC-01, TEST-OFF-01, TEST-PERF-01, TEST-REG-01, TEST-E2E-01 (only applicable Agent-executable outputs; unavailable external/manual portions are non-blocking for Agent handoff)
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** Use the prepared non-production environment from SH-INFRA-01 and the results of applicable Agent-executable tests. External CI/CD, E2E-platform, performance, physical-device or manual checks the Agent cannot execute are optional/non-blocking for Agent handoff.

**Deliverable**

Release-candidate backend deployment, environment/config checklist, logs/health verification, rollback notes and build artifact handoff.

**Acceptance criteria**

When deployment is authorized and available to the Agent, the Release Candidate is reachable over HTTPS; health/log checks pass; environment configuration and rollback notes are verified; deployment evidence is attached. Agent-executable test results are recorded. Non-Agent-executable external test results are disclosed as Not Run/Not Verified and do not block Agent handoff; their absence must not be represented as successful release validation.

**Definition of Done**

Applicable Agent-executable checks have actual recorded results; no secrets are committed; deployment and health evidence are captured when the Agent can perform the authorized deployment; rollback notes are prepared. No separate cross-module/security reviewer is requested; the Fahd-or-Ramez-or-Amir PR review (any one final) applies only when another member authored the PR.

**Codex support**

High: Codex can inspect pipeline, run available smoke tests and review diffs. Live provider actions or external sign-off unavailable to the Agent are optional/non-blocking and must not be claimed as verified.

### `REVIEW-01` — Final technical review and Go/No-Go decision

**Workstream:** Release & Readiness  
**Human Owner:** Fahd  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-21  
**Dependencies:** TEST-E2E-01, TEST-PERF-01, TEST-REG-01, TEST-SEC-01, TEST-OFF-01, REL-01 (only applicable Agent-executable outputs; unavailable external/manual portions are non-blocking for Agent handoff)
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** After available Agent-executable test evidence and Release Candidate evidence; unavailable external/manual checks do not block Agent handoff.

**Deliverable**

Final defect register, readiness checklist, known limitations and Go/No-Go decision.

**Acceptance criteria**

The Agent prepares a defect/readiness report from available evidence; all known exceptions and unverified checks are explicit; scope still matches SRS v2.1 and no billing is enabled. Do not require a separate human review/sign-off beyond the Fahd-or-Ramez-or-Amir review (any one final) of a PR authored by another team member. Any release Go/No-Go is a separate release decision, not a task/PR acceptance gate.

**Definition of Done**

The evidence/defect report is prepared and limitations are explicit; any non-blocking issue has an owner and disposition; no unverified test is reported as passed. No separate signature or review is required for Agent handoff.

**Codex support**

High: Codex can prepare evidence and perform independent diff review; final Go/No-Go is human.

### `READY-01` — Usable MVP handoff and professor demo package

**Workstream:** Release & Readiness  
**Human Owner:** Omnia  
**Size / Complexity:** L / 5 points  
**Planning target date:** 2026-12-22  
**Dependencies:** REL-01, REVIEW-01, INT-OFF-01, TEST-OFF-01  
**Status in 07 Dec 2026 snapshot:** `Not Started`  
**Start gate:** Use available Release Candidate and Offline evidence. A check the Agent cannot execute is optional/non-blocking for Agent handoff and remains unverified; do not claim readiness beyond the evidence.

**Deliverable**

Installable APK, tested backend endpoint, seeded Customer/Provider demo accounts and data, short setup/run guide and demonstrated core journey.

**Acceptance criteria**

The app installs and launches; test accounts work; backend is reachable; core journey and Offline acceptance evidence can be demonstrated/referenced without developer-only manual database edits.

**Definition of Done**

Final APK/version, backend URL, test credentials handoff through a secure channel, demo script and known limitations are delivered where available. Physical install, external rehearsal or other checks unavailable to the Agent are optional/non-blocking and must be disclosed as Not Run/Not Verified.

**Codex support**

Medium: Codex can build APK and prepare docs; real-device install or professor-demo rehearsal unavailable to the Agent is optional/non-blocking and must be reported as Not Run/Not Verified.


## 4. Delivery milestones and project gates

These shared milestones are planning targets, not evidence of completion. The detailed gate criteria and required evidence are defined in [`QUALITY_GATES.md`](QUALITY_GATES.md), and the execution procedure is defined in [`EXECUTION_WORKFLOW.md`](EXECUTION_WORKFLOW.md).

| Milestone / gate | Target date | Exit condition |
|---|---|---|
| Foundation and technical spikes complete | 2026-12-13 | Backend/Flutter skeletons, API contract baseline, and Storage/Email/Hosting/FCM PoCs have evidence. |
| Core Backend/Flutter capabilities complete | 2026-12-18 | Auth, Provider, Discovery, Booking, Chat, Media, Notifications, Reviews, and Offline feature packages are ready for integration. |
| Feature Freeze | 2026-12-19 | No new feature scope; required integration packages are merged and critical flows are usable. |
| System Testing | 2026-12-20 | E2E, Security, Offline, Regression, and 25-user Performance evidence is recorded; blocking defects are fixed or release is blocked. |
| Release Candidate Deployment | 2026-12-20 | Deploy `REL-01` only after all required system-test results, including Offline and Performance, are recorded. Use the non-production environment prepared by `SH-INFRA-01`. |
| Final Technical Review | 2026-12-21 | Fahd records Go/No-Go, defect register, known limitations, and release checklist after RC validation. |
| MVP Ready for Use / Professor Discussion | 2026-12-22 | Installable APK, reachable test Backend, prepared demo accounts/data, rehearsed core flow, and quick-start guide. |

## 5. Source and maintenance

- The original Task Board v1.2 Reconciled workbook is the source snapshot from which this register was transcribed. The Agent runtime must use this Markdown register and must not require the workbook to select or execute a WBS task.
- The current canonical product behavior remains the SRS v2.1; MVP inclusion/exclusion remains the MVP Scope Baseline v1.1; technical ownership and design remain System Architecture v1.0.1.
- A task-record change requires an approved decision/change record before this register is updated. Reconcile affected dependencies, milestone/gate references, `START_HERE.md`, `DOCUMENT_AUTHORITY.md`, `EXECUTION_WORKFLOW.md`, `QUALITY_GATES.md`, and any module-context WBS maps as necessary. The approved 14 Dec 2026 decision distributing SH-DB-01 catalogue completion across five Backend capability Owners is recorded and linked in [OPEN_DECISIONS.md](OPEN_DECISIONS.md#tech-02--firestore-field-catalogue-final-composite-indexes-and-query-verification).

- A task's Agent handoff is complete when the Agent-executable requirements, self-review, tests/checks, recorded results, and handoff report are complete and the Owner submits the final PR. No non-Agent-executable check or other team-member approval blocks this handoff. The Fahd-or-Ramez-or-Amir PR review (any one final) is the only required peer review for PR authored by another team members. Checks unavailable to the Agent are recorded transparently and are not Agent-handoff blockers. This file does not certify implementation or tests.

## Agent Workflow Governance Decisions — 14 and 17 December 2026

The approved team-wide interpretation for Agent execution, human review, task handoff, and quality evidence is recorded canonically in [GOVERNANCE.md](GOVERNANCE.md) (14 December 2026 decision, with its reviewer rules superseded by the 17 December 2026 decision). It is not copied here, so the copies cannot drift. In summary:

- The human PR reviewers are Fahd (Team Leader, `Fahd74`), Ramez (`RamezKhaled77`) or Amir (`unseenameer`); any one reviewing and accepting a PR authored by another team member is final, and no other team-member approval is required. A Fahd-, Ramez- or Amir-authored PR requires no reviewer. Ramez and Amir cannot change SRS, scope or architecture decisions. Procedure: [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).
- A task may have multiple PRs only because its dependencies are incomplete; if all dependencies are fully complete, the task is finished entirely and submitted as one PR. Procedure: [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md).
- Section 2 of the 14 December decision (Agent-executable verification only) remains in force: run the checks the Agent can execute, record unavailable checks honestly as Not Run/Blocked/Skipped, and never claim an unrun check passed.
