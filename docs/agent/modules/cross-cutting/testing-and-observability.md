# Cross-Cutting Context — Testing & Observability

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Approved testing/operations design; executable suites, infrastructure, and evidence remain implementation work.  
**Canonical sources:** Architecture v1.0.1 EN Sections 15, 20–21; SRS v2.1 (especially performance and compatibility requirements); Task Board v1.2; Implementation Handoff v1.0.1.

> A documented test strategy is not a passed test. This context describes the expected verification approach and operational signals; it does not claim that the suites, emulator configuration, deployment, or monitoring have been implemented.

## 1. Purpose and boundary

This context defines shared test strategy, test-environment principles, performance verification, operational logging, and quality evidence across Backend and Flutter capabilities.

It does not own feature business rules, API schemas, task status, release approval, or production operations. Each module remains responsible for testing its own invariants. The Task Board remains the only execution register and source for WBS Owners, dependencies, deliverables, acceptance criteria, and status.

## 2. Approved test strategy: Test Pyramid

Use a layered Test Pyramid: many fast deterministic tests, a smaller set of integration/API tests, and a focused critical End-to-End suite.

| Layer | Main coverage | Expected approach |
|---|---|---|
| Backend unit | Domain entities/value objects, business rules, validation, use cases, mappers, deterministic utilities. | pytest; isolated deterministic tests with controlled clocks and dependencies. |
| Backend integration/API | Flask routes, authentication middleware, Firestore repositories/transactions, authorization, idempotency, API validation and external-service adapters. | Flask test client plus Firebase Emulator Suite and controlled adapters. |
| Flutter unit | Repositories, Use Cases, mappers, request/error mapping and feature logic. | Dart tests with fake repositories, API clients, clocks and network state. |
| Flutter Bloc/Cubit | State transitions, loading/error/success, retry, stale data, draft retention and conflict behavior. | bloc/cubit tests with deterministic dependencies. |
| Flutter widget | Screen and reusable-component behavior, field validation and key UI states. | Widget tests for Loading, Error, Empty and populated states, including Arabic RTL. |
| Android integration | Critical platform-dependent behavior. | Android integration tests for authentication/session behavior, local persistence, file selection/upload handoff and notification permission. |
| End-to-End | A small number of complete Customer and Provider workflows plus selected negative paths. | Flutter integration_test against an isolated test Backend/Firebase environment and seeded test accounts. |

Manual exploratory testing is useful for usability and device/network behavior, but does not replace automated coverage for repeatable business rules or critical regressions.

### 2.1 Backend test environment

- Routine Firebase Authentication and Cloud Firestore integration tests use Firebase Emulator Suite.
- Use isolated, repeatable fixtures and deterministic setup/cleanup. Never depend on personal accounts or Production data.
- Replace Brevo email delivery, Supabase Storage, and Firebase Cloud Messaging (FCM) with deterministic Mocks/Fakes in routine automated tests.
- A dedicated cloud Firebase Test Project is not the default integration-test environment. Consider it only if Emulator coverage is insufficient and it remains within the approved cost/account constraints.
- Before release, run a limited set of real-service smoke tests for Brevo, Supabase Storage and FCM to verify credentials, connectivity, configuration and the actual integration path.
- Real-service smoke tests are gated by practical verification of provider free-tier limits and the no-billing constraint. Firebase Spark only; never enable Blaze or attach a billing account for MVP testing.

### 2.2 Flutter test discipline

- Test Repository/Use Case/Mapper behavior independently from widgets.
- Test Bloc/Cubit state transitions for both positive and negative outcomes.
- Test key widgets against Loading, Error, Empty, populated, validation and Arabic RTL states.
- Use API mocks/fakes for routine Flutter tests. Do not make ordinary widget/unit tests depend on live Brevo, Supabase, FCM or a public Backend.
- Keep real Android integration checks for behavior that depends on the platform, especially Firebase session handling, SQLCipher/Keystore persistence, file selection, and notification permission.

## 3. Required cross-module test targets

The following are verification targets, not new product requirements. Apply the authoritative SRS and Architecture rules when building the assertions.

