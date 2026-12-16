Warning: truncated output (original token count: 47435)
Total output lines: 1489

**HOME SERVICES MARKETPLACE**

**SYSTEM & ARCHITECTURE DESIGN**

**System & Architecture Design**

**A Living, Evolving Planning Document**

Version v1.0.1 consolidates approved architecture, conceptual Domain, database, Backend API and testing-design decisions, and corrects the post-commit notification flow, contextual permission timing, and Offline schema/status alignment.

| **Item** | **Value**                                                                                                                 |
|----------|---------------------------------------------------------------------------------------------------------------------------|
| Version  | 1.0.1                                                                                                                     |
| Status   | Working Draft — Living Document                                                                                           |
| Date     | 07 December 2026                                                                                                          |
| Scope    | System architecture, approved domain/database design, Backend API design, and approved testing strategy & quality design. |

**This document does not replace the SRS and is not a final implementation specification.**

# Document Information & Change Management

| **Field**             | **Value**                                                                                                                                          |
|-----------------------|----------------------------------------------------------------------------------------------------------------------------------------------------|
| Document Title        | System & Architecture Design — Home Services Marketplace                                                                                           |
| Current Version       | v1.0.1                                                                                                                                             |
| Status                | Working Draft; approved decisions are distinguished from validation items and remaining implementation details.                                    |
| Scope Reference       | MVP Scope Baseline v1.1 and SRS v2.1, plus the Project Owner decision addendum dated 16 December 2026 (OPEN_DECISIONS.md, TECH-03).                |
| Document Relationship | The Baseline defines MVP scope; the SRS defines requirements; this document describes the architecture and conceptual design used to satisfy them. |

## Version History

| **Version** | **Date**         | **Changes**                                                                                                                                                                                                                                                                                                                                                                                                 |
|-------------|------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 0.1         | 01 Dec 2026      | Initial context, hybrid architecture, container view, and draft module breakdown.                                                                                                                                                                                                                                                                                                                           |
| 0.2         | 01 Dec 2026      | Approved Flutter features, Flask modules, shared Media, push-only Notifications, and Booking ownership.                                                                                                                                                                                                                                                                                                     |
| 0.3         | 02 Dec 2026      | Added Accounts & Identity and partial Provider Management conceptual design.                                                                                                                                                                                                                                                                                                                                |
| 0.4         | 02 Dec 2026      | Approved Provider Management coverage and working-schedule rules.                                                                                                                                                                                                                                                                                                                                           |
| 0.5         | 03 Dec 2026      | Expanded all approved Domains; corrected coverage/schedule rules; added integration invariants, transactions, idempotency, persistence, security, offline behavior, and open technical decisions. Arabic layout aligned with English.                                                                                                                                                                       |
| 0.6         | 04 Dec 2026      | Consolidated approved technical decisions across Database/Backend, Security, Authentication/OTP, Media/Notifications, Local Persistence, Deployment/Ops, and Production Backup/Recovery; refreshed remaining detailed-design work.                                                                                                                                                                          |
| 0.7         | 06 December 2026 | Added approved Firestore detailed-design decisions: collection/document mapping, field conventions, relationship and ID rules, booking/discovery query paths, batch identity hydration, referential-integrity validation, and remaining database-design work. Updated superseded status tables.                                                                                                             |
| 0.8         | 07 December 2026 | Added approved Backend API design decisions, shared HTTP conventions, Endpoint Inventory, initial request/response contracts, and remaining API validation work.                                                                                                                                                                                                                                            |
| 0.9         | 07 December 2026 | Added approved Testing Strategy & Quality Design: Test Pyramid, emulator/mock strategy, Flutter and E2E coverage, representative 25-user performance profile, Android/network matrix, and quality gates.                                                                                                                                                                                                    |
| 1.0.1       | 07 December 2026 | Corrective release: aligned post-commit FCM dispatch without Queue/Outbox/Worker or scheduled retries; moved Android permission request to after login with contextual explanation; reconciled Offline schema/keys; confirmed SQLCipher as the selected design with implementation verification pending; marked logout retention as open; corrected document control, contents, and execution dependencies. |

**Project Owner decision addendum — 16 December 2026:** Sign-in abuse protection, notification send-log path/no automatic expiry, and installation UUID decisions are recorded in `docs/agent/OPEN_DECISIONS.md` (TECH-03) and reflected in the relevant sections below. The administrative review of this living document remains pending.

# Contents

• 1. Purpose, Scope & Document Status

• 2. System Context & Product Boundaries

• 3. Architectural Drivers, Principles & Constraints

• 4. High-Level Architecture

• 5. Container Architecture & Client Structure

• 6. Communication Boundaries

• 7. Backend Modules & Responsibilities

• 8. Domain Design Overview

• 9. Approved Domain Models & Business Rules

• 10. Cross-Domain Integration & Consistency

• 11. Data Persistence & Read Models

• 12. Security & Authorization Architecture

• 13. Local Storage & Offline Behavior

• 14. External Integrations & Infrastructure

• 15. Reliability, Performance & Operations

• 16. Open Technical Decisions & Next Steps

• Appendix A. Decision Log

• Appendix B. Glossary

• Appendix C. Source Alignment

• 17. Approved Technical Decisions Update — v0.6

• 18. Database Detailed Design Update — v0.7

• 19. Backend API Detailed Design Update — v0.8

• 20. Testing Strategy & Quality Design Update — v0.9

