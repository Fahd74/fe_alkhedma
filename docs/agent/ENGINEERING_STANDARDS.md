# Home Services Marketplace — Engineering Standards

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Applies to:** Flutter Android, Flask Backend, Firebase/Firestore integration, local persistence, tests, and supporting engineering artifacts.

> These are project-level engineering rules derived from the current SRS, Architecture, `TASK_REGISTER.md`, `GOVERNANCE.md`, the Offline & Sync module context, and Handoff. They do not set unapproved library versions, naming conventions, API fields, database fields, or code style rules. Inspect the repository's actual toolchain and existing conventions before choosing implementation details.

## 1. Engineering principles

1. Implement the smallest coherent change that satisfies the assigned WBS acceptance criteria.
2. Follow the approved architecture and domain ownership boundaries; do not invent an alternate architecture for convenience.
3. Keep business rules in the owning Backend Domain and enforce them server-side.
4. Keep UI presentation separate from application orchestration and data/integration concerns.
5. Treat client validation as user-experience assistance, never as the security or business authority.
6. Make important behavior testable, deterministic, and observable without logging secrets or protected data.
7. Do not mark implementation complete without the tests and evidence required by the `TASK_REGISTER.md` and `QUALITY_GATES.md`.
8. Do not add dependencies or services that introduce Firebase Blaze, Billing, or another paid dependency into the MVP.

## 2. Repository and toolchain discipline

Before coding:

- Inspect the repository layout, active branch, working tree, existing project instruction files, manifests, lockfiles, CI workflows, test setup and environment templates.
- Identify the installed/pinned Flutter, Dart, Python, Flask and database/SDK versions from repository configuration. Do not guess or upgrade versions as part of an unrelated task.
- Reuse existing naming, formatting, linting, dependency-injection, error-handling, logging and test conventions when they are sound and consistent with approved architecture.
- Do not add a new framework, state-management package, HTTP client, persistence tool, DI container, or code-generation tool without checking existing choices and task scope.
- If a required convention is not established, document the gap and propose the smallest consistent convention through the task Owner / Technical Lead. Do not create a one-off convention silently.
- Keep environment-specific configuration outside committed source. Keep a safe `.env.example` with variable names/placeholders only; never commit real values.

## 3. Flutter / Dart standards

### 3.1 Application layers

Follow the Architecture v1.0.1 client structure:

| Layer | Responsibility | Must not do |
|---|---|---|
| Presentation | Screens, widgets, navigation, forms and rendering. | Hide business rules, persistence, HTTP calls or authorization inside widgets. |
| Application / State | Bloc/Cubit, user-action orchestration, UI state, and feature use-case coordination. | Replace Backend validation or become a second source of business truth. |
| Domain | Client-side models, UX validation, and feature use-case abstractions. | Claim client-side invariants are authoritative. |
| Data / Integrations | Repositories, API clients, Firebase adapters, Drift database and DTO mapping. | Contain FCM server credentials, Admin SDK privileges, or presentation-specific UI logic. |

### 3.2 Bloc/Cubit

- Bloc/Cubit is required for application state management.
- Keep state transitions and user-action orchestration out of widget build methods.
- Expose explicit loading, success, empty, validation, failure, offline/stale, and conflict states as applicable to the feature.
- Avoid duplicate sources of truth between a widget's local state, Bloc/Cubit state, repository cache, and server response.
- Do not make a mutation appear successful before the Backend confirms the committed result.
- Model a 409 stale-state/version conflict as a user-review state; do not silently overwrite or retry it with a new key.

### 3.3 UI and design system

- Implement the completed Figma UI/UX. Do not redesign screens or add an unrelated design direction.
- Reuse approved Design System tokens and reusable components.
- The MVP is Arabic-only with RTL support. Ensure layout, navigation direction, text alignment, icons, validation feedback, dates/times, and numeric presentation are appropriate for the locale and approved UX.
- Keep widgets presentational and reusable; use shared fields, buttons, cards, dialogs and loading/empty/error states where already provided.
- Accessibility labels and usable touch targets should be retained when implementing shared components.
- UI validation should provide clear field-level messages, while the Backend remains authoritative.

### 3.4 Flutter data and integration behavior

- Use the shared API client/integration layer. Do not create per-screen ad hoc HTTP logic if an approved shared client exists.
- Protected business mutations go through Flask HTTPS APIs.
- Use Firebase Auth through the client SDK according to the approved sign-up/sign-in/verification flows.
- Direct Firestore reads/listeners are limited to the approved allowlist and must wait for the Security Rules gate.
- Never bundle Firebase Admin SDK, service-account keys, FCM server credentials, OTP pepper, or other Backend secrets.
- Use Drift/SQLite only according to the approved encrypted cache/draft model. Do not introduce local business write queues or automatic draft submission.
- Do not cache Chat history offline. An unsent text draft may be stored locally according to the Offline design.