### 3.1 Authentication and account access

- Valid, incorrect, expired, reused, rate-limited and superseded email OTP cases.
- Registration remains blocked from protected app resources until email verification succeeds.
- Customer and Provider roles are fixed; an account cannot mutate its role or access the other role's profile.
- Password-reset OTP is distinct from registration email-verification OTP.
- Password length and password confirmation follow SRS. Email/password sign-in uses Firebase Auth client-SDK protections; tests must not assert a fixed local threshold or progressive delay.
- Protected API requests reject missing, invalid or expired credentials and do not trust a client-supplied role.
- Optional phone number remains private and is not accepted as a phone sign-in/OTP route.

### 3.2 Business consistency and API contracts

- Booking creation and lifecycle transitions enforce actor, state and current server data.
- Booking mutations check expectedVersion; stale state returns the agreed 409 conflict behavior and requires user review.
- Idempotency tests cover concurrent duplicates, same key/same payload replay, and same key/different payload conflict within the approved retention window.
- Transaction tests verify that invalid or unauthorized commands do not partially mutate business data.
- Review publication, Provider reply and RatingSummary/Discovery projection updates preserve the approved transaction boundary and duplicate protection.
- Chat access and writing are limited to authorized participants and the permitted Booking state; chat history is not made available through the offline cache.

### 3.3 Authorization and Firestore Rules

- Cover valid and invalid roles, owners, participants, resource relationships and Booking states.
- Positive and negative Rules tests must include nested Booking and Chat paths.
- Direct Flutter access is allowed only for the approved read/listener paths and query shapes.
- Flutter client business writes must be denied.
- Non-participants must not read protected Booking, Chat, booking-address or private Customer data.
- Assert that denied operations leave no partial business mutation.

The Firestore Security Gate requires executable Rules plus passing positive/negative Emulator tests before protected direct-read integration. A written matrix alone does not pass the gate.

### 3.4 Media and external-service failure isolation

- Validate declared/stored media metadata, supported file constraints, ownership and authorized signed upload/download access.
- Test invalid type/size, missing object, unauthorized access, URL expiration and failed completion.
- Test FCM success, send failure and invalid/unregistered token handling. Failure logging and invalid-token deactivation follow the approved design.
- A post-commit notification failure must not roll back the committed business operation.
- Do not add a notification queue, outbox, worker, scheduled retry or in-app notification history as a test workaround.
- Real Supabase/Brevo/FCM smoke tests need the appropriate PoC/External Services Gate and securely injected credentials. Do not put credentials in source, fixtures, screenshots or logs.

### 3.5 Offline, cache and draft behavior

- Test every approved cache TTL and refresh trigger, including deduplicated refreshes.
- A failed read refresh retains the stale cache and its last successful synchronization information.
- Cached server data remains read-only. Drafts remain local until an explicit online submission receives a positive server acknowledgement.
- Test app restart, account switching and owner_uid isolation. The unresolved logout retain-vs-clear decision must not be guessed or implemented destructively.
- A stale Booking version produces explicit user review/409 handling; no automatic business mutation replay or Last Write Wins is allowed.
- Test ambiguous timeouts and explicit same-key retry behavior according to the API/Offline contract.

## 4. End-to-End coverage

Keep the E2E suite focused on the core journeys and meaningful negative branches.

### Customer journey

Registration → email verification → sign-in → discovery/search → Provider details → Booking request with permitted fields/media → offers and clarification/appointment negotiation → Accepted after agreement → Chat → service completion → Customer review.

### Provider journey

Registration → email verification → sign-in → Provider setup → discovery visibility after required setup → Booking inbox/details → offer/clarification/appointment negotiation → Accepted → execution status updates → Chat → review display and Provider reply where eligible.

### Negative and failure branches

- Unverified account attempts to access a protected route.
- Wrong role, wrong participant or non-owner access.
- Invalid lifecycle action, stale expectedVersion and duplicate idempotent request.
- Clarification response/offer/appointment action outside allowed actor/state.
- Ineligible review or duplicate Provider reply.
- Failed media or notification integration without an incorrect rollback of an already committed business operation.
- Cancellation eligibility and terminal/closed Booking behavior.