21. Implementation Readiness, Validation Status & Execution Gates — v1.0.1

22. Local Database, Offline Synchronization & Conflict Design — MVP Baseline (v1.0.1)

# 1. Purpose, Scope & Document Status

This document consolidates the architecture, conceptual Domain Design, and approved database detailed-design decisions made for the Home Services Marketplace MVP. It describes system boundaries, components, module ownership, integration rules, data responsibilities, security principles, persistence design, and remaining technical work.

## 1.1 What v1.0.1 Covers

• System context, actors, external services, and MVP boundaries.

• Hybrid Flutter + Firebase + Flask architecture and communication paths.

• Approved Flutter feature groups, Flask module ownership, and logical dependencies.

• Conceptual Domains: Accounts & Identity, Provider Management, Discovery, Booking, Chat, Reviews & Ratings, Notifications, and Shared Media.

• Cross-domain invariants, transaction rules, idempotency expectations, and technical open items.

## 1.2 What This Version Does Not Finalize

• The fully implementation-ready Firestore schema, exhaustive field catalogue, final composite-index manifest, and executable query/rules validation. Approved collection mapping, relationship rules, and query patterns are now recorded in Section 18; remaining details are listed there.

• Fully validated implementation-level API contracts, exhaustive field schemas, and final error catalogue; these remain subject to module-by-module review.

• Executable Firestore Security Rules, query-compatible authorization tests, and finalized media-storage authorization policies.

• Exact Supabase Storage bucket policies, signed-URL lifetime/renewal, compression dimensions/quality/output parameters, and completed free-tier/privacy proof of concept.

• Production deployment, monitoring, backup tooling, and recovery implementation.

This is an architectural baseline for the next design steps. It must be read together with the approved Baseline and SRS; it does not silently override either document.

# 2. System Context & Product Boundaries

The product is an Android marketplace connecting Customers with Service Providers for home services. Both roles use the same Flutter application, while the Backend enforces business operations that require trusted server-side execution.

## 2.1 Primary Actors

| **Actor**        | **Responsibilities**                                                                                                                                                                                                     |
|------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Customer         | Manages customer profile/default address; discovers providers; creates booking requests; negotiates price and appointment; responds to clarifications; tracks status; chats after acceptance; reviews completed service. |
| Service Provider | Manages provider profile, service, governorate coverage, and working schedule; receives requests; responds, negotiates, clarifies, accepts, updates execution status, chats after acceptance, and may reply to reviews.  |

## 2.2 Explicit MVP Exclusions

• No Admin role/dashboard, Provider Verification workflow, or approval queue. Providers may register and list services under the defined rules.

• No in-app payments, billing account, or payment-card dependency. Firebase remains Spark; no Blaze upgrade is assumed.

• No phone OTP or phone sign-in. Email/password sign-in only; phone number is optional and private.

• No in-app notification center/history, preferences, reminders, or push notifications for regular chat messages.

• No chat/review attachments. Booking and clarification images follow their approved MVP limits.

• Account deletion and its detailed retention/anonymization workflow are outside MVP implementation scope.

## 2.3 External Systems & Runtime Dependencies

| **External System**      | **Purpose / Current Direction**                                                                                                                                                                                                        |
|--------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Firebase Authentication  | Email/password identity and sessions; Backend verifies Firebase ID Tokens.                                                                                                                                                             |
| Cloud Firestore          | Primary cloud database. Approved hybrid collection/document mapping, query-driven read paths, cursor pagination, and core ID/field conventions are documented in Section 18; final composite indexes and executable rules remain open. |
| Firebase Cloud Messaging | Android push delivery; only trusted Backend code initiates business-event notifications.                                                                                                                                               |
| Email Provider           | OTP provider abstraction selected; Brevo is the initial provider for delivery testing, subject to sender/domain, deliverability, limits, and free-tier verification.                                                                   |
| Android OS               | App runtime, permissions, local storage, and push display.                                                                                                                                                                             |
| Backend Hosting          | Render Free is the primary MVP candidate and PythonAnywhere Free is the fallback; both require runtime, cold-start, connectivity, worker/scheduler, and free-tier testing.                                                             |

## 2.4 System Context Diagram

![System Context Diagram](assets/system-architecture/system-context-diagram.png)

Figure 1 — System Context and primary integration paths.

# 3. Architectural Drivers, Principles & Constraints

## 3.1 Technology Direction

| **Area**       | **Current Direction**              | **Status / Constraint**                                                                                                                                                                             |
|----------------|------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Mobile         | Flutter Android with BLoC / Cubit. | Required project technology.                                                                                                                                                                        |
| Backend        | Python Flask Modular Monolith.     | Agreed architecture; not Microservices.                                                                                                                                                             |
| Cloud DB       | Cloud Firestore.                   | Approved hybrid model; collection/document mapping and major query/read paths are documented in Section 18. Remaining ERD, exact index matrix, and rules validation are still open.                 |
| Authentication | Firebase Authentication.           | Flutter Auth; Flask verifies ID Tokens.                                                                                                                                                             |
| Push           | Firebase Cloud Messaging.          | Trusted send path is Backend-only.                                                                                                                                                                  |
| Local DB       | SQLite + Drift.                    | Approved: SQLCipher + Android Keystore; per-data-type TTL; refresh on connectivity restoration, app resume, and screen entry with deduplication; stale-draft comparison before explicit submission. |
| Firebase Plan  | Spark / no billing account.        | No Blaze-dependent architecture; Cloud Functions excluded.                                                                                                                                          |