## 4. Flask / Python Backend standards

### 4.1 Modular Monolith structure

- Keep one Flask deployable application with explicit modules and ownership boundaries.
- Use the established separation of HTTP/controller, Application Service, Domain, and Infrastructure/adapter responsibilities.
- Controllers should be thin: parse/validate request shape, call the Application Service, and map outcomes to the agreed HTTP contract.
- Domain logic and invariants belong to the owning Domain module, not controllers, route handlers, Firestore callbacks, or external provider adapters.
- Modules communicate via Application Services or explicit in-process interfaces; do not call another module through internal HTTP.
- Avoid circular module dependencies.
- Keep Firebase, FCM, email and storage SDK details behind infrastructure adapters; do not leak provider-specific SDK types into Domain Entities.
- Do not turn read models into independent business owners.

### 4.2 Ownership and authorization

- Backend independently verifies Firebase ID Tokens for protected requests.
- Resolve UserAccount and check verification/account state, fixed role, resource ownership, Booking participation, current status, and operation eligibility.
- A caller-supplied user/account/owner ID is not proof of identity or ownership.
- Validate authorization at the resource and operation boundary, not just at login or screen visibility.
- Never trust a Flutter request to enforce a Booking state transition, minimum price, appointment schedule, image limit, or review eligibility.
- Do not weaken security checks to simplify unit tests; use controlled test identities/fixtures.

### 4.3 Transactions, concurrency and API mutation behavior

- Use atomic transactions for the approved invariants, notably Booking acceptance + BookingChat creation and Review publication + RatingSummary update.
- Revalidate current Provider service/coverage/schedule/Starting Price before Booking creation; create immutable snapshots only after validation.
- Use the approved `expectedVersion` and `Idempotency-Key` contract for mutations.
- Repeated identical commands must not apply business changes more than once. Same key with a different payload is Conflict.
- Return the agreed 409 conflict behavior for stale state/version. Do not silently merge or overwrite.
- Treat a timeout after a mutation as an uncertain outcome, not definite failure. Do not issue a new key or retry automatically.
- Respect Firestore transaction/batch/document limits. Do not assume that an unbounded fan-out can be made atomic.
- Do not invent API DTOs, field names, pagination semantics, error envelopes, or status codes. Use the frozen OpenAPI/Capability contract; unresolved contracts block dependent implementation.

## 5. Firebase and data-access standards

### 5.1 Firebase Authentication

- Flutter uses the Firebase client SDK for the approved identity flows.
- Flask validates ID Tokens independently on protected API requests.
- Account verification and application access are separate checks; PendingVerification accounts cannot access the application.
- Do not add phone sign-in or phone OTP.

### 5.2 Cloud Firestore

- Firestore is the primary cloud database and realtime read source.
- Flutter uses only the approved direct-read/listener allowlist after executable Rules tests pass.
- Client business writes are denied; business-changing operations go through Flask.
- Backend authorization must not depend solely on Firestore Rules because Admin SDK/server operations require independent authorization.
- Keep indexes, collection paths, field names, keys and query shapes aligned with Architecture v1.0.1 Section 18 and the current database artifacts. Do not invent or rename them casually.
- Preserve booking snapshots and domain ownership. A query-optimized projection does not gain permission to write the source business state.

### 5.3 No-billing guardrail

- Firebase Spark only.
- No Firebase Blaze, billing account, Cloud Functions, or Firebase Storage dependency.
- Check the cost/plan requirements of every SDK, provider, product feature, CI workflow and hosting feature before adopting it.
- If a free-tier dependency is only a candidate, record and test its limits; do not describe it as guaranteed or verified.

## 6. API contract and error handling

- Protected API requests use HTTPS and Firebase ID-token authentication.
- Follow the approved common HTTP/API conventions and the frozen capability OpenAPI contract.
- Support the approved shared mutation semantics: `expectedVersion`, `Idempotency-Key`, and 409 stale/conflict handling.
- Use consistent request/response DTOs and validation rules across Flutter and Flask. Do not allow Flutter and Backend to drift into separate interpretations of the same rule.
- Map validation errors to actionable field-level UI feedback.
- Map authentication, authorization, missing-resource, conflict, validation, and server failures to distinct typed outcomes using the approved response contract.
- Never return private Booking or account data to an unauthorized caller. Do not expose protected-resource existence through an alternate error path.
- Do not log request bodies indiscriminately. Redact access tokens, OTPs, passwords, secrets, full addresses and other protected values.

The complete error catalogue, DTOs, pagination and per-capability request/response contracts are governed by SH-API-01 and the related task records in `TASK_REGISTER.md`. If not frozen, report the missing contract rather than creating an incompatible local one.