Negative tests must assert both the expected error/denial and the absence of unauthorized or partial data changes. Seeded accounts and data must be isolated to the test environment.

## 5. Performance and capacity verification

Use the approved mixed workload of up to **25 concurrent users**:

| Concurrent users | Workload |
|---:|---|
| 10 | Discovery, Provider search, filtering and browsing. |
| 8 | Booking creation, offer/appointment negotiation and related Booking operations. |
| 4 | Chat. |
| 3 | Booking details and history. |

Measure and report:

- p50 and p95 response times.
- Success/error rates and relevant Firestore reads/writes.
- Test data volume, environment, run duration, concurrency profile and network conditions.
- Hosting Cold Starts separately from steady-state response times.

The authoritative SRS acceptance targets remain:

- **95% of page/data display operations under 3 seconds** under normal connectivity and the agreed workload.
- **95% of Booking, negotiation and Chat operations under 2 seconds.**
- Image upload duration and external-service latency are excluded from these operation targets.

Do not hide Cold Start latency in steady-state results. Do not use periodic Ping/Keep-Alive traffic to bypass free-hosting idle behavior. Never run destructive load tests against Production.

## 6. Android and network verification matrix

At minimum, test:

- Android 10+ with at least 3 GB RAM, plus one newer Android device with more memory.
- Multiple screen sizes/resolutions, with Arabic RTL text wrapping, input, navigation and layout behavior.
- Wi-Fi and Mobile Data.
- Weak/intermittent connectivity, connection loss during reads/writes, airplane mode and reconnection.
- Offline cache, stale-data display, local drafts, explicit submission and conflict review.
- Critical platform-dependent authentication, local database encryption and notification permission flows.

Record the Android version/device profile, network state, scenario, result and evidence. Physical-device network interruption and Android Keystore behavior require device verification; an emulator-only result is not a substitute where the Task Board calls for device evidence.

## 7. Observability and operational diagnostics

### 7.1 Approved direction

The approved MVP monitoring direction combines:

- Structured Backend application logs.
- Health checks for startup/runtime availability.
- Sentry Free for error tracking, subject to free-tier and no-billing verification.

Sentry Free is not permission to introduce a paid plan or a billing dependency. Confirm provider limits and privacy configuration before enabling it. The exact monitoring configuration remains implementation work.

### 7.2 Structured event and request logging

Use structured, machine-readable events rather than relying only on free-form text. Preserve a request/correlation identifier across the request path where applicable so that a reported failure can be connected to its safe diagnostic events.

A reasonable implementation baseline is to record only the fields needed to diagnose behavior, such as timestamp, severity, environment/component, operation or event name, outcome, elapsed time, correlation ID, and a safe error code. This is a logging design guide, not a frozen DTO or mandatory observability vendor schema.

Do **not** log:

- Passwords, OTP values, Firebase ID/access/refresh tokens, Admin/service-account credentials, FCM secrets or email/storage API keys.
- Authorization headers, cookies, private signed URLs or secret query parameters.
- Full request/response bodies containing personal or private data.
- Customer/provider phone numbers, email addresses, full names when not strictly needed, addresses, booking descriptions, Chat content, or uploaded media.
- Raw exception payloads that may embed any of the above.

Sanitize errors before recording them. Keep secrets in the approved environment/secret-handling boundary; never place them in Git, Flutter assets, test snapshots or logs.

### 7.3 Health checks

- Provide a health endpoint through the Backend foundation and use it to detect startup/runtime failure.
- A health response must not reveal credentials, environment secrets, personal data, internal stack traces or privileged service configuration.
- Health-check success does not prove every external provider is healthy; report external-service PoC/smoke-test evidence separately.
- Deployment, health and log access instructions are part of the operational handoff evidence.

### 7.4 Retention and SLO boundaries

| Log category | Approved retention |
|---|---:|
| General Backend operational logs | 7 days |
| Notification send-attempt technical logs | No automatic expiry/deletion period is defined; minimize fields and monitor usage within Firebase Spark. |