## 3.2 Architectural Principles

• Hybrid access: Flutter uses Firebase for Authentication and authorized reads/listeners; business-changing commands go through Flask.

• Server-side trust: sensitive rules, transitions, authorization, secrets, and integrations are enforced by Backend.

• Modular Monolith: one deployable Flask application with explicit module boundaries and no internal HTTP calls between modules.

• Single ownership: each Domain owns its business rules and writes; other modules use explicit contracts.

• Security in depth: Firestore Rules protect direct reads; Flask independently verifies identity, role, ownership, and eligibility.

• No billing dependency for MVP; avoid paid-plan and Blaze-dependent features.

• Separate approved decisions from implementation proposals and unresolved technical choices.

## 3.3 Constraints that Shape the Design

• Only Customer and Service Provider roles exist in MVP; role is fixed per account.

• Business writes go through Flask; client Firestore access is restricted to authorized reads/listeners.

• Flutter compresses images; formats/counts/size follow the approved SRS and media rules. Supabase Storage Free is the selected MVP storage direction, subject to free-tier, privacy, reliability, and no-billing verification.

• Customer private details and booking data must be protected by role and booking participation.

# 4. High-Level Architecture

The agreed direction is Hybrid Firebase + Flask. Flutter integrates directly with Firebase Authentication and performs authorized Firestore reads/listeners where Security Rules can enforce access. Commands that change business state are sent to Flask over HTTPS.

## 4.1 Main Components

| **Component**           | **Responsibility**                                                                                           |
|-------------------------|--------------------------------------------------------------------------------------------------------------|
| Flutter Android App     | UI, app state, local drafts/cache, Firebase SDK calls, and HTTPS API requests.                               |
| Flask Backend API       | Authorization, business use cases, Domain coordination, transactions, idempotency, and trusted integrations. |
| Firebase Authentication | Account identity and sessions; Backend validates ID Tokens.                                                  |
| Cloud Firestore         | Primary cloud persistence and realtime read source, protected by Security Rules.                             |
| FCM                     | Push transport to registered Android app installations.                                                      |
| SQLite + Drift          | Local cache and unsent drafts; server remains source of truth.                                               |

## 4.2 Container Architecture Diagram

![Container Architecture and Layers Diagram](assets/system-architecture/container-architecture-diagram.png)

Figure 2 — Container architecture and responsibility layers.

# 5. Container Architecture & Client Structure

## 5.1 Flutter Application Layers

| **Layer**           | **Responsibilities**                                                       | **Boundary Rule**                                                  |
|---------------------|----------------------------------------------------------------------------|--------------------------------------------------------------------|
| Presentation        | Screens, widgets, navigation, forms, and rendering.                        | No business persistence/rules hidden in widgets.                   |
| Application / State | BLoC/Cubit, user-action orchestration, UI state, local/remote use cases.   | State management does not replace Backend validation.              |
| Domain              | Client models, UX validation, and feature use-case abstractions.           | Client validation is advisory; server validation is authoritative. |
| Data / Integrations | Repositories, API clients, Firebase adapters, Drift database, DTO mapping. | No FCM server credentials or privileged Admin SDK in app.          |

## 5.2 Feature Grouping

Flutter is organized by user-facing features with shared networking, Firebase integration, local storage, design system, error handling, and common widgets. Folder names are implementation choices and may evolve without changing Domain boundaries.

| **Feature Groups**                                                                                                                     | **Shared Capabilities**                                                                                                        |
|----------------------------------------------------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------|
| Authentication & Onboarding; Customer Profile; Provider Setup; Discovery; Booking & Negotiation; Booking Chat; Reviews; Notifications. | API client, Firebase adapters, local DB, media abstraction, routing, design tokens, reusable UI, localization, error handling. |

# 6. Communication Boundaries

The communication path depends on operation type, trust requirements, realtime needs, and what Security Rules can safely enforce. The rule is not “all reads from Firebase” or “everything through Flask.”

| **Operation**         | **Expected Path**                                                                                                                                                                    | **Enforcement**                                                                                                                                                                 |
|-----------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Sign-up / Sign-in     | Flutter ↔ Firebase Auth, with Backend orchestration for domain-account creation and verification flow.                                                                               | Firebase identity plus server-side verification/account-state checks.                                                                                                           |
| Authorized reads      | Flutter → Firestore SDK only on explicitly permitted paths.                                                                                                                          | Security Rules, role, resource, and participant constraints.                                                                                                                    |
| Business commands     | Flutter → Flask HTTPS API → Application Service → Domain Module → persistence.                                                                                                       | Token, role, authorization, invariants, transaction, and idempotency.                                                                                                           |
| Push notifications    | Backend → FCM → all active devices registered to the recipient account after commit.                                                                                                 | Server-only credentials; direct best-effort post-commit attempt; outcome written to `notificationSendLogs/{sendLogId}` without automatic expiry/deletion; no Queue/Outbox/Worker or scheduled retry; invalid tokens deactivated immediately. |
| Media upload/download | Flutter compresses the image; Flask validates ownership, usage context, and file constraints, then mediates upload/download through signed URLs using Supabase Storage Free for MVP. | One-context-per-asset, participant privacy, approved image limits, Backend validation, and signed-URL authorization.                                                            |

## 6.1 Backend Request Flow

• Flutter sends the Firebase ID Token over HTTPS.