## 7. Image and media handling

- Approved media formats: JPG/JPEG/PNG/WEBP.
- Maximum input size: 5 MB per image before automatic compression.
- Flutter performs image compression; Flask validates file metadata, ownership, usage context and approved limits, then mediates signed URL access to Supabase Storage.
- The MVP image limits depend on context:
  - Initial booking request: up to one optional Customer image.
  - Provider clarification request: up to three images.
  - Customer clarification response: up to one image.
  - Regular chat and reviews: no attachments.
- The consuming Domain enforces count, eligibility and edit-lock rules; Shared Media owns physical asset/file lifecycle.
- Do not make private storage objects public. Follow approved owner/participant checks and signed URL behavior.
- Use the approved Media defaults in `OPEN_DECISIONS.md` EXT-01: 1600 px / quality 80 compression, 600-second download URLs, and Supabase's provider-native two-hour upload URLs. Verify the live bucket, policies, current quotas, and actual URL behavior through the PoC before claiming them operationally proven.

## 8. Notifications

- Notifications is responsible for sending business-event push notifications only.
- Commit the business change before attempting FCM.
- Send directly on a best-effort basis after commit; record the technical outcome separately.
- A push failure must not roll back the business commit.
- Send to all active DeviceRegistrations for the recipient account.
- Deactivate invalid/unregistered tokens immediately as specified by the Architecture.
- FCM server credentials remain Backend-only.
- No Queue, Outbox, Worker, Cloud Function, or scheduled retry in the MVP.
- No push for regular Booking Chat messages, no in-app notification center/history, and no deadline/periodic reminders.
- Request Android notification permission after login with contextual explanation; do not repeatedly prompt automatically after denial.

## 9. Offline and local persistence standards

- Use the approved Drift table/field/index baseline in Architecture v1.0.1 Section 22 and the detailed execution guidance in [the Offline & Sync context](modules/cross-cutting/offline-and-sync.md).
- SQLCipher with Android Keystore-protected key is selected/required. No plaintext fallback.
- Each cached/draft row must be scoped to the authenticated `owner_uid`; different UIDs must never see one another's data.
- Immediate in-memory/session isolation on logout/account switch is mandatory.
- The encrypted on-disk logout retain-vs-clear policy remains open; do not choose retention or destructive cleanup independently.
- Use the approved data TTLs and refresh triggers; stale cache must be labelled and remain read-only.
- Do not cache Chat history offline.
- Drafts are local input only. No automatic send on reconnect, no background mutation retry, no offline write queue, and no Last Write Wins.
- Before a mutation based on a draft, refresh current server state and use `expectedVersion` + `Idempotency-Key`. A 409 requires explicit user review.
- Keep drafts after failure or uncertain outcome; delete only after confirmed server acknowledgement or explicit user deletion, following the approved lifecycle.

## 10. Test and verification standards

### 10.1 Test layers

Use the project Test Pyramid and the task's acceptance criteria:

| Test level | Expected focus |
|---|---|
| Domain/unit | Pure business rules, validation, state transitions, price floors, ownership conditions, schedule rules, idempotency/conflict behavior. |
| Flutter unit/widget | Bloc/Cubit states, validation, navigation, loading/error/offline/conflict UI, and reusable Design System components. |
| Backend API/integration | Flask request flow, ID-token/role/ownership authorization, transactions, DTOs, error mapping, and persistence adapters. |
| Firestore Emulator | Positive and negative Security Rules tests; direct business writes denied; participant and role restrictions. |
| Integration/E2E | Customer and Provider journeys in non-production test environment with seeded test identities/data. |
| Offline/device | SQLCipher/Keystore, UID isolation, cache TTL/refresh, explicit draft submission, stale-version conflict and physical network behavior. |
| Performance | Representative 25-user non-production workload and reported latency/failure percentiles. |
| Manual/physical device | Android permission behavior, push receipt, install/build, network switching and demo rehearsal where required. |

### 10.2 Test behavior rules

- Write tests against the SRS and approved architecture contracts, not merely against current implementation behavior.
- Include negative/unauthorized cases for security boundaries, not only success cases.
- Test transactional failure paths and duplicate/concurrent command behavior where applicable.
- Do not silently weaken assertions or skip failing tests to produce a green result.
- Record exact command, toolchain/environment, test count, pass/fail/skip outcome, and relevant logs/artifacts.
- A mock/fake test does not prove physical FCM receipt, live email deliverability, Supabase access policy, hosting reliability, or Android Keystore/device behavior.
- Do not run tests against production data or perform destructive load against production.
- If a required SDK, emulator, device or credential is unavailable, mark the related verification as not run/blocked; do not imply success.

### 10.3 Common command examples