Notification send-attempt logs are technical diagnostics, not an in-app notification history or notification center.

The MVP has **no mandatory monthly availability SLO**. Do not invent an uptime percentage or make Production Daily Backup/RPO/RTO requirements part of MVP acceptance. Production backup/recovery is outside this context's MVP scope.

## 8. Quality gates and evidence

Every core SRS requirement and approved business invariant must map to at least one automated test or a documented verification procedure.

For each test run, retain enough reproducible evidence to identify:

- Source commit/build and test-suite version.
- Environment/emulator/device and sanitized configuration context.
- Exact command/scenario and run timestamp.
- Tests executed, passed, failed, skipped and blocked.
- Failure details, safe correlation IDs, linked requirement/WBS/defect and retest outcome.
- Performance workload parameters and measured percentiles, where applicable.

Pull Requests must run the agreed automated suite through GitHub Actions. Merge/deployment gates remain conditional on the required checks. Release readiness requires critical workflow and authorization tests to pass, no unresolved critical/high-severity defects, and performance evidence against the SRS workload/targets.

A build, static-analysis result, generated test file, successful test command with inadequate assertions, or this context document alone does not prove a gate passed.

## 9. WBS map

Relevant existing WBS IDs — verify the current Task Board for dependencies, Owner, status and acceptance criteria before acting:

- SH-BE-01 — Backend foundation, pytest setup and health endpoint.
- SH-FL-01 — Flutter application foundation and Android shell.
- SH-SEC-01 — Firestore Security Rules and authorization matrix.
- SH-INFRA-01 — CI/CD, environment configuration, health checks and structured logs.
- TEST-UNIT-01 — Backend domain, transaction and API test suite.
- TEST-SEC-01 — Security Rules and authorization positive/negative Emulator suite.
- TEST-OFF-01 — Offline, TTL, Draft and Conflict test suite.
- TEST-E2E-01 — End-to-end core Customer and Provider journeys.
- TEST-PERF-01 — 25-concurrent-user performance workload.
- TEST-REG-01 — Android, connectivity and regression verification.
- Relevant integration tasks include INT-AUTH-01, INT-PROV-01, INT-DISC-01, INT-BOOK-01, INT-CHAT-01, INT-MEDIA-01, INT-REV-01 and INT-OFF-01.
- Relevant external-service PoCs include POC-HOST-01, POC-EMAIL-01, POC-MEDIA-01 and POC-FCM-01.

Do not create new WBS identifiers or duplicate Owner/status information in this file. The exact feature-level tests remain part of their corresponding capability and integration tasks.

## 10. Open items and status caveats

- Executable Backend/Flutter tests, Emulator configuration, CI wiring, E2E suite and performance report remain implementation evidence until they are actually run and reviewed.
- Real-service smoke-test results and free-tier/no-billing proof remain required for Brevo, Supabase Storage, FCM and hosting as applicable.
- Sentry Free availability/limits and privacy configuration require verification.
- Exact structured log schema, correlation propagation details, dashboard/alert configuration and sanitized diagnostic fields are implementation decisions within the approved boundaries.
- Test coverage percentages, additional SLOs and new paid monitoring services are not approved requirements.
- Do not claim this Quality/Testing gate is complete without the Task Board evidence and the applicable human Owner review.

## 11. Change traceability

- **Architecture v1.0.1 EN:** Sections 15, 20.1–20.8 and 21; relevant deployment/operations decisions in Section 17.
- **SRS v2.1:** Non-functional performance, compatibility, privacy and security requirements; Appendix E traceability catalogue.
- **Task Board v1.2:** SH-BE-01, SH-FL-01, SH-SEC-01, SH-INFRA-01, TEST-UNIT-01, TEST-SEC-01, TEST-OFF-01, TEST-E2E-01, TEST-PERF-01, TEST-REG-01 and relevant integration/PoC tasks.
- **Implementation Handoff v1.0.1:** Sections 5, 7, 9–10 and release acceptance evidence.