• Flask verifies token validity and resolves the Firebase identity using a trusted server-side mechanism.

• Backend loads UserAccount and checks active account state, role, resource ownership, booking participation, and current state. Registration does not create UserAccount or a role profile before email OTP verification.

• Application Service executes the use case; Domain enforces invariants; required persistence changes commit atomically.

• The response returns the committed business result. After commit, the Backend makes a direct best-effort FCM send attempt; MVP does not use a notification Queue, Outbox, Worker, or scheduled retry.

# 7. Backend Modules & Responsibilities

The Backend is one Flask deployable application divided into cohesive Modules. Boundaries reflect Domain ownership, not separate services. Internal communication uses Application Services or explicit interfaces, not HTTP calls to the same application.

| **Backend Module**   | **Owned Responsibilities**                                                                                           | **Key Dependencies**                                                        |
|----------------------|----------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------|
| Authentication & OTP | Email verification, password-reset OTP policy/lifecycle, coordination with Firebase Auth.                            | Identity & Access; email provider; Firebase Auth.                           |
| Identity & Access    | ID Token verification, application identity, role/account-state checks, authorization.                               | Firebase verifier adapter; Accounts.                                        |
| Accounts & Profiles  | UserAccount, CustomerProfile, ProviderProfile, shared identity, default address.                                     | Identity & Access; Shared Media.                                            |
| Provider Management  | ProviderService, ServiceCategory catalog, ProviderCoverage, Governorate data, ProviderWorkingSchedule, work periods. | Accounts; Shared Media; consumed by Discovery/Booking.                      |
| Discovery            | Read-only provider/service queries, governorate filtering, rating/price ordering.                                    | Provider Management; Reviews; account display data.                         |
| Booking              | Booking aggregate, snapshots, negotiation, appointment proposals, clarification, cancellation, lifecycle/history.    | Accounts; Provider Management; Media; Notifications; Chat/Review contracts. |
| Chat                 | BookingChat aggregate and immutable text messages; availability gated by Booking.                                    | Booking eligibility contract; Accounts for live identity.                   |
| Reviews & Ratings    | Review, ProviderReply, publication eligibility, RatingSummary read model.                                            | Booking completion eligibility; Accounts; Discovery consumes summary.       |
| Notifications        | DeviceRegistration, direct post-commit FCM attempts, technical send-outcome logs, and invalid-token handling.        | FCM; recipient account/devices; committed business state.                   |
| Shared Media         | MediaAsset metadata, storage abstraction, file lifecycle/access integration.                                         | Supabase Storage Free (MVP candidate); consumers own usage rules.           |

## 7.1 Logical Module Dependencies

![Module Dependencies and Ownership Diagram](assets/system-architecture/module-dependencies-and-ownership.png)

Figure 3 — Logical Backend Module Dependencies and ownership.

## 7.2 Dependency Rules

• No circular dependencies between Modules.

• Booking alone changes Booking lifecycle state; Chat/Reviews use Booking-owned eligibility contracts.

• Provider Management owns service/coverage/schedule; Discovery is read-only; Booking revalidates before creation.

• Reviews owns RatingSummary; Discovery consumes but never updates it.

• Shared Media owns asset/file lifecycle; consuming Domains own attachment eligibility, count, and edit rules.

• Infrastructure SDKs/providers remain behind adapters and do not leak into Domain Entities.

• Controllers are thin: validate request shape, invoke Application Service, translate result to HTTP.

# 8. Domain Design Overview

Conceptual Domain Design is documented for all approved business areas. This does not complete Firestore schema, ERD, collection boundaries, or API contracts; those are separate technical deliverables.

| **Domain**          | **Core Model / Ownership**                                                                | **Status**                                                                                                                   |
|---------------------|-------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------|
| Accounts & Identity | UserAccount, one role-specific profile, identity lifecycle.                               | Conceptual decisions approved.                              …31435 tokens truncated…

Database Detailed Design Part 5 still requires practical validation of Firestore queries/indexes/Security Rules before the Database Design is formally closed. API completion does not imply that validation has passed.

MVP constraints remain unchanged: no payments, no Firebase Blaze/billing, no Admin role, and no paid infrastructure assumption. Candidate free services remain subject to practical testing.

## 19.7 Next Review Sequence

Review endpoint contracts module by module, starting with Authentication & Accounts, then Provider Management, Discovery, Booking/Negotiation, Chat, Reviews, Shared Media, and Device Registration. Close each module only after its request/response schemas, authorization, idempotency, validation, errors, and tests are agreed.

Latest status: API design decisions approved; Endpoint Inventory and contracts are initial drafts awaiting module-by-module review.

# 20. Testing Strategy & Quality Design Update — v0.9

This section records the approved Testing Strategy & Quality Design decisions for the MVP. It translates the approved testing choices into a coherent verification approach without changing the product scope or the functional requirements in the Baseline and SRS.

## 20.1 Approved Testing Strategy

The project adopts the Test Pyramid. The largest share of automated tests should be fast unit tests for Domain rules, business validation, and deterministic logic. Backend integration/API tests verify persistence, transactions, authorization, and service boundaries. Flutter tests cover application logic and presentation behavior. A smaller, focused End-to-End suite verifies complete critical user journeys.

- Unit tests: Domain entities/value objects, business rules, validation, use cases, mappers, and deterministic utilities.

- Integration/API tests: Flask endpoints, Firestore transactions, repository boundaries, authorization, idempotency, and external-service adapters.