Use commands appropriate to the checked-out project and pinned toolchain. These are examples, not proof that the project already contains the corresponding scripts:

- Flutter analysis: `flutter analyze`
- Dart formatting check: inspect or run the repository-approved `dart format` command.
- Flutter tests: `flutter test` (or the relevant scoped suite).
- Flask tests: `pytest` (or repository-defined scoped command).
- Firestore Rules: use the repository's configured Firebase Emulator test command.
- API/contract: validate the OpenAPI document and execute the documented contract tests.

Always report the actual command and result; never claim a command passed if it was not run.

## 11. Logging, errors, privacy and secrets

- Use the repository's structured logging convention; avoid ad hoc debug prints in production paths.
- Never log passwords, OTP values, Firebase ID/refresh tokens, service-account credentials, API secrets, private keys, or the Backend-only OTP pepper.
- Avoid logging full Booking descriptions, chat message content, full addresses, or image contents unless an explicitly approved diagnostic requirement demands a safe redacted form.
- Do not commit real account data, demo credentials that grant live access, signing keys, tokens, environment files with values, local databases, or production exports.
- Use environment variables or approved secret injection; keep placeholder-only templates in Git.
- Handle errors without revealing private resource details to unauthorized callers.
- Do not weaken authentication, authorization, input validation, or access rules to make development easier.

## 12. Dependencies and code quality

- Reuse established dependencies and repository patterns.
- Avoid unnecessary packages, duplicate abstractions, oversized base classes, circular imports, and framework-specific logic in Domain code.
- Keep changes cohesive and limited to the assigned task; avoid unrelated refactoring.
- Update lockfiles only when dependencies legitimately change under the task.
- Review dependency licenses, active maintenance, Android compatibility, security advisories, and no-billing implications before adoption.
- Use formatters, static analysis, type checks, tests and security scans already defined by the repository.
- Do not introduce machine-generated artifacts or temporary files into commits unless required.

## 13. Design, requirement traceability, and documentation

- Every implementation task must map to an exact WBS ID, single human Owner, and acceptance criteria.
- For meaningful business behavior, link code/tests to the relevant SRS requirement and Architecture ownership boundary where practical.
- Update API/OpenAPI/schema/design docs when the task is responsible for changing those artifacts; do not quietly update canonical project documents without explicit authorization.
- Agent Context files are derived guidance and cannot create requirements or override the SRS, Scope Baseline, Architecture or `TASK_REGISTER.md`.
- Keep comments focused on non-obvious rationale and invariants, not restatements of syntax.
- Avoid copying large sections of source documents into code comments or multiple docs.

## 14. Review checklist before handing a task to its human Owner

- [ ] Scope matches the assigned WBS task; no unrelated feature or Production-only scope was added.
- [ ] Correct domain/module owns each business rule and write.
- [ ] Flutter/Backend/Firestore access follows the approved trust boundary.
- [ ] Security, participant ownership, role and account-state checks are tested.
- [ ] API DTOs/errors/version/idempotency behavior match the frozen contract.
- [ ] Required atomic transactions and conflict handling are covered.
- [ ] No Firebase Blaze/Billing dependency or secret was introduced.
- [ ] Offline behavior does not add a write queue, auto-submit, or LWW.
- [ ] Design System and Arabic RTL behavior are preserved.
- [ ] Relevant automated tests and manual/device checks are reported honestly.
- [ ] Diff has no secrets, generated noise, local caches, or unrelated changes.
- [ ] Remaining unknowns and blocked gates are explicit.

## 15. Source references

- Architecture v1.0.1 EN: Sections 3–10, 12–15, 18–22, and Testing Strategy & Quality Design.
- SRS v2.1: requirements, NFRs, Booking, Media, Chat, Notifications, Reviews, and Offline rules.
- MVP Scope Baseline v1.1: MVP inclusion/exclusion and no-billing constraints.
- [`TASK_REGISTER.md`](TASK_REGISTER.md): WBS, Owners, dependencies, deliverables, acceptance criteria, start gates and planning targets.
- [`GOVERNANCE.md`](GOVERNANCE.md): shared ownership, scheduling, start rules and milestones.
- [`CODEX_PLAYBOOK.md`](CODEX_PLAYBOOK.md): Codex test/review capabilities and reusable prompts.
- [`modules/cross-cutting/offline-and-sync.md`](modules/cross-cutting/offline-and-sync.md): Offline and synchronization design.
- Implementation Handoff v1.0.1: quality gates, evidence, human ownership and release acceptance.
- See [START_HERE.md](START_HERE.md), [DOCUMENT_AUTHORITY.md](DOCUMENT_AUTHORITY.md), and [ARCHITECTURE_GUARDRAILS.md](ARCHITECTURE_GUARDRAILS.md).