- Flutter tests: repositories/use cases/mappers, Bloc/Cubit state transitions, and widget behavior including Loading, Error, Empty, and populated states.

- End-to-End tests: a limited set of high-value workflows across Flutter, Backend, Firebase, and required integrations.

## 20.2 Backend Integration Test Environment

Routine backend integration tests use Firebase Emulator Suite for Firebase Authentication and Cloud Firestore. External services are replaced by Mocks/Fakes in routine automated tests so that tests remain deterministic, repeatable, and do not consume production/free-tier quotas.

- Use isolated test data and a repeatable setup/cleanup strategy; tests must not depend on personal or production accounts/data.

- Use controlled Mocks/Fakes for Brevo email delivery, Supabase Storage, and Firebase Cloud Messaging (FCM) in the regular test suite.

- Before release, run a limited set of real-service smoke tests for Brevo, Supabase Storage, and FCM to validate credentials, connectivity, configuration, and the actual integration path.

- Real-service smoke tests are gated by practical verification of free-tier limits and the no-billing constraint. No Firebase Blaze upgrade or paid billing assumption is permitted for MVP testing.

A dedicated cloud Firebase Test Project is not the default routine test environment. It may be considered only if emulator coverage proves insufficient and the project can remain within the approved cost and account constraints.

## 20.3 Flutter Testing Strategy

- Unit tests for Repositories, Use Cases, and Mappers, including success, validation failure, network failure, and data-mapping cases.

- Bloc/Cubit tests for state transitions, loading/error/success states, retries, stale data, draft retention, and conflict handling.

- Widget tests for screens and reusable components, including Loading, Error, Empty, populated, validation, and Arabic RTL layouts where applicable.

- Android integration tests for selected critical flows that require real platform behavior, such as authentication/session handling, local persistence, file selection/upload handoff, and notification permission behavior.

The strategy is layered rather than minimal/manual-only. Manual exploratory testing remains useful for usability and device/network behavior, but it does not replace automated coverage of repeatable business rules and critical regressions.

## 20.4 End-to-End Coverage

End-to-End tests cover critical workflows and selected negative/authorization scenarios, not only successful happy paths.

- Customer and Provider registration, email verification, sign-in, and account-role access.

- Provider discovery, filtering/sorting, and Provider details/reviews.

- Booking creation, including the initial offer, requested appointment, address, and permitted optional image.

- Clarification request/response and price-offer and appointment-proposal negotiation.

- Acceptance after both price and appointment agreement, followed by allowed Booking status transitions.

- Chat availability and sending after Accepted, then read-only behavior when the Booking reaches a terminal state.

- Completion, Customer review publication, and optional Provider reply.

- Negative cases: access to another user’s Booking; wrong-role or disallowed-state commands; stale expectedVersion; invalid or non-pending Offer/Appointment Proposal acceptance; duplicate idempotent requests; and image/notification integration failure.

Negative tests must assert both the expected HTTP/error outcome and that unauthorized or invalid operations did not partially mutate business data. Notification or media failure must not incorrectly roll back a successfully committed business operation where the approved design specifies failure isolation.

## 20.5 Performance & Capacity Test Profile

Use a representative mixed workload of up to 25 concurrent users, aligned with the SRS workload scope:

- 10 users performing Discovery, provider search, filtering, and browsing.

- 8 users performing Booking creation, offer/appointment negotiation, and related Booking operations.

- 4 users using Chat.

- 3 users viewing Booking details and history.

Measure response-time percentiles (including the SRS 95th-percentile targets), success/error rates, and relevant Firestore reads/writes. Record test data volume, environment, run duration, concurrency profile, and network conditions so results can be reproduced.

The approved SRS targets remain unchanged: 95% of page/data display operations complete within 3 seconds under normal connectivity and the agreed workload; 95% of Booking, negotiation, and Chat operations complete within 2 seconds. Image upload duration and external-service latency are excluded from these operation targets.

Measure hosting Cold Starts separately and report them explicitly. Do not hide cold-start latency inside steady-state measurements, and do not use periodic Ping/Keep-Alive traffic to bypass free-hosting idle behavior.

## 20.6 Test Environment & Android/Network Matrix

- Minimum supported and performance-tested baseline: Android 10+ device with at least 3 GB RAM.

- At least one newer Android device with more memory to identify device-specific behavior.

- Different screen sizes/resolutions, with particular attention to Arabic RTL layout, text wrapping, navigation, and input behavior.

- Wi-Fi and Mobile Data connectivity.

- Weak and intermittent connectivity, connection loss during reads and writes, and recovery/reconnection.

- Offline cache and stale-while-revalidate behavior, local drafts, synchronization, and conflict handling.

Offline tests must confirm that cached server data remains read-only, drafts remain local until explicit submission, failed commands are not silently auto-submitted, and the server remains authoritative after reconnection.

## 20.7 Quality Gates, Traceability & Remaining Execution Work

- Every core SRS requirement and approved business invariant must map to at least one automated test or a documented verification procedure.

- Pull Requests must run the agreed automated test suite through GitHub Actions; merging to main and automatic deployment remain conditional on passing required checks, as already approved in the deployment design.

- Release readiness requires passing critical workflow and authorization tests, no unresolved critical/high-severity defects, and performance evidence against the approved SRS workload/targets.

- Test failures and defects should be reproducible and traceable to a requirement, decision, endpoint, domain rule, or UI flow. Preserve request/correlation identifiers where applicable without exposing secrets or personal data in logs.

Decision status: all six Testing Strategy & Quality Design choices are approved. This approval closes the planning/design decision set for this section; it does not mean that the test suites have already been implemented or passed.

Remaining execution evidence includes implemented unit/integration/widget/E2E suites, Firebase Emulator configuration, real-service smoke-test results, Android/network matrix results, and a reproducible performance report. Database Detailed Design Part 5 still requires practical query/index/Security Rules validation before the Database Design is formally closed.

MVP constraints remain unchanged: no payments, no Firebase Blaze/billing, no Admin role, and no assumed paid infrastructure. Free-tier services and integrations remain subject to practical verification.

## 20.8 Approved Testing Decision Register

| Decision                         | Approved choice                                                                                                                                                                                                  |
|----------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Testing Strategy                 | Test Pyramid: many unit tests, backend integration/API tests, Flutter unit/Bloc/widget tests, and a smaller critical E2E suite.                                                                                  |
| Backend Integration Testing      | Firebase Emulator Suite for Auth and Firestore; Mocks/Fakes for routine external-service tests; limited real-service smoke tests for Brevo, Supabase Storage, and FCM before release.                            |
| Flutter Testing                  | Layered testing: Repository/Use Case/Mapper unit tests, Bloc/Cubit tests, widget tests for key UI states, and Android integration tests for critical platform flows.                                             |
| End-to-End Testing               | Critical workflows plus negative/authorization/conflict/failure scenarios; not happy paths only.                                                                                                                 |
| Performance Testing              | Representative mixed workload up to 25 concurrent users: 10 Discovery, 8 Booking/Negotiation, 4 Chat, and 3 Booking details/history. Cold Starts measured separately.                                            |
| Test Environment & Device Matrix | Android 10+ / 3 GB baseline plus a newer device; multiple screen sizes and Arabic RTL; Wi-Fi/Mobile Data; weak/intermittent connectivity, loss/reconnect, offline cache, drafts, synchronization, and conflicts. |

Latest status: Testing Strategy & Quality Design decisions approved. Module Implementation Breakdown is the next planning step; team allocation and sprint planning remain later roadmap activities.

# 21. Implementation Readiness, Validation Status & Execution Gates — v1.0.1

This section is an execution-status supplement to the approved architecture. It distinguishes documented design decisions from work that is not yet implemented, tested, or independently reviewed. A design statement in this document is not evidence that the corresponding control has passed verification.

## 21.1 Status Legend

| **Status**                               | **Meaning**                                                                                    |
|------------------------------------------|------------------------------------------------------------------------------------------------|
| APPROVED DESIGN                          | Decision is agreed and documented; implementation may still be pending.                        |
| DESIGN BASELINE — IMPLEMENTATION PENDING | Detailed direction is documented; code, migrations, or integration tests are not yet complete. |
| OPEN — IMPLEMENTATION VALIDATION         | A design exists, but executable artifacts or evidence are incomplete.                          |
| NOT VERIFIED / NOT TESTED                | No successful test evidence is recorded in the current planning baseline.                      |
| ADMIN REVIEW PENDING                     | Document-control/sign-off activity remains; this does not reopen approved requirements.        |

## 21.2 Open Items and Required Evidence

| **Area**                                    | **Current position / remaining work**                                                                                                                                                                                                                                    | **Status**                                                |
|---------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------|
| Firestore schema & query/index verification | Designed at collection/query level; final field catalogue, composite-index manifest and all production-like query tests remain to be completed. Validate with Firestore Emulator and test project.                                                                       | OPEN — implementation validation                          |
| Firestore Security Rules                    | Authorization principles and read allowlist are documented; executable rules and positive/negative emulator tests must be completed before protected direct-read integration.                                                                                            | OPEN — security gate                                      |
| API contracts / OpenAPI                     | API patterns and endpoint decisions are recorded; exhaustive DTOs, validation schemas, error catalogue and generated OpenAPI must be frozen per Capability before parallel implementation.                                                                               | OPEN — contract gate                                      |
| Supabase Storage                            | Signed upload/download direction and media constraints are documented; bucket policies, path authorization, expiry/renewal, cleanup, free-tier and no-billing proof remain to be tested.                                                                                 | NOT VERIFIED                                              |
| Brevo email OTP                             | Adapter and delivery-state design are documented; live delivery, domain/sender setup, rate limits, failure handling and free-tier constraints require a PoC.                                                                                                             | NOT VERIFIED                                              |
| FCM                                         | Token registration and push-send responsibilities are documented; physical Android receipt, post-login contextual permission request/no automatic re-prompt after denial, invalid-token cleanup and send-failure behavior require testing.                               | NOT VERIFIED                                              |
| Hosting                                     | Render Free is a candidate; PythonAnywhere Free is fallback. Cold start, runtime limits, outbound connectivity, HTTPS, health checks and availability must be measured.                                                                                                  | NOT VERIFIED                                              |
| Offline local database                      | The logical schema and lifecycle are defined as the design baseline; SQLCipher with Android Keystore is the selected encryption design. Drift migrations, encryption integration, account isolation, encrypted image files and migration tests remain to be implemented. | APPROVED DESIGN — implementation and verification pending |
| Offline sync/conflict                       | TTL, refresh triggers, stale cache and manual conflict review are specified; implement deterministic tests for races, stale versions, ambiguous mutation outcomes and manual retry.                                                                                      | DESIGN BASELINE — implementation pending                  |
| Performance / 25 concurrent users           | SRS workload and response-time targets are documented; run in a representative non-production environment and record p50/p95, failures and environment limitations.                                                                                                      | NOT TESTED                                                |
| Android device/network matrix               | Emulator and physical-device checks, Android 10/API 29+ compatibility, 3GB RAM minimum performance profile, offline toggling and notification permission behavior remain to be executed.                                                                                 | NOT TESTED                                                |
| Release / operations                        | Release candidate, secrets, logs, health checks, demo data/accounts, rollback/redeploy steps and user-facing operational guide must be verified before handoff.                                                                                                          | NOT TESTED                                                |
| SRS document control                        | SRS v2.1 requirements are treated as authoritative; final administrative review/sign-off and document metadata closure remain pending. No requirement scope is reopened by this note.                                                                                    | ADMIN REVIEW PENDING                                      |

## 21.3 Mandatory Execution Gates

- API contract gate: freeze DTOs, validation, error mapping, pagination and mutation semantics per Capability before its Backend and Flutter implementations proceed in parallel.

- Firestore security gate: do not integrate protected direct reads until executable Rules pass Emulator positive and negative tests. Client business writes remain denied.

- Offline gate: implement and test the Drift schema, encryption, refresh/draft lifecycle and conflict flow before Offline feature acceptance.

- External provider gate: do not treat Render, Brevo, Supabase or FCM as operationally accepted until the relevant PoC has evidence and confirms the no-billing constraint.

- Release gate: no MVP acceptance based only on a green unit-test suite. Require integration/E2E evidence, Android device checks, performance results, known-issues list and a rehearsed core demo.

# 22. Local Database, Offline Synchronization & Conflict Design — MVP Baseline (v1.0.1)

Decision boundary: the server (Flask + Firestore) remains authoritative. Local SQLite is limited to encrypted read-only cache and unsent user drafts. There is no offline business-command queue, no automatic replay, and no Last Write Wins policy.

## 22.1 Local Persistence Technology & Security

- SQLite via Drift. Use explicit schema versioning and tested migrations. The table list is a logical MVP schema baseline; exact SQL column affinities, indexes, constraints and JSON payload shapes must be finalized in the implementation migration.

- Every cache and draft must be isolated by owner_uid and immediately inaccessible to a different account after logout/account switch. Whether the prior account's encrypted local data is retained in its isolated namespace or cleared on logout remains OPEN for Project Owner approval; do not implement a new automatic deletion or retention policy before that decision.

- Do not persist passwords, OTPs, Firebase ID/refresh tokens, privileged service credentials or other secrets in the local database.

- SQLCipher encryption is selected and required;

- Draft images live in app-private encrypted storage; database stores only references and metadata. Delete files only after confirmed server success or explicit user deletion.

- Chat history is not part of offline cache in MVP. A typed unsent chat message may be retained as a Draft; no offline chat send queue.

- All server business writes go through Flask. Local database must never be treated as a source of truth or as a queue of commands to replay.

## 22.2 Logical Local Schema

| **Table**                 | **Logical columns / key fields**                                                                                                                                                                                  | **Freshness / lifecycle**                                                               |
|---------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------|
| cached_provider_summaries | owner_uid, provider_id, display_name, photo_ref, category_id, governorate_id, starting_price, rating, review_count, server_updated_at; PK(owner_uid, provider_id); index(owner_uid, category_id, governorate_id). | TTL 15 minutes; authorized read refresh only; retain stale content if refresh fails.    |
| cached_search_pages       | owner_uid, query_key, page_cursor, ordered_provider_ids, fetched_at; PK(owner_uid, query_key, page_cursor).                                                                                                       | TTL 15 minutes; cache read; replaced after successful refresh.                          |
| cached_provider_details   | owner_uid, provider_id, profile_fields, service_snapshot, coverage_summary, schedule_summary, server_updated_at; PK(owner_uid, provider_id).                                                                      | TTL 30 minutes; refresh from server only.                                               |
| cached_provider_reviews   | owner_uid, review_id, provider_id, rating, comment, reply, server_updated_at; PK(owner_uid, review_id); index(owner_uid, provider_id).                                                                            | TTL 30 minutes; read-only and refreshed from server.                                    |
| cached_bookings           | owner_uid, booking_id, role, status, version, other_party_summary, appointment, address_snapshot, server_updated_at; PK(owner_uid, booking_id); index(owner_uid, status, server_updated_at).                      | Active 5 minutes; closed 24 hours; client cannot persist a fake business transition.    |
| cached_account_profile    | owner_uid, fixed_role, display_fields, profile_payload, server_updated_at; PK(owner_uid).                                                                                                                         | TTL 30 minutes; current account only.                                                   |
| cache_metadata            | owner_uid, cache_key, data_type, fetched_at, expires_at, server_version, last_attempt_at, last_error; PK(owner_uid, cache_key); index(expires_at).                                                                | Retain while associated cache exists; managed by Sync Coordinator.                      |
| drafts                    | draft_id, owner_uid, feature_type, operation_type, target_id, payload_json, base_booking_version, base_snapshot_at, state, created_at, updated_at, last_error; PK(draft_id); index(owner_uid, state, updated_at). | No automatic expiry; local until manually submitted successfully or explicitly deleted. |
| draft_media               | media_id, draft_id, encrypted_local_path, mime_type, byte_size, checksum, created_at; PK(media_id); index(draft_id).                                                                                              | Encrypted files; delete after successful submission or explicit draft deletion.         |
| sync_metadata             | owner_uid, scope_key, last_successful_sync_at, last_attempt_at, last_error_code; PK(owner_uid, scope_key).                                                                                                        | Retain last sync state by scope/screen.                                                 |

This logical schema baseline is aligned with the Offline & Sync sheet in Task Board v1.2; it is not a claim that SQL DDL or migrations have been implemented. The implementation Owner must finalize column types, constraints, indexes, and migration tests.

## 22.3 Cache Freshness Policy

| **Data category**                  | **TTL**            | **Expiry behavior**                                                                    |
|------------------------------------|--------------------|----------------------------------------------------------------------------------------|
| Search results / provider listings | 15 minutes         | Mark stale; preserve if refresh fails.                                                 |
| Provider details and reviews       | 30 minutes         | Mark stale; preserve if refresh fails.                                                 |
| Active bookings                    | 5 minutes          | Refresh on entry/resume/connectivity; stale state must be revalidated before mutation. |
| Closed booking history             | 24 hours           | Read-only stale display is allowed with last-sync indicator.                           |
| Account/profile                    | 30 minutes         | Refresh from authoritative server; enforce account scoping.                            |
| Chat history                       | Not cached offline | Online Firestore listener/read path only; unsent typed message may be a local draft.   |
| Unsent drafts and draft media      | No TTL             | Retain until confirmed submission or explicit user deletion.                           |

## 22.4 Synchronization & Conflict Flow

1.  Read path: render cached data immediately when available; if TTL expired or cache absent, mark stale/loading and request server refresh. Successful response replaces the relevant snapshot and metadata atomically.

2.  Automatic refresh triggers: connectivity restored while app active, app resumed, screen entered, and user pull-to-refresh. Deduplicate concurrent refreshes by cache key.

3.  TTL expiry marks data stale; it does not delete it. If refresh fails, keep last known data, display offline/stale indicator and last successful sync time.

4.  Draft creation/edit: persist locally with owner_uid, type, related resource, payload, base server version/state where applicable, and any local media references. Drafts have no automatic expiry.

5.  Manual submit only: require connectivity, validate required media, fetch latest server state when relevant, and show a final review before sending.

6.  Concurrency: send expectedVersion and Idempotency-Key. Backend transaction validates current state/version and authorization. Stale version/state returns 409; no silent overwrite or Last Write Wins.

7.  On 409: keep draft, fetch latest server snapshot, show changed fields/state and explain why action may no longer be allowed. User must revise/reconfirm; if action is no longer valid, mark Blocked and allow edit/delete.

8.  Ambiguous timeout: keep draft and original idempotency key. Explicit retry uses the same key within the server's 24-hour idempotency retention window; if outside that window, reconcile operation status before creating a new key.

9.  Delete draft and local media only after a confirmed successful server response, or explicit user deletion. Failed submissions retain the draft.

10. On connectivity restoration, refresh reads only. Never automatically submit Booking, Offer, Clarification, Chat, Review or Provider changes.

## 22.5 Required Offline/Conflict Test Scenarios

- Cold start offline with a valid cache; stale cache after TTL; failed refresh preserves data and shows last successful sync.

- Connectivity restoration while app is active triggers read refresh once per cache key; duplicate triggers are deduplicated.

- Draft survives app restart, failed request, process termination and account session transitions without leaking to another account.

- Draft image remains available after failed submission and is removed only after success or explicit deletion.

- Booking version unchanged: manual submit succeeds once; repeated same idempotency key does not create a duplicate.

- Booking version changed by the other participant: API returns 409; draft is retained; latest state is shown; no automatic merge or submission occurs.

- Action becomes invalid because Booking state changed: draft is marked Blocked and cannot be submitted until user revises or deletes it.

- Timeout after server commit: explicit retry with same idempotency key returns original outcome without duplicate mutation.

- Timeout before server commit: draft remains; retry is explicit and uses the idempotency contract.

- App returns online with pending drafts: no draft is submitted automatically.

- SQLCipher key retrieval/rotation or unavailable Keystore path is handled safely; no plaintext database fallback.

- Sign-out/sign-in with another account cannot expose previous account cache or drafts.

## 22.6 Implementation Completion Criteria

- Drift migrations are versioned, deterministic and covered by tests.

- SQLCipher encryption and Android Keystore protection are verified on supported Android versions.

- All user-scoped records are isolated by owner_uid and tested across account switching.

- Cache TTL, stale display, refresh deduplication and failure behavior pass automated tests.

- Draft lifecycle and local media retention/deletion pass automated tests.

- Conflict and ambiguous-outcome tests prove no automatic business writes, no Last Write Wins and no duplicate mutation.

- Offline acceptance evidence is reviewed by the task Owner and included in the release evidence.

Corrective release v1.0.1 date: 07 December 2026. This update reconciles decisions and validation obligations; it does not claim that any outstanding test or integration has passed.

---

## Source Word Header and Footer (Layout Metadata)

The original DOCX repeats the following header and footer on its pages. They are recorded once here because Markdown has no page layout or repeating page furniture.

- **Running header:** `HOME SERVICES MARKETPLACE | SYSTEM & ARCHITECTURE DESIGN`
- **Running footer:** `Page {PAGE} | v1.0.1 | 07 December 2026`

`{PAGE}` represents Word's dynamic PAGE field; its displayed value depends on pagination and is not fixed document content.

