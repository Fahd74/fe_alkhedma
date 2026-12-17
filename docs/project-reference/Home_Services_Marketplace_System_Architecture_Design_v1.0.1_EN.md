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
| Accounts & Identity | UserAccount, one role-specific profile, identity lifecycle.                               | Conceptual decisions approved.                                                                                               |
| Provider Management | Service, fixed catalog, governorate coverage, recurring schedule.                         | Approved.                                                                                                                    |
| Discovery           | Query/read-only Domain; no business Aggregate.                                            | Approved.                                                                                                                    |
| Booking             | Booking Aggregate Root owns lifecycle, negotiation and transitions.                       | Approved.                                                                                                                    |
| Chat                | BookingChat Aggregate Root; one chat per accepted booking.                                | Approved.                                                                                                                    |
| Reviews & Ratings   | Review Aggregate Root and RatingSummary read model.                                       | Approved.                                                                                                                    |
| Notifications       | Device registrations and technical send-attempt logs; no NotificationEvent Domain entity. | Approved; no Queue/Outbox/Worker or scheduled retry; invalid tokens are deactivated.                                         |
| Shared Media        | MediaAsset independent Entity; consumer Domains own usage rules.                          | Approved; Supabase Storage Free and Backend-mediated signed URLs selected for MVP, subject to free-tier and privacy testing. |

## 8.1 Modeling Conventions

• Aggregate Roots protect business invariants and are the entry point for changes inside their Aggregate.

• Entities have identity/lifecycle; Value Objects are defined by values and owned by an Entity/Aggregate.

• Read Models may be denormalized for queries but do not become alternative owners of business rules.

• Snapshots preserve booking-time facts so later edits do not rewrite historical transaction context.

# 9. Approved Domain Models & Business Rules

## 9.1 Accounts & Identity

| **Model Element**      | **Approved Decision**                                                                                                                                                                 |
|------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| UserAccount            | Owns shared identity: profile picture, full name, email, optional phone, immutable role, Firebase UID, internal ID, and created/updated timestamps.                                   |
| Role-specific Profile  | Each account has exactly one fixed role and exactly one matching profile: CustomerProfile or ProviderProfile. The other profile does not exist.                                       |
| CustomerProfile        | Owns CustomerDefaultAddress as a Value Object. Default address is required at customer registration, can be edited/deleted later, and may become null. City/Area is manually entered. |
| CustomerDefaultAddress | Governorate, manually entered City/Area, Street, Building Number, optional Floor/Apartment, optional Landmark.                                                                        |
| ProviderProfile        | Owns optional bio and yearsOfExperience. ProviderService, ProviderCoverage, and ProviderWorkingSchedule belong to Provider Management, not this profile.                              |
| Rating ownership       | Average rating and review count are owned/derived by Reviews & Ratings, not ProviderProfile fields.                                                                                   |
| Account verification   | Firebase Auth may establish the credential identity first, but the Backend creates UserAccount and the matching role profile only after the required email OTP succeeds; the new application account is active only then. |

### Authentication & OTP Policy

| **Policy**         | **Approved Value**                                                                                                      |
|--------------------|-------------------------------------------------------------------------------------------------------------------------|
| Purpose            | Separate Email Verification and Password Reset purposes; no phone OTP.                                                  |
| Format / lifetime  | Six numeric digits; valid for 5 minutes; single use.                                                                    |
| Resend             | Available after 60 seconds; maximum 5 messages/hour/email/purpose; new code invalidates previous code.                  |
| Attempts           | Maximum 5 attempts per code; then invalidate and require a new challenge.                                               |
| Password reset     | After valid OTP, user enters and confirms the new password in the same flow.                                            |
| Sign-in protection | Email/password sign-in remains direct through the Firebase Authentication client SDK. Firebase-managed abuse protections govern throttling and any temporary rejection; the MVP promises no fixed threshold, time window, delay sequence, or permanent-lockout policy. The client displays service results; it does not implement a UI-only timer. App Check is not an MVP requirement. |

The approved OTP authority and core implementation direction are Flask-generated custom OTPs, Firebase Admin SDK integration, HMAC/hash storage with a Backend-only pepper, and Brevo through a Provider Adapter. Detailed endpoint contracts, sender/domain setup, deliverability, rate-limit enforcement, and free-tier suitability remain implementation and validation work.

## 9.2 Provider Management

| **Model Element**       | **Approved Decision**                                                                                                                                                 |
|-------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| ProviderService         | Separate Entity owned by Provider Management and linked to one provider account. One service listing per provider in MVP, with one fixed category and starting price. |
| ServiceCategory         | Static Reference Data with the original ten categories; users cannot create categories.                                                                               |
| Starting Price          | Mandatory; minimum provider starting price is EGP 300. Offers/final agreed amount cannot be below the applicable booking-time starting-price snapshot.                |
| ProviderCoverage        | Separate Entity; one record per provider/governorate pair; duplicates prohibited. At least one governorate is required and the last one cannot be removed.            |
| Governorate             | Static Reference Data. Search/filtering is governorate-only; no city/area, distance, or GPS filter.                                                                   |
| ProviderWorkingSchedule | One separate schedule Entity per provider, representing a recurring week. Holds workingDays plus one shared set of WorkingPeriod Value Objects.                       |
| WorkingPeriod           | Each period has startTime/endTime. The same periods apply to every selected working day; multiple periods per day are supported.                                      |

### Service, Coverage & Schedule Rules

• Provider must select at least one governorate during setup and cannot remove the final remaining governorate.

• Service category/price, coverage, and schedule may be edited at any time; changes apply to future discovery/new requests only and do not rewrite existing bookings or recorded appointments.

• Provider is not discoverable until at least one working day and one valid working period are configured.

• Minute precision; startTime \< endTime; no overlapping periods; no overnight periods.

• Schedule repeats weekly; no date-specific holidays/exceptions in MVP.

• Every new AppointmentProposal is checked against the current schedule at proposal creation. Existing proposals and confirmed appointments do not auto-change after schedule edits.

## 9.3 Discovery

• Query/read-only Domain; no business Aggregate or independent write ownership.

• Combined filters use AND. Search matches provider name or service type through prefix/token behavior, not general full-text search.

• Governorate is the only geographic filter; preselect from customer default address when available, otherwise require manual selection.

• Default sort is highest average rating. Providers with no reviews remain and appear last for rating sort. Price sort is ascending starting price.

• Category catalog, provider-card fields, and provider-details behavior remain defined by Baseline/SRS and are not reopened here.

## 9.4 Booking

Booking is the Aggregate Root and sole authority for booking lifecycle transitions. Chat and Reviews do not modify Booking state directly; they use Booking-owned eligibility contracts.

| **Model Element**             | **Purpose / Approved Structure**                                                                                                                                            |
|-------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| CustomerRequestDetails (VO)   | Problem description and initial image refs. Customer may edit initial details only until Provider first response.                                                           |
| ProviderServiceSnapshot (VO)  | Captures providerServiceId, providerAccountId, serviceCategoryId, startingPriceSnapshot, and service-category display-name snapshot at booking creation.                    |
| BookingAddressSnapshot (VO)   | Stores service address independently from CustomerDefaultAddress; later profile-address edits do not change existing booking address.                                       |
| PriceOffer (Entity)           | Historical negotiation record: Pending, Accepted, Rejected, Cancelled, Superseded. Rejection rejects that offer only; Booking remains Pending and negotiation may continue. |
| AppointmentProposal (Entity)  | One model for initial appointment and post-acceptance reschedule: Pending, Accepted, Declined, Superseded. One pending proposal at a time.                                  |
| ClarificationRequest (Entity) | One open request at a time; contains provider request and one CustomerResponse VO. Response closes it and returns Booking to Pending. No response deadline.                 |
| CancellationDetails (VO)      | Actor, required reason code, optional details, cancelledAt. Either party may cancel Accepted only before On The Way / execution starts.                                     |
| BookingStatusHistory          | Records lifecycle status transitions only, not every event/chat action.                                                                                                     |

### Booking Lifecycle & Negotiation Rules

| **Topic**            | **Approved Rule**                                                                                                                                                             |
|----------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Main statuses        | Pending, Clarification, Accepted, On The Way, In Progress, Completed, Rejected, Cancelled. No Expired. Repriced/Rescheduled are operations/events, not main statuses.         |
| Acceptance           | Accepted only after both final price and appointment are agreed. Negotiations may proceed in parallel.                                                                        |
| Price                | Store agreedPrice and acceptedPriceOfferId. Offer/final price cannot be below startingPriceSnapshot. Clarification does not change the original offer.                        |
| Initial request lock | firstProviderResponseAt records first Provider response; afterwards Customer cannot edit initial request details/address/images.                                              |
| Appointment          | New proposal must be future-dated and within current Provider schedule at proposal time. Current confirmed appointment stays until new proposal is accepted.                  |
| Clarification        | One open request; one Customer response per request; another clarification may follow; no deadline.                                                                           |
| Provider rejection   | Pre-acceptance rejection sets Rejected and requires a reason from the fixed SRS catalogue; Other may carry optional details.                                                  |
| Cancellation         | Customer may cancel Pending/Clarification. Either party may cancel Accepted only before On The Way; if Provider jumps to In Progress, no cancellation after execution starts. |
| Execution status     | Only Provider updates execution status. On The Way is optional; Accepted may move directly to In Progress.                                                                    |
| Availability         | Requested appointment is within working hours but does not guarantee availability. No service-duration model or automatic overlap prevention in MVP.                          |

### Clarification & Image Limits in MVP

| **Context**            | **MVP Limit**                      | **File Rules**                                            |
|------------------------|------------------------------------|-----------------------------------------------------------|
| Initial booking        | 1 image maximum                    | JPG/JPEG/PNG/WEBP; max 5 MB before automatic compression. |
| Provider clarification | 3 images maximum                   | Same formats and per-image size rule.                     |
| Customer response      | 1 image in MVP; Production up to 3 | Same formats and per-image size rule.                     |

## 9.5 Chat

| **Element**  | **Approved Rule**                                                                                                                                                    |
|--------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| BookingChat  | Separate Aggregate Root, unique by BookingId; one chat per booking. Created in the same transaction that changes Booking to Accepted; both succeed or fail together. |
| Messages     | Text-only; max 1000 characters; immutable after sending; no edit/delete in MVP.                                                                                      |
| Availability | Available only after Accepted; read-only after Completed, Cancelled, or Rejected. No push for regular chat messages.                                                 |

## 9.6 Reviews & Ratings

| **Element**             | **Approved Rule**                                                                                                                                                                     |
|-------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Review                  | Independent Aggregate Root; one review per Completed booking; rating 1–5; optional comment up to 1000 characters; immutable after publication.                                        |
| ProviderReply           | Optional single Value Object inside Review; up to 1000 characters; may be added any time and is immutable after submission.                                                           |
| RatingSummary           | Reviews-owned read model: ratingSum, reviewCount, averageRating. Discovery consumes it.                                                                                               |
| Publication consistency | Review publication and RatingSummary update occur in one transaction. Idempotency prevents double counting; if summary update fails, Review is not published. No moderation/deadline. |

## 9.7 Notifications

| **Element**                        | **Approved Rule**                                                                                                                                                                            |
|------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Delivery scope                     | Push only; no in-app center/history, reminders, preferences, or chat-message notifications.                                                                                                  |
| DeviceRegistration                 | One record per app installation; `deviceId` is a random UUID v4 generated once and persisted locally, then reused as `{deviceId}` in the existing registration/deactivation endpoints. It is independent of account identity and remains stable across logout/login and FCM token refresh. |
| Recipient devices                  | Send to all active DeviceRegistrations for the recipient account.                                                                                                                            |
| No NotificationEvent Domain entity | Separate technical send-attempt log with Attempted, Sent, and Failed outcomes; it is not a queue or Domain history.                                                                          |
| Failure isolation                  | Commit the business change first. The Backend then attempts direct FCM delivery and records the outcome; failure never rolls back business state. No Queue/Outbox/Worker or scheduled retry. |
| Payload                            | Minimal event type, BookingId, notification ID; app fetches details after authorization. FCM credentials are Backend-only.                                                                   |

## 9.8 Shared Media

| **Element**     | **Approved Rule**                                                                                                                                                                                                                                                                                                                   |
|-----------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| MediaAsset      | Independent Entity; each asset is tied to exactly one usage/context and is not reused across unrelated contexts.                                                                                                                                                                                                                    |
| Ownership split | Shared Media owns physical file/asset metadata and file lifecycle. Consumer Domains own attachment eligibility/count/edit lock/business retention rules.                                                                                                                                                                            |
| Format & size   | JPG/JPEG/PNG/WEBP; max 5 MB before automatic compression. Profile pictures use same constraints.                                                                                                                                                                                                                                    |
| Lifecycle       | Replacement/removal does not preserve historic versions. Booking images editable only before first Provider response. Clarification attachments fixed after submit. Unreferenced assets are cleanup candidates.                                                                                                                     |
| Storage         | Supabase Storage Free is the selected MVP direction. Runtime defaults were approved 17 Dec 2026 and are recorded in `docs/agent/OPEN_DECISIONS.md` EXT-01: private `media-private` bucket, `media/v1` opaque object keys, 600-second download URLs, provider-native two-hour upload URLs, Flutter 1600 px / quality 80 compression defaults, and daily orphan-cleanup cadence. Live provider configuration, free-tier/no-billing suitability, scheduler support, and image-quality verification remain outstanding. |

# 10. Cross-Domain Integration & Consistency

The following invariants are approved across Domain boundaries and are binding rules for database/API implementation.

| **\#** | **Cross-Domain Rule**          | **Required Effect**                                                                                                                                                                                                                                  |
|--------|--------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 1      | Booking creation revalidation  | Before creation, revalidate current ProviderService, governorate coverage, working schedule, and starting price. If stale/invalid, stop and ask Customer to refresh; never silently use stale Discovery data. Store snapshots only after validation. |
| 2      | AppointmentProposal validation | Validate each new AppointmentProposal against current ProviderWorkingSchedule at creation. Existing proposals/confirmed appointments are not auto-changed by later schedule edits.                                                                   |
| 3      | Historical identity display    | Historical Booking/Chat/Review records retain UserAccountId and display current name/profile picture. No historical identity snapshot; future name/photo edits update past displays.                                                                 |
| 4      | Post-commit Push delivery      | Commit the business change first; directly attempt FCM and log the outcome separately. No Queue/Outbox/Worker or scheduled retry; push failure never rolls back business state.                                                                      |
| 5      | Idempotency                    | Central Firestore Idempotency Records collection; 24-hour retention; same key + different payload = Conflict; concurrent duplicate commands are handled atomically.                                                                                  |
| 6      | Write-path boundary            | Business writes go through Flask. Flutter uses Firebase Auth and authorized Firestore reads/listeners under Rules. Signup/verification and device-token registration need dedicated flows.                                                           |
| 7      | Review transaction             | Review publication and RatingSummary update succeed/fail together; idempotency prevents double count.                                                                                                                                                |
| 8      | Account access                 | No UserAccount/profile is created before email OTP success. Only the resulting active account can enter protected app flows; Backend checks role/permissions and Rules separately restrict direct reads.                              |
| 9      | Multi-device push              | Send to every active DeviceRegistration of recipient account, not only last-used device.                                                                                                                                                             |
| 10     | Booking + Chat atomic creation | Booking Accepted and BookingChat creation occur in one transaction. BookingId uniquely identifies chat; no Accepted Booking without its chat.                                                                                                        |
| 11     | Domain ownership               | Booking owns booking state; Provider Management owns service/coverage/schedule; Reviews owns rating summary; Shared Media owns asset/file lifecycle; Discovery is read-only. Chat/Reviews use Booking eligibility contracts.                         |

## 10.1 Transaction Design Implications

• Atomicity is required for Booking acceptance + BookingChat creation and Review publication + RatingSummary update. Push delivery and its technical attempt log are not part of the business mutation transaction.

• Each Firestore atomic unit must stay within transaction/batch limits supported by the chosen SDK/plan; fan-out and document limits require technical verification.

• FCM is not sent inside a Firestore transaction. The Backend commits the business change first, then attempts direct FCM delivery. The send outcome is logged separately; MVP has no notification Queue/Outbox/Worker or scheduled retry. Push failure never rolls back business state.

# 11. Data Persistence & Read Models

| **Data Concern** | **Current Decision**                                                                                                                                                                                                                  | **Open Detail**                                                                                                            |
|------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------|
| Cloud DB         | Cloud Firestore is primary. Hybrid mapping; explicit collection/document paths; root and subcollection ownership; String IDs; embedded Value Objects; cursor pagination; and approved direct-read paths are documented in Section 18. | Complete remaining ERD, field-level schema details, final composite indexes, and emulator/query/Security Rules validation. |
| Local DB         | SQLite + Drift; encrypted with SQLCipher and Android Keystore; per-type TTL; refresh triggers and stale-draft review are approved.                                                                                                    | Exact local table schema, per-type TTL values, eviction/cleanup, and detailed draft lifecycle.                             |
| Read Models      | Discovery projection is card-only and has one entry per Provider/governorate; Reviews owns ProviderRatingSummary; Flutter reads approved Discovery and Booking paths directly.                                                        | Finish the exact query/index matrix and verify Security Rules compatibility and read-cost behavior.                        |
| Media files      | MediaAsset is independent; Supabase Storage Free is selected for MVP; Flutter compresses, Flask validates and mediates signed URLs; immediate + scheduled orphan cleanup.                                                             | Verify live private-bucket configuration, quotas/no-billing fit, scheduler support, and approved compression/URL behavior; see the 17 Dec 2026 decision in OPEN_DECISIONS EXT-01. |

## 11.1 Conceptual Data Ownership

• Accounts owns UserAccount and role-specific profiles.

• Provider Management owns ProviderService, ProviderCoverage, reference data, and ProviderWorkingSchedule.

• Booking owns booking state, negotiation records, clarification, snapshots, cancellation details, and status history.

• Chat owns BookingChat/messages; Booking remains source of eligibility and lifecycle state.

• Reviews owns Review, ProviderReply, and RatingSummary.

• Notifications owns device registrations and technical delivery records, not Domain notification-event entities.

• Shared Media owns MediaAsset and physical file lifecycle; consumers own usage rules.

## 11.2 Identifiers, Indexes & Queries

Firestore collection/document mapping, core identifier rules, field conventions, and approved query paths are recorded in Section 18 (v0.7). The complete ERD, remaining per-field schema details, final composite-index matrix, and executable Security Rules/query validation are still detailed-design work.

# 12. Security & Authorization Architecture

Security is enforced at multiple layers. Hiding a control in Flutter is not authorization. Every business command is authorized by Flask, while direct Firestore reads are independently constrained by Security Rules.

## 12.1 Authentication & Account State

| **Control**               | **Approved Direction**                                                                                                                                           | **Implementation Detail**                                                         |
|---------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------|
| Authentication            | Firebase Authentication; email/password only. Email is fixed; role is immutable.                                                                                 | Signup orchestration, ID-token verification adapter, and account synchronization. |
| Verification gate         | Email OTP must succeed before UserAccount or matching role profile is created. Firebase Auth identity may exist first; it grants no application access without the Backend account. | Exact failure recovery for Firebase/Firestore partial operations.              |
| Role authorization        | Each account has exactly one immutable role: Customer or Provider, and only the matching profile exists.                                                         | Detailed role-resource-action-state authorization matrix.                         |
| Password & login controls | Password minimum 8 characters; support at least 64. Email/password sign-in uses the Firebase client SDK and Firebase-managed abuse protections; the MVP promises no fixed attempt threshold, time window, progressive delay, or permanent-lockout policy. | Display provider responses; App Check is not an MVP requirement. |

## 12.2 OTP Security Policy

| **Parameter**  | **Approved Value**                                                                |
|----------------|-----------------------------------------------------------------------------------|
| Code           | 6 numeric digits; single-use.                                                     |
| Expiry         | 5 minutes from issue.                                                             |
| Resend         | Available after 60 seconds; a new code invalidates the previous code.             |
| Rate limit     | Maximum 5 emails per hour per email address and purpose.                          |
| Attempts       | Maximum 5 verification attempts per code; then invalidate and request a new code. |
| Purposes       | Separate Email Verification and Password Reset purposes.                          |
| Password reset | After valid OTP, set and confirm the new password in the same flow.               |

The approved OTP design uses Flask-generated custom OTPs, Firebase Admin SDK integration, HMAC/hash storage with a Backend-only pepper, and Brevo through a Provider Adapter. Detailed endpoint contracts, sender/domain setup, deliverability, rate-limit enforcement, and free-tier suitability remain implementation and validation work. Do not store plaintext OTPs.

## 12.3 Authorization Boundaries & Privacy

| **Resource / Data**    | **Visibility Rule**                                                                           |
|------------------------|-----------------------------------------------------------------------------------------------|
| Provider identity      | Provider name and profile picture are visible to customers in Discovery and provider details. |
| Customer identity      | Customer name and picture are visible only to the provider participating in that booking.     |
| Phone number           | Not visible to other users.                                                                   |
| Booking address        | The Customer and the relevant Provider may read the full address embedded in their Booking; no other account may access it. |
| Booking / Chat / Media | Visible only to authorized booking participants, subject to lifecycle and attachment rules.   |

**Approved Project Owner clarification — 14 December 2026 (`SH-SEC-01`):** The Customer who owns a Booking may read its complete Booking document, including the embedded service-address snapshot. This reconciles this section with SRS v2.1 FR-BOOK-010 / NFR-PRIV-001 and Section 18.4. Firestore Rules enforce the role-specific Booking owner field; all unrelated accounts remain denied. Client business writes remain denied.

## 12.4 Security Controls Still to Design

• Firestore Security Rules for every client-readable collection/document and query shape.

• Complete authorization matrix covering ownership, role, booking participation, state, and field-level exposure.

• Media storage rules, signed/temporary URL strategy, upload authorization, and download authorization.

• Secrets management, service-account access, API rate limits, abuse protection, and audit logging.

• App Check and any additional client-integrity controls are candidates for technical evaluation, not yet approved requirements.

# 13. Local Storage & Offline Behavior

SQLite with Drift is the approved local persistence direction. The local database supports cache and drafts; the cloud backend remains the source of truth for business state. Offline capability must not create silent or conflicting business mutations.

| **Capability**      | **Approved Behavior**                                                                                | **Open Design Detail**                                                                                               |
|---------------------|------------------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------|
| Read cache          | Previously fetched permitted data may be cached locally.                                             | Per-data-type TTL values, eviction policy, freshness indicators, and cache cleanup.                                  |
| Drafts              | User may prepare drafts locally; drafts are not automatically submitted when connectivity returns.   | Exact local draft schema, expiration/cleanup, resume/discard behavior, and local media-draft handling.               |
| Business writes     | Commands that change business state require the Backend and a valid current server state.            | Detailed API retry contract, persistence of idempotency keys across app restarts, and user-visible failure handling. |
| Conflict handling   | Do not silently overwrite server state with stale local data. Re-fetch/revalidate before submission. | Conflict presentation, draft reconciliation, stale form behavior.                                                    |
| Connectivity return | No automatic submission of pending drafts. User explicitly reviews and submits.                      | Refresh implementation, backoff, UI state, and stale-data handling details.                                          |

## 13.1 Practical Offline Principle

Offline is a limited productivity mode (read cached data and prepare drafts), not a second authoritative system. High-risk actions such as booking creation, price/appointment negotiation, cancellation, review publication, and account changes must be validated online by Flask before commit.

# 14. External Integrations & Infrastructure

| **Integration**          | **Current Direction**                                                                                             | **Status / Notes**                                                                                                                                                                |
|--------------------------|-------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Firebase Authentication  | Email/password identity; Firebase ID Token verified by Flask.                                                     | Selected direction; detailed registration, verification and synchronization flow open.                                                                                            |
| Cloud Firestore          | Primary cloud database; direct client reads only where explicitly authorized; business writes through Flask.      | Collection mapping and core query/read paths are approved in Section 18; final composite indexes, Security Rules, and transaction implementation still require verification.      |
| Firebase Cloud Messaging | Backend direct push attempt to every active device registered to recipient.                                       | Direct post-commit attempt without Queue/Outbox/Worker or scheduled retry; invalid token deactivation; outcomes stored in `notificationSendLogs/{sendLogId}` without automatic deletion. |
| Email delivery           | Provider Adapter abstraction; Brevo is the initial delivery provider for integration testing.                     | Verify sender/domain setup, deliverability, rate limits, and free-tier suitability before operational adoption.                                                                   |
| Media storage            | Supabase Storage Free selected for MVP; Backend-mediated signed URLs; Flutter compression and Backend validation. | Verify approved private-bucket settings, quotas, access controls, reliability, no-billing fit, and URL/compression behavior; runtime defaults are recorded in OPEN_DECISIONS EXT-01 (17 Dec 2026). |
| Hosting                  | Render Free primary MVP hosting candidate; PythonAnywhere Free fallback.                                          | Both are MVP candidates subject to free-tier, cold-start, outbound access, worker/scheduler, and runtime testing; not a Production hosting approval.                              |

## 14.1 No-Blaze Constraint

The current MVP constraint is Firebase Spark with no billing account and no Blaze upgrade. Cloud Functions and Firebase Storage are therefore not selected in the current design. Any future proposal that requires Blaze, paid resources, or billing-account activation must be treated as a scope/cost change and explicitly approved before adoption.

## 14.2 External Integration Principles

• Hide third-party SDKs behind adapters/interfaces where practical.

• Keep privileged credentials on the Backend only; never ship FCM server credentials or service-account secrets in Flutter.

• Do not hold database transactions open while waiting for external email or push delivery.

• Use test-mode credentials and isolated test data for integration proofs of concept.

# 15. Reliability, Performance & Operations

The SRS remains authoritative for MVP performance and non-functional acceptance targets. This section records the architectural implications and distinguishes MVP scope from production operational commitments.

## 15.1 Reliability & Failure Isolation

• Business operations commit based on authoritative server validation and required atomic persistence.

• Push is attempted directly after a successful commit on a best-effort basis; failure never rolls back the business operation.

• Technical FCM attempt outcomes are recorded separately after commit in `notificationSendLogs/{sendLogId}`. No automatic TTL or deletion period is defined; no dispatch queue/outbox or scheduled retry is used.

• Idempotency protects mutation commands against client/network retries. A central Firestore record is retained for 24 hours; replaying the same key returns the original result, while reusing it with a different payload returns Conflict. Concurrent duplicate commands are handled atomically. Exact key derivation, endpoint coverage, and client-side persistence remain implementation details.

• External services require timeout, bounded retry, error classification, and observable terminal failure. FCM notification delivery is the explicit exception: direct post-commit best-effort attempt, with no scheduled retry in MVP.

## 15.2 Performance & Capacity

Use the SRS NFR values as acceptance criteria; do not invent new numeric targets in this document. The technical validation plan must define realistic datasets, concurrent-user workload, device classes, network quality, cold/warm starts, and measured percentile latency for core flows.

| **Validation Area** | **Required Test Focus**                                                                  |
|---------------------|------------------------------------------------------------------------------------------|
| Discovery           | Provider count, category/governorate filters, rating/price ordering, query/index cost.   |
| Booking             | Concurrent offers/proposals, transactional contention, revalidation, idempotent retries. |
| Chat & listeners    | Authorized real-time listeners, participant access, read costs and lifecycle cut-off.    |
| Media               | Upload throughput, compression time, file size, secure access and cleanup.               |
| Devices & network   | Representative Android devices, low-memory conditions, weak/intermittent connectivity.   |

## 15.3 Logging, Monitoring & Support

• Define structured application logs with correlation/request IDs and no secrets or unnecessary personal data.

• Monitor API errors/latency, transaction failures, OTP delivery/verification failures, FCM send attempts/failures, invalid-token deactivation, and media upload errors.

• Define alert thresholds, incident ownership, support playbooks, and safe rollback/release procedure.

• General Backend operational logs are retained for 7 days. Notification Send Logs have no defined automatic deletion period or TTL; keep their fields minimal and monitor Firestore usage within the Firebase Spark constraint.

## 15.4 Backup & Recovery Scope

| **Environment** | **Current Position**                                                                                                                                                  |
|-----------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| MVP             | Daily Backup and RPO/RTO targets are excluded from MVP scope; no MVP acceptance dependency on paid backup tooling.                                                    |
| Production      | Production target remains daily backup (at least every 24 hours) with RPO ≤ 24 hours and RTO ≤ 24 hours. Implementation, restore test and service choice remain open. |

## 15.5 Account Deletion & Data Retention

Account deletion is outside the current MVP scope. The approved policy direction for a future implementation is anonymization while retaining necessary transaction records. Detailed treatment of booking addresses, chat messages, reviews/replies, attachments, active bookings, backups, and operational retention must be designed and approved separately.

# 16. Open Technical Decisions & Next Steps

All conceptual Domain decisions summarized in Sections 8–10 are approved for the current model. The following items are implementation/design work and must not be treated as already decided.

| **Workstream**               | **Open Decisions / Deliverables**                                                                                                                                                                                                                                                                       | **Suggested Order** |
|------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------|
| Firestore physical model     | Part 1 general DB decisions, Part 2 collection/document mapping, Part 3 field-schema decisions, and Part 4 decisions 1–8 are approved and summarized in Section 18. Remaining: complete ERD, unresolved per-field details, exact composite-index matrix, query/rules validation, and emulator fixtures. |                     |
| REST API contracts           | Endpoint inventory, methods, request/response DTOs, validation, auth middleware, error catalogue, pagination, idempotency handling, versioning.                                                                                                                                                         |                     |
| Security implementation      | Complete Firestore Rules, query-compatible access, authorization test matrix, media access policies, secrets/rate-limit controls.                                                                                                                                                                       |                     |
| Media implementation         | Implement the approved bucket, signed-URL, object-key, compression and cleanup defaults in OPEN_DECISIONS EXT-01; verify private access, metadata validation, provider behavior, and scheduler compatibility.                                                                                                                                                                                |                     |
| Identity and OTP integration | Registration sequencing is approved in Section 17.13. Remaining work: Firebase Auth ↔ UserAccount synchronization, partial-failure recovery, Brevo delivery PoC, and OTP abuse handling. Firebase Auth manages sign-in throttling; no fixed app-level threshold/delay is an MVP requirement. |                     |
| Deployment and runtime       | Render/PythonAnywhere validation, workers/schedulers, CI/CD, environment configuration, health checks, rollback.                                                                                                                                                                                        |                     |
| Testing                      | Unit, integration, API, security/rules, media, offline/conflict, notification send-failure and invalid-token handling, transaction/idempotency, E2E and 25-user load tests.                                                                                                                             |                     |
| Production recovery PoC      | Independent export/restore tooling, storage destination, quarterly restore evidence, alerts, cost and no-billing verification.                                                                                                                                                                          |                     |

## 16.1 Decisions Not to Reopen Without New Evidence

• MVP uses a Flask Modular Monolith, not Microservices.

• Firestore is the primary cloud database; SQLite + Drift is the local persistence direction.

• Firebase Spark / no billing / no Blaze is a project constraint.

• All business writes pass through Flask; only explicitly permitted client reads/listeners may use Firestore directly. Domain ownership and cross-domain invariants in this document remain the approved conceptual baseline.

# Appendix A. Decision Log

This is a consolidated snapshot of key architectural, cross-domain, and database detailed-design decisions approved through 06 December 2026. It is not a substitute for the detailed SRS requirements.

| **Area**            | **Approved Decision**                                                                                                                                                                 |
|---------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Architecture        | Flutter Android + Flask Modular Monolith + Cloud Firestore + Firebase Auth + FCM + SQLite/Drift.                                                                                      |
| No-Blaze            | Firebase Spark; no billing account; no Cloud Functions; Firebase Storage not selected.                                                                                                |
| Accounts            | Shared UserAccount with one immutable role and one matching role-specific profile.                                                                                                    |
| Provider Management | Separate ProviderService, ProviderCoverage, ProviderWorkingSchedule; at least one governorate; shared working periods across selected days.                                           |
| Discovery           | Read-only query Domain; governorate-only location filter; AND filters; rating descending default; unrated last.                                                                       |
| Booking             | Booking Aggregate owns lifecycle; no 4-hour response deadline; no negotiation deadline; accepted only after price and appointment agreement.                                          |
| Chat                | One BookingChat per BookingId; created atomically with Booking acceptance; text-only, immutable, max 1000 characters.                                                                 |
| Reviews             | One immutable review per completed booking; Review and RatingSummary update transactionally.                                                                                          |
| Notifications       | Push only; all active devices; direct best-effort post-commit attempt; outcome logged separately; no Queue/Outbox/Worker or scheduled retry; failure never rolls back business state. |
| Shared Media        | MediaAsset independent; one usage context per asset; file limits and attachment rules enforced by consuming Domains.                                                                  |
| Identity display    | Historical records display current account name and picture; no historical identity snapshot.                                                                                         |
| Idempotency         | Central Firestore Idempotency Records collection; 24-hour retention; same key with a different payload returns Conflict; concurrent duplicate commands are handled atomically.        |

## A.1 Important Cross-Domain Invariants

• Revalidate current service, coverage, schedule, and starting price before creating a booking; create snapshots only after validation.

• Validate every newly created appointment proposal against the provider schedule current at proposal time; do not retroactively alter recorded proposals or confirmed appointments.

• Booking acceptance and BookingChat creation are one transaction.

• Review publication and RatingSummary update are one transaction.

• Commit the business mutation first; then make a direct FCM send attempt and record its outcome separately. No notification Queue, Outbox, Worker, or scheduled retry is used in MVP.

• All business writes go through Flask; client Firestore reads require Security Rules.

• An unverified Firebase identity without a Backend-created UserAccount cannot access the application.

# Appendix B. Glossary

| **Term**         | **Meaning**                                                                                                                               |
|------------------|-------------------------------------------------------------------------------------------------------------------------------------------|
| Aggregate Root   | The consistency boundary responsible for protecting a set of related Domain objects and invariants.                                       |
| Value Object     | An immutable conceptual value defined by its attributes rather than identity.                                                             |
| Entity           | A Domain object with a persistent identity across its lifecycle.                                                                          |
| Read Model       | A representation optimized for querying/display and derived from owned business data.                                                     |
| IdempotencyKey   | A client-supplied unique key that makes repeated delivery of the same command return the original result without reapplying the mutation. |
| Snapshot         | A stored copy of selected values captured at a business event so later source changes do not rewrite that transaction context.            |
| Modular Monolith | One deployable application divided into modules with explicit ownership and dependency boundaries.                                        |
| MVP              | The explicitly agreed initial scope, distinct from future Production capabilities.                                                        |

# Appendix C. Source Alignment

This architecture version was updated against the latest available project references and approved design decisions. In case of conflict, scope and requirement interpretation follows the approved Baseline/SRS; architectural decisions in this document describe the accepted design response. Any intentional design addition or clarification is identified as an approved design decision, not silently presented as an existing SRS requirement.

| **Reference**                                                                             | **Role in This Document**                                                                | **Alignment Note**                                                                                                                                                                         |
|-------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| MVP Scope Baseline v1.1 (English)                                                         | Source of MVP scope and exclusions.                                                      | Used to preserve MVP boundaries, such as no admin, no payments, no Blaze, and agreed booking/media constraints.                                                                            |
| SRS v2.1 (English)                                                                        | Source of functional and non-functional requirements.                                    | Used for authentication, booking lifecycle, search, privacy, image limits, NFR and Production-only targets.                                                                                |
| Approved Domain, Cross-Domain, and database detailed-design decisions through 06 Dec 2026 | Source for conceptual model details and invariants not fully enumerated in Baseline/SRS. | Section 18 (v0.7) remains the historical Firestore detailed-design reference. Version v1.0.1 is the current reconciled status and execution-gate reference, especially Sections 21 and 22. |
| System & Architecture Design v0.4 EN/AR                                                   | Previous architecture release.                                                           | Preserved; v0.5 supersedes it for current architecture status but does not overwrite the files.                                                                                            |

## C.1 Known Reconciliations

• Provider schedule: the approved MVP model uses a set of working days and one shared set of working periods applied to all selected days; at least one governorate must remain in coverage.

• Booking response deadline: no four-hour initial response deadline is used in the current approved scope.

• BookingChat: Chat is available after acceptance and is created transactionally with Booking acceptance.

• Reviews: Review publication and RatingSummary update are atomic. Account deletion is out of MVP; future anonymization details remain open.

# 17. Approved Technical Decisions Update — v0.6

Decision cut-off: 04 December 2026. This section is authoritative over any older status in v0.5.

## Purpose and authority

This update is an authoritative supplement to the preceding v0.5 content. It records Project Owner-approved technical decisions through 04 December 2026. Where an earlier paragraph, table, or status label in v0.5 describes one of these items as open, candidate-only, or undecided, this v0.6 update supersedes that earlier status.

The update does not change the approved functional scope in MVP Scope Baseline v1.1 or SRS v2.1. It does not turn Production-only backup/recovery requirements into MVP acceptance criteria. The conceptual Domain Model remains approved; exact physical schemas, API contracts, rules, and operational procedures remain detailed-design work.

## Database & Backend Architecture

Cloud Firestore remains the primary cloud database. The approved data approach is a Hybrid Model: documents are shaped around aggregate ownership and access patterns, with embedding or references selected per data lifecycle and query needs.

Booking uses a Hybrid Aggregate Storage approach: Booking core state and stable snapshots are stored with the Booking document; repeated or historical child records (such as offers, appointment proposals, clarification records, and status history) are stored separately where their lifecycle/query needs justify it.

Firestore indexes and queries follow Query-Driven Design. Required indexes are derived from approved screens, access paths, filters, sorting, pagination, and authorization constraints; no index should be added without a corresponding query/use case.

Backend API design uses Hybrid REST: resource-oriented endpoints for ordinary resource access and explicit business-action endpoints for commands that represent domain transitions.

Idempotency records use a central Firestore collection. Retention is 24 hours. Reusing the same key with a different request payload returns a Conflict error. Concurrent duplicates are handled atomically so only one business mutation is applied; a replay of the same request returns the original result.

## Security & Authorization

The Backend obtains the authoritative application role from the Firestore UserAccount record after independently validating the Firebase ID Token.

Firestore Security Rules use a Hybrid approach: separate public/private data where appropriate, enforce ownership and booking-participant checks, and prevent Flutter from directly performing business-changing writes.

Flask applies RBAC together with resource ownership, booking-participant authorization, and domain/business-state validation. Authorization uses a central matrix as the reference standard, implemented at the relevant domain/application boundaries.

For MVP, secrets are supplied through environment variables. The design should allow migration to a managed Secret Manager for Production. Firebase Admin/service-account credentials and FCM server credentials remain Backend-only.

## Authentication & Email OTP

Email delivery uses a Provider Adapter abstraction. Brevo is the initial provider selected for integration testing; final operational adoption remains conditional on verifying sender/domain setup, deliverability, rate limits, and free-tier suitability.

OTP issuance and verification are implemented in Flask using the Firebase Admin SDK for the required Firebase account operations. OTPs are stored as a one-way HMAC/hash representation, not plaintext; the pepper is held in Backend environment variables.

Password reset is executed by the Backend through Firebase Admin SDK only after successful OTP validation. The approved OTP policy values already recorded in the Domain/SRS sections remain unchanged: six digits, five-minute expiry, 60-second resend delay, maximum five messages per hour per email and purpose, maximum five verification attempts per code, single use, and separate Email Verification and Password Reset purposes.

## Shared Media

Supabase Storage Free is the selected MVP storage candidate. It is an approved direction for implementation/testing, not a guarantee of permanent free-tier capacity or production suitability. Verify quotas, privacy controls, upload/download behavior, availability, and the no-billing constraint before release.

Flutter performs client-side image compression; Flask validates the resulting file and its association/authorization. Upload and download authorization is mediated by Flask using signed URLs. Media remains private and accessible only to authorized users under the consuming domain's rules.

Orphan media cleanup combines immediate cleanup when a reference is removed/replaced with daily scheduled cleanup as a safety net, subject to free-host scheduler verification. The existing one-context-per-MediaAsset rule and all approved MVP image counts/formats/size limits remain unchanged. Compression is approved at a 1600 px longest edge and quality 80 for JPEG/WebP, preserving PNG when transparency is needed; output quality and implementation still require validation. See `docs/agent/OPEN_DECISIONS.md` EXT-01 (17 Dec 2026).

## Notifications

FCM remains the push delivery provider. After a successful commit, the Backend directly attempts delivery to all active DeviceRegistrations belonging to the recipient. This is best-effort dispatch without a Queue, Outbox, Worker, or retry schedule. Failure never rolls back business state; technical attempt outcomes are written to `notificationSendLogs/{sendLogId}` without an automatic TTL or deletion period, and invalid/unregistered tokens are deactivated immediately.

MVP does not automatically or periodically retry failed FCM sends. The Backend records a failed attempt and immediately deactivates invalid/unregistered FCM tokens.

Android notification permission is requested after login, preceded by a contextual explanation of the benefit. After denial, the app does not automatically prompt again on every launch. Technical send-attempt logs are stored at `notificationSendLogs/{sendLogId}` with no automatic expiry or deletion period; they are not an in-app notification history. MVP has no in-app notification center or chat-message push.

## Local Persistence & Synchronization

SQLite with Drift remains the local persistence technology. The local database is encrypted using SQLCipher, with key material protected through Android Keystore.

Cache freshness uses different TTL policies by data type rather than one global TTL. Automatic refresh is triggered by connectivity restoration, app resume, and screen entry; concurrent refreshes for the same data are deduplicated.

Cached server data remains read-only offline. Drafts remain local and are never auto-submitted. When a draft is based on stale server data, the app refreshes the latest server state, presents the differences, and lets the user review before explicit submission. The server remains authoritative.

## Deployment, Testing & Operations

Render Free is the primary MVP hosting candidate; PythonAnywhere Free is the fallback. Render's cold-start behavior and both providers' runtime, outbound connectivity, background-job, and free-tier constraints must be tested before release. This is not a Production hosting approval.

Monitoring combines structured application logs, health checks, and Sentry Free for error tracking, subject to free-tier verification. The performance test workload targets up to 25 concurrent users across representative Discovery, Booking, Negotiation, and Chat workflows.

General Backend operational logs are retained for 7 days. Notification Send Logs have no defined automatic expiry or deletion period; their fields remain minimal and Firestore usage must be monitored within Firebase Spark. The MVP has no mandatory monthly availability SLO; existing SRS performance acceptance targets remain authoritative.

## Production Backup & Recovery (Production only)

Backup/recovery decisions apply to Production only and are not MVP delivery or acceptance requirements. The selected strategy is a scheduled export to storage independent from the primary database, at least once every 24 hours, with 30-day retention.

Restore testing is scheduled quarterly (every three months). Automated monitoring/alerts must detect failed, missed, or incomplete backups. Production recovery targets remain RPO ≤ 24 hours and RTO ≤ 24 hours.

No Firebase Blaze upgrade, Firebase billing account, or paid Firebase dependency is permitted by this decision. The exact export/restore tool and storage provider remain subject to a proof of concept for data completeness, restore reliability, cost, and the no-billing constraint.

## Remaining detailed technical design and implementation work

The architecture decision-planning phase and conceptual Domain Design are complete. The remaining work is detailed technical design and implementation specification; it does not reopen approved architecture or functional behavior.

## 17.10 Approved Decision Register

| **Area**             | **Approved decision**                                                                                                                                                                                                                                                                                                      | **Status / qualification**                                              |
|----------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------------------|
| Database & Backend   | Hybrid Firestore model; Hybrid Booking aggregate; Query-Driven indexes; Hybrid REST; central Idempotency Records with 24-hour retention, payload-mismatch Conflict, and atomic duplicate handling; plus approved collection/document mapping, key relationships, field conventions, and read/query patterns in Section 18. | Approved                                                                |
| Security             | Role from Firestore UserAccount; hybrid Firestore Rules; Flask RBAC + ownership/participant/business checks; central authorization matrix reference; MVP secrets in environment variables with Production Secret Manager migration path.                                                                                   | Approved                                                                |
| Authentication / OTP | Provider Adapter; Brevo initial integration candidate; custom Flask OTP with Firebase Admin SDK; HMAC/hash storage and Backend pepper; password reset through Backend Admin SDK after OTP validation.                                                                                                                      | Approved direction; provider PoC required                               |
| Shared Media         | Supabase Storage Free; Flutter compression + Backend validation; Backend-mediated signed URLs; immediate + scheduled orphan cleanup.                                                                                                                                                                                       | Approved MVP direction; limits/PoC validation required                  |
| Notifications        | Direct FCM attempt after commit without Queue/Outbox/Worker or scheduled retry; immediately deactivate invalid FCM tokens; request Android permission after login with contextual explanation and no automatic re-prompt after denial; log outcomes in `notificationSendLogs/{sendLogId}` without automatic deletion. | Approved — physical delivery and Android behavior still require testing |
| Local Persistence    | SQLCipher + Android Keystore; TTL by data type; refresh on connectivity/app resume/screen entry with deduplication; stale draft review against latest server data before submit.                                                                                                                                           | Approved                                                                |
| Deployment & Ops     | Render Free primary candidate; PythonAnywhere Free fallback; structured logs + health checks + Sentry Free; 25 concurrent-user performance workload; general backend logs 7 days.                                                                                                                                          | Approved; free-tier testing required                                    |
| Production Backup    | Independent scheduled export every 24h; 30-day retention; quarterly restore tests; automated failure/missed-backup alerts; Production RPO/RTO ≤24h.                                                                                                                                                                        | Approved for Production only; no Firebase billing/Blaze                 |

## 17.11 Remaining Detailed Design Work

| **Workstream**               | **Required output**                                                                                                                                                                                                                                             |
|------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Firestore physical model     | Complete the remaining ERD and relationship edge cases; finalize unresolved field-level schema details; produce and verify the composite-index matrix against all approved queries and Security Rules; add emulator fixtures and transaction/concurrency tests. |
| REST API contracts           | Specify endpoint inventory, methods, request/response DTOs, validation, authentication middleware, error catalogue, pagination, idempotency header/key handling, and versioning.                                                                                |
| Security implementation      | Write and test the complete Firestore Security Rules, query-compatible access constraints, media policies, field-level exposure, rate limits, and authorization test matrix.                                                                                    |
| Media implementation         | Implement the Supabase runtime defaults recorded in OPEN_DECISIONS EXT-01; verify private access, signed URL lifecycle, upload metadata validation, approved compression parameters, and cleanup-job compatibility with free hosting.                                                                          |
| Identity and OTP integration | Complete Firebase Auth ↔ UserAccount synchronization, partial-failure recovery, Brevo sender verification and delivery PoC, and OTP abuse controls. Sign-in remains a Firebase Auth client-SDK flow with provider-managed protections. Registration sequencing is approved in Section 17.13. |
| Deployment and runtime       | Validate Render/PythonAnywhere free-tier limits, cold starts, outbound access, worker/scheduler strategy, deployment pipeline, environment configuration, secrets rotation, health checks, and rollback.                                                        |
| Testing                      | Create unit, integration, API, Firestore Rules, security, media, offline/conflict, notification send-failure/invalid-token, transaction/idempotency and end-to-end test plans; execute the 25-concurrent-user workload.                                         |
| Production recovery PoC      | Select and validate the independent export destination/tool, restore procedure, quarterly restore evidence, monitoring/alerting, and cost/no-billing compliance.                                                                                                |

## 17.12 Planning Completion Status

| **Layer**                      | **Status**                             |
|--------------------------------|----------------------------------------|
| Architecture decision planning | Complete                               |
| Conceptual Domain Design       | Complete                               |
| Detailed Technical Design      | Remaining                              |
| Implementation                 | Not started / separate execution phase |

MVP boundary reminder: no in-app payments, no Firebase Blaze or billing account, no Admin role, and no Production backup/recovery acceptance requirement. Any change requires explicit scope/cost approval and alignment with the Baseline/SRS.

## 17.13 Approved Authentication Registration Sequence — 12 December 2026

Decision source: Technical Lead review on BE-AUTH-01 PR #7, approved by Fahd74 on 12 December 2026. This decision resolves the registration-sequencing implementation detail without changing SRS v2.1's requirement that email OTP is mandatory and unverified users cannot access the app.

- Email OTP is required for both Customer and Provider registration.
- Firebase Authentication may create the email/password identity before OTP so the client can present its Firebase ID Token to Flask. This Firebase identity is not a UserAccount and has no application access without a Backend-created account.
- Flask verifies the submitted email OTP before creating `userAccounts/{accountId}`, `firebaseUidMappings/{firebaseUid}`, and exactly one matching `customerProfiles/{accountId}` or `providerProfiles/{accountId}` record. These Firestore writes are atomic; a newly created account is active because the OTP has already succeeded.
- The Backend marks the Firebase identity email-verified only after successful custom OTP verification. It never accepts phone OTP; the optional phone number is stored only as contact data.
- Registration fields are kept in transient in-memory client state and submitted to Flask with the OTP; do not persist a pre-verification registration draft to disk or Firestore. Clear the fields on OTP expiry, cancellation, or successful registration. Do not send or persist a password/confirmation outside Firebase Authentication, and do not create a pre-verification application-account draft in Firestore.
- OTP reservation, Firebase Admin update, Firestore account creation, challenge consumption, and idempotency completion span separate operations. Use the same Idempotency-Key and action-bound challenge reservation for safe retries; do not claim cross-service atomicity. No UserAccount/profile is created when OTP verification fails.

# 18. Database Detailed Design Update — v0.7

Decision cut-off: 06 December 2026. This section is the latest authoritative database-design supplement and supersedes older statements in this document wherever they describe an approved item below as undecided or open.

This update does not change the functional scope in MVP Scope Baseline v1.1 or SRS v2.1. The Database Detailed Design work completed so far is: Part 1 (general database decisions), Part 2 (Firestore collection/document mapping), Part 3 (detailed field-schema decisions), and the first eight decisions in Part 4 (database architecture and ERD). Part 4 is not yet declared fully complete; remaining ERD, index, query/rules validation, and implementation details are listed in Section 18.8.

## 18.1 Approved Database Decision Summary

| **Decision group**                                | **Approved direction**                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
|---------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Part 1 — General database decisions (10)          | Versioned static JSON reference data; internal Account ID with Firebase UID mapping; separate root collections for role profiles and Provider Management entities; Booking child subcollections; Chat messages subcollection; one Discovery projection per Provider/governorate; deterministic IDs for unique records and random IDs for repeated records; String IDs, embedded Value Objects, UTC Firestore Timestamps, integer piastres and fixed enum strings; atomic source/projection updates; cursor pagination and indexes maintained as code in firestore.indexes.json. |
| Part 2 — Collection/document mapping (6)          | Booking core and stable snapshots in the Booking document with repeated/history records in subcollections; request/service/address snapshots but no historical identity snapshots; no repeated bookingId in child documents unless a demonstrated Collection Group query requires it; card-only Discovery projection; separate Reviews-owned ProviderRatingSummary; independent MediaAsset documents.                                                                                                                                                                           |
| Part 3 — Field-schema decisions (5)               | Mixed optional-field policy; weekly schedule as workingDays plus one shared workingPeriods array; separate PriceOffer documents preserving every offer and the initial Customer offer; separate AppointmentProposal documents for initial appointment and rescheduling; statusHistory subcollection plus embedded CancellationDetails Value Object.                                                                                                                                                                                                                             |
| Part 4 — Database Architecture & ERD (8 approved) | Direct booking queries for lists; latestActivityAt includes Chat messages; Flutter reads Discovery projection while Flask owns writes; Flask Batch API hydrates counterpart display data; stable cursor tie-breaker uses primary sort field plus Document ID; Backend validates referential integrity; Review document ID equals Booking ID; role-profile document ID equals Account ID.                                                                                                                                                                                        |

## 18.2 Firestore Collection & Document Map

The following is the approved logical mapping. Where an exact physical name or ID policy was not explicitly approved, the row is marked for confirmation rather than treated as a new decision.

| **Logical collection/document path**                   | **Model**                       | **ID / mapping**                         | **Notes**                                                                                                                                |
|--------------------------------------------------------|---------------------------------|------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------|
| userAccounts/{accountId}                               | UserAccount                     | Internal Account ID                      | Shared identity/account data, immutable role, Firebase UID, account state, and timestamps.                                               |
| firebaseUidMappings/{firebaseUid}                      | Firebase UID mapping            | Firebase UID as document ID              | Maps Firebase identity to internal accountId; mapping creation and consistency are Backend-controlled.                                   |
| customerProfiles/{accountId}                           | CustomerProfile                 | Same ID as UserAccount                   | Exists only for Customer accounts; default address is an embedded Value Object and may be null after deletion.                           |
| providerProfiles/{accountId}                           | ProviderProfile                 | Same ID as UserAccount                   | Exists only for Provider accounts; contains optional bio and yearsOfExperience.                                                          |
| providerServices/{providerServiceId}                   | ProviderService                 | Separate root document                   | One active service per Provider in MVP; Backend enforces the one-service-per-provider invariant.                                         |
| providerCoverages/{coverageId}                         | ProviderCoverage                | Deterministic Provider + governorate key | One document per Provider/governorate pair; duplicate pairs are prohibited.                                                              |
| providerWorkingSchedules/{providerAccountId}           | ProviderWorkingSchedule         | Provider Account ID                      | One schedule per Provider; workingDays plus shared workingPeriods Value Objects.                                                         |
| providerDiscoveryEntries/{providerId}\_{governorateId} | Discovery projection            | Deterministic composite ID               | One card-only entry per Provider/governorate; maximum 27 entries per Provider.                                                           |
| bookings/{bookingId}                                   | Booking Aggregate Root          | Random booking ID                        | Core lifecycle data, participant Account IDs, current appointment/price, stable snapshots, latestActivityAt, and embedded Value Objects. |
| bookings/{bookingId}/priceOffers/{offerId}             | PriceOffer                      | Random child ID                          | One document per historical offer; initial Customer offer is the first PriceOffer.                                                       |
| bookings/{bookingId}/appointmentProposals/{proposalId} | AppointmentProposal             | Random child ID                          | One document per initial or reschedule proposal; one pending proposal at a time.                                                         |
| bookings/{bookingId}/clarificationRequests/{requestId} | ClarificationRequest            | Random child ID                          | One open clarification at a time; Customer response is embedded as a Value Object.                                                       |
| bookings/{bookingId}/statusHistory/{historyId}         | BookingStatusHistory            | Random child ID                          | Records lifecycle status transitions only; does not duplicate every negotiation event.                                                   |
| bookingChats/{bookingId}                               | BookingChat Aggregate Root      | Booking ID                               | One chat per Booking; created atomically with Booking acceptance.                                                                        |
| bookingChats/{bookingId}/messages/{messageId}          | ChatMessage                     | Random child ID                          | Immutable text message; message creation and Booking.latestActivityAt update are atomic.                                                 |
| reviews/{bookingId}                                    | Review                          | Booking ID                               | Zero or one Review per eligible completed Booking; bookingId is implicit in the document ID.                                             |
| providerRatingSummaries/{providerId}                   | ProviderRatingSummary           | Provider Account ID                      | Reviews-owned summary: ratingSum, reviewCount, averageRating, updatedAt.                                                                 |
| mediaAssets/{mediaAssetId}                             | MediaAsset                      | Independent asset ID                     | Stores metadata and storage path; signed URLs are generated by Backend, not stored as permanent asset URLs.                              |
| idempotencyRecords/{recordId}                          | Idempotency Record              | Central Firestore collection             | 24-hour retention; exact record fields/key derivation belong to the API/idempotency specification.                                       |
| deviceRegistrations/{deviceId}                         | DeviceRegistration              | Random UUID v4 generated and persisted once per app installation; used by the existing `/devices/{deviceId}` endpoints | One record per installation; account association is server-authorized; logout deactivates the current installation. |
| notificationSendLogs/{sendLogId}                       | Technical delivery record       | Random send-log ID                       | Attempted/Sent/Failed technical records; no automatic expiry or deletion period; not a Domain notification-history entity. |
| OtpChallenge storage                                   | Authentication technical record | Physical collection/path to confirm      | Separate challenge per purpose; persist only HMAC/hash representation and policy metadata, never plaintext OTP.                          |
| Versioned JSON assets (not Firestore)                  | Static reference data           | Shared canonical version                 | Ten Service Categories and 27 Governorates are maintained as versioned JSON shared by Flutter and Flask.                                 |

## 18.3 Approved Relationships & Identifier Rules

| **Relationship**                     | **Approved cardinality / rule**                                                                                                                                                   |
|--------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| UserAccount → role profile           | One-to-one; profile document ID equals accountId. Exactly one matching profile exists for the immutable role.                                                                     |
| Firebase UID → internal Account      | One-to-one mapping through firebaseUidMappings; internal account ID is not the Firebase UID.                                                                                      |
| Provider → service                   | Exactly one active ProviderService per Provider in MVP; Backend enforces uniqueness and atomic replacement.                                                                       |
| Provider → coverage                  | One ProviderCoverage per Provider/governorate pair; deterministic composite ID prevents duplicate pairs.                                                                          |
| Provider → schedule                  | One ProviderWorkingSchedule per Provider; deterministic providerAccountId key.                                                                                                    |
| Provider → Discovery projection      | One projection document per covered governorate; at most 27 per Provider. Projection is read-only to Flutter.                                                                     |
| Booking → participants and snapshots | Each Booking references one Customer and one Provider by String Account IDs and holds service/request/address snapshots; it does not snapshot party names/photos.                 |
| Booking → child records              | One-to-many PriceOffer, AppointmentProposal, ClarificationRequest, and BookingStatusHistory documents under the Booking path. Child documents do not repeat bookingId by default. |
| Booking ↔ BookingChat                | One-to-one; BookingChat document ID equals bookingId. Messages are one-to-many under the chat.                                                                                    |
| Booking ↔ Review                     | Zero-to-one; Review document ID equals bookingId, so a second Review for the same Booking cannot be created under another ID.                                                     |
| Provider ↔ Rating Summary            | One ProviderRatingSummary per Provider; calculated from published Reviews and consumed by Discovery.                                                                              |
| MediaAsset ↔ business use            | MediaAsset is independent but has one owner and one usage context; consuming Domain enforces eligibility, count, edit-lock, and retention rules.                                  |

## 18.4 Approved Query & Read-Model Patterns

| **Use case**                    | **Approved query/read behavior**                                                                                                                                                                                                                                                |
|---------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Customer Active Bookings        | Flutter queries bookings directly; filter by customerAccountId and active statuses; order by latestActivityAt descending, then Document ID.                                                                                                                                     |
| Provider Booking Requests       | Flutter queries bookings directly; filter by providerAccountId and Pending/Clarification; order by latestActivityAt descending, then Document ID.                                                                                                                               |
| Provider Schedule               | Direct Booking query constrained by providerAccountId and Accepted/On The Way/In Progress; sort by confirmed appointment as required by the selected day/month view.                                                                                                            |
| Booking History                 | Direct Booking query constrained by participant Account ID and terminal statuses (Completed/Cancelled/Rejected); sort by most recent service appointment; optional status filter.                                                                                               |
| Provider Discovery              | Flutter reads providerDiscoveryEntries directly. Filter by governorate and serviceCategoryId; optional name prefix uses nameSearchPrefixes; sort by averageRating or startingPricePiastres.                                                                                     |
| Discovery projection contents   | Card-only fields: providerId, governorateId, serviceCategoryId, providerName, nameSearchPrefixes, profilePictureMediaAssetId, startingPricePiastres, averageRating, reviewCount, hasReviews, updatedAt. No bio, experience, or schedule details.                                |
| Booking party display hydration | After reading Booking documents, Flutter sends Booking IDs (not arbitrary Account IDs) to a Flask Batch API. Flask authenticates the caller, verifies participation in every Booking, and returns only the counterpart current display-safe name and profile picture reference. |
| Chat activity ordering          | A Chat message creation also updates bookings/{bookingId}.latestActivityAt in the same Firestore transaction. This affects list ordering; it does not create a chat-message Push Notification.                                                                                  |
| Stable cursor pagination        | Every paged query orders by its primary sort field plus Document ID as a unique deterministic tie-breaker. Use document-snapshot cursors/startAfterDocument where applicable; do not use offsets or load-all pagination.                                                        |

## 18.5 Field, Value, and Snapshot Conventions

| **Concern**                | **Approved convention**                                                                                                                                                                                                              |
|----------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Identifiers and references | Store relation identifiers as String IDs rather than Firestore DocumentReference values. Use deterministic IDs for unique one-to-one records and random IDs for repeated history records.                                            |
| Value Objects              | Embed bounded Value Objects as Maps inside their owning document when they do not need independent identity or queries (for example address snapshots, request details, cancellation details, and Customer clarification response).  |
| Time                       | Store dates/times as Firestore Timestamp values normalized to UTC; convert to local presentation time in the client.                                                                                                                 |
| Money                      | Store EGP amounts as integer piastres; for example EGP 300 = 30,000 piastres. Do not store money as floating-point values.                                                                                                           |
| Enums and states           | Use fixed string values for domain enums/statuses; validate permitted transitions in Flask. Repriced/Rescheduled remain events/operations, not Booking statuses.                                                                     |
| Optional fields            | Use the approved mixed policy: omit ordinary absent optional values; use null when explicit removal has distinct meaning (for example a deleted CustomerDefaultAddress); do not use null for clear defaults such as reviewCount = 0. |
| Snapshots                  | Booking retains request, ProviderService, starting-price, and service-address snapshots needed to preserve booking-time context. Party names/photos are not snapshotted; current display data is resolved under privacy rules.       |
| Static reference data      | Maintain a single canonical versioned JSON source for Service Categories and Governorates, shared by Flutter and Flask build/runtime processes to avoid divergent duplicated constants.                                              |
| Provider schedule          | ProviderWorkingSchedule stores workingDays and one shared workingPeriods array; the same periods apply to each selected day. Periods use minute precision, start before end, do not overlap, and do not cross midnight.              |

## 18.6 Integrity, Authorization, and Transaction Boundaries

Firestore does not provide relational foreign-key enforcement. Therefore, all business-changing writes remain behind Flask, and the Backend performs referential-integrity validation as part of each relevant command. Validation means more than checking that an ID exists: it also verifies the target record type/role, ownership, relationship to the current resource, participant access, current lifecycle state, and the relevant business preconditions.

Examples: a ProviderService referenced by a Booking must belong to the selected Provider; a Booking operation must be initiated by its Customer or Provider participant as permitted for that operation; a Provider profile ID must match the UserAccount ID and role; and Review publication must be tied to the same eligible completed Booking. Race-sensitive reads and writes must be included in the appropriate Firestore transaction.

Firestore Security Rules remain an independent enforcement layer for Flutter direct reads. Every exposed query must include the participant/ownership constraints that Rules can prove. Nested Booking and Chat subcollections require explicit rule coverage; permissions on a parent document must not be assumed to secure every child path automatically. Flutter does not perform business-changing writes directly.

| **Atomic unit**                              | **Required consistency rule**                                                                                                                                                                 |
|----------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Booking acceptance + Chat creation           | Create BookingChat/{bookingId} in the same transaction that moves Booking to Accepted; both succeed or fail together.                                                                         |
| Chat message + activity ordering             | Create the message and update Booking.latestActivityAt in one transaction.                                                                                                                    |
| Review + Rating Summary + Discovery          | Publish the Review, update ProviderRatingSummary, and update affected Discovery projection entries in the same transaction; idempotency prevents duplicate rating aggregation.                |
| Source data + Discovery projection           | Update the owning Provider/Review source and affected providerDiscoveryEntries in the same Firestore transaction. Projection fan-out is bounded by up to 27 governorate entries per Provider. |
| Business mutation + post-commit Push attempt | Commit the business mutation first; then directly attempt FCM and record the outcome separately. No notification Queue/Outbox/Worker or scheduled retry.                                      |
| Idempotent command                           | The idempotency record and business mutation must be coordinated atomically so concurrent duplicates cannot apply the command twice.                                                          |

External side effects (FCM/email delivery, storage upload, and signed-URL interactions) must not run as irreversible work inside a Firestore transaction. Commit the required business state first. After commit, the Backend directly attempts FCM delivery and records the outcome separately; MVP has no notification Queue/Outbox/Worker or scheduled retry. Transaction callbacks must remain safe to retry.

## 18.7 Privacy and Display-Data Boundaries

| **Data / boundary**     | **Approved rule**                                                                                                                                                                  |
|-------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Provider identity       | Provider name and profile picture may appear in Discovery/provider details as approved.                                                                                            |
| Customer identity       | Customer name and picture are exposed only to the Provider who participates in the relevant Booking.                                                                               |
| Batch API input         | Flutter submits Booking IDs only; Flask does not accept arbitrary Account IDs for unconstrained identity lookup.                                                                   |
| Batch API authorization | Flask validates the Firebase ID Token, resolves the caller account/role, and checks that the caller is a participant in every requested Booking.                                   |
| Returned fields         | Return only counterpart display-safe fields (current name and profile-picture MediaAsset reference or appropriate short-lived access URL); do not return private email/phone data. |
| Booking content         | Booking address, problem details, images, Chat, and other private booking content remain limited to authorized Booking participants.                                               |

## 18.8 Remaining Database Design and Implementation Work

| **Workstream**                    | **Remaining output / acceptance evidence**                                                                                                                                                                       |
|-----------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Complete Part 4 / ERD             | Finish remaining ERD relationships, cardinality edge cases, exact collection-group requirements (if any), and final mapping review. Do not reopen the eight approved decisions without new evidence.             |
| Exact field catalogue             | Complete field-by-field definitions for every document: types, required/optional/null behavior, validation limits, allowed enum values, and timestamps. Preserve the approved field conventions in Section 18.5. |
| Query and composite indexes       | Produce the full query matrix and firestore.indexes.json; verify all list/discovery/history queries, cursor orders, no-review sorting, and Firestore Security Rules compatibility.                               |
| Rules and emulator verification   | Implement and test read permissions for each root and nested collection; test participant/ownership queries and prevent unauthorized cross-account reads.                                                        |
| Transaction and concurrency tests | Test Booking acceptance + Chat, message/latestActivityAt, Review/RatingSummary/Discovery, Provider projection updates, notification persistence, and concurrent idempotent commands.                             |
| Operational proof of concept      | Verify Supabase Storage Free quotas/privacy/no-billing fit, the approved compression and signed-URL behavior, and cleanup scheduler feasibility; retain Render/PythonAnywhere and Brevo free-tier testing tasks already listed.                            |

Status summary: Architecture Decision Planning — Complete; Conceptual Domain Design — Complete; Cross-Domain Integration Closure — Complete; Database Detailed Design — Parts 1–3 complete and Part 4 in progress (first eight decisions approved); API, Security Rules, operational implementation, and testing specifications remain separate detailed-design work.

MVP boundary reminder: no in-app payments, no Firebase Blaze or billing account, no Admin role, and no Production backup/recovery acceptance requirement. Supabase Storage Free, Render Free, PythonAnywhere Free, and Brevo remain subject to the stated free-tier and technical verification; no billing-dependent path is introduced.

# 19. Backend API Detailed Design Update — v0.8

Decision date: 07 December 2026. This section records the five API design choices explicitly approved by the user and an initial inventory/contracts baseline. It does not supersede the Baseline or SRS and does not change approved business behavior.

## 19.1 Approved API Design Decisions

| **Decision**            | **Approved choice**                                                                                                                                                                                                                                                                                 |
|-------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| API versioning          | All application endpoints use the \`/api/v1\` prefix. Versioning in the URL is explicit and easy to test/document.                                                                                                                                                                                  |
| Response envelope       | Successful responses use a consistent JSON envelope: \`data\`, optional \`pagination\`, and \`meta.requestId\`. Errors use \`error.code\`, \`error.message\`, optional \`error.details\`, and \`meta.requestId\`.                                                                                   |
| Pagination              | List endpoints use opaque cursors. The client returns \`nextCursor\` unchanged; Firestore cursor fields and document IDs are not exposed as API contract.                                                                                                                                           |
| Idempotency             | Business-changing commands that require replay protection receive \`Idempotency-Key\` as an HTTP header. Retention is 24 hours; same key + same payload replays the original result; same key + different payload returns 409 Conflict. Concurrent duplicate processing must be atomic.             |
| Booking concurrency     | Booking Aggregate mutations include \`expectedVersion\`. Booking stores integer \`version\`, initialized to 1 and incremented on each successful relevant aggregate mutation. The version comparison and write occur in one Firestore transaction. A mismatch returns 409 \`VERSION_CONFLICT\`.     |
| Authentication          | Protected endpoints require \`Authorization: Bearer \<Firebase ID Token\>\`. Flask verifies the token, loads trusted UserAccount role/status, then checks role, ownership/participation, and business-state authorization. Firebase Auth sign-in/token refresh remains in the Flutter Firebase SDK. |
| HTTP status conventions | Use standard status codes including 200, 201, 202, 204, 400, 401, 403, 404, 409, 422, 429, 500, and 503 according to the documented condition.                                                                                                                                                      |

## 19.2 Shared HTTP Contract

Base path: \`/api/v1\`. Protected requests send \`Authorization: Bearer \<Firebase_ID_Token\>\`. Commands protected against duplicate execution send \`Idempotency-Key: \<UUID\>\`. \`Content-Type: application/json\` is used for JSON bodies. \`X-Request-ID\` is a correlation identifier; the Backend generates one when absent.

Success response (illustrative):

{  
"data": { "id": "resource_id" },  
"meta": { "requestId": "request_id" }  
}

Paginated response (illustrative):

{  
"data": \[\],  
"pagination": { "nextCursor": "opaque_value_or_null", "hasMore": true },  
"meta": { "requestId": "request_id" }  
}

Error response (illustrative):

{  
"error": { "code": "VALIDATION_ERROR", "message": "User-facing message", "details": { "fieldErrors": {} } },  
"meta": { "requestId": "request_id" }  
}

\`error.code\` is a stable machine-readable English code; \`error.message\` is user-facing and may be Arabic; \`details\` is optional and structured. Initial HTTP status conventions: 200, 201, 202, 204, 400, 401, 403, 404, 409, 422, 429, 500, and 503.

## 19.3 Endpoint Inventory (Initial)

All paths below are relative to \`/api/v1\`. Access labels are shorthand; every protected endpoint still requires resource-level authorization and business-state validation.

| **Module**                | **Method** | **Path**                                                         | **Purpose**                                         | **Access**                       |
|---------------------------|------------|------------------------------------------------------------------|-----------------------------------------------------|----------------------------------|
| Authentication & Accounts | POST       | /auth/registration-otp                                           | Request email verification OTP                      | Public                           |
| Authentication & Accounts | POST       | /auth/register                                                   | Verify OTP and create account/profile               | Public                           |
| Authentication & Accounts | POST       | /auth/password-reset-otp                                         | Request password-reset OTP                          | Public                           |
| Authentication & Accounts | POST       | /auth/password-reset                                             | Verify OTP and set new password                     | Public                           |
| Authentication & Accounts | GET        | /accounts/me                                                     | Read current account                                | Authenticated                    |
| Authentication & Accounts | PATCH      | /accounts/me                                                     | Update permitted shared account fields              | Authenticated                    |
| Authentication & Accounts | GET        | /accounts/me/profile                                             | Read role-specific profile                          | Authenticated                    |
| Authentication & Accounts | PATCH      | /accounts/me/profile                                             | Update role-specific profile                        | Authenticated                    |
| Provider Management       | GET        | /provider-services/me                                            | Read provider service                               | Provider                         |
| Provider Management       | PUT        | /provider-services/me                                            | Create/replace provider service representation      | Provider                         |
| Provider Management       | GET        | /provider-coverage/me                                            | Read covered governorates                           | Provider                         |
| Provider Management       | PUT        | /provider-coverage/me                                            | Replace covered governorates                        | Provider                         |
| Provider Management       | GET        | /provider-schedule/me                                            | Read working schedule                               | Provider                         |
| Provider Management       | PUT        | /provider-schedule/me                                            | Create/replace working schedule                     | Provider                         |
| Discovery                 | GET        | /discovery/providers                                             | Search/filter/sort providers with cursor pagination | Authenticated                    |
| Discovery                 | GET        | /discovery/providers/{providerId}                                | Read provider details                               | Authenticated                    |
| Discovery                 | GET        | /discovery/service-categories                                    | Read fixed service categories                       | Authenticated                    |
| Discovery                 | GET        | /discovery/governorates                                          | Read governorates                                   | Authenticated                    |
| Booking                   | POST       | /bookings                                                        | Create booking request                              | Customer                         |
| Booking                   | GET        | /bookings/{bookingId}                                            | Read booking details                                | Participant                      |
| Booking                   | PATCH      | /bookings/{bookingId}/request                                    | Edit request before first provider response         | Customer                         |
| Booking                   | GET        | /bookings/me/active                                              | Read current active bookings                        | Authenticated                    |
| Booking                   | GET        | /bookings/me/history                                             | Read booking history                                | Authenticated                    |
| Booking                   | GET        | /bookings/me/schedule                                            | Read provider booking schedule                      | Provider                         |
| Booking                   | POST       | /bookings/{bookingId}/reject                                     | Reject booking request                              | Provider                         |
| Booking                   | POST       | /bookings/{bookingId}/cancel                                     | Cancel booking when permitted                       | Participant                      |
| Booking                   | POST       | /bookings/{bookingId}/status-transitions                         | Update service execution status                     | Provider                         |
| Price Negotiation         | GET        | /bookings/{bookingId}/offers                                     | Read offer history                                  | Participant                      |
| Price Negotiation         | POST       | /bookings/{bookingId}/offers                                     | Create price offer/counteroffer                     | Participant, state-dependent     |
| Price Negotiation         | POST       | /bookings/{bookingId}/offers/{offerId}/accept                    | Accept a specific offer                             | Other participant                |
| Price Negotiation         | POST       | /bookings/{bookingId}/offers/{offerId}/reject                    | Reject a specific offer                             | Other participant                |
| Clarification             | GET        | /bookings/{bookingId}/clarifications                             | Read clarification history                          | Participant                      |
| Clarification             | POST       | /bookings/{bookingId}/clarifications                             | Request clarification                               | Provider                         |
| Clarification             | POST       | /bookings/{bookingId}/clarifications/{clarificationId}/response  | Submit customer clarification response              | Customer                         |
| Appointment Proposals     | GET        | /bookings/{bookingId}/appointment-proposals                      | Read appointment proposal history                   | Participant                      |
| Appointment Proposals     | POST       | /bookings/{bookingId}/appointment-proposals                      | Create appointment proposal/reschedule              | Participant, state-dependent     |
| Appointment Proposals     | POST       | /bookings/{bookingId}/appointment-proposals/{proposalId}/accept  | Accept a specific proposal                          | Other participant                |
| Appointment Proposals     | POST       | /bookings/{bookingId}/appointment-proposals/{proposalId}/decline | Decline a specific proposal                         | Other participant                |
| Chat                      | GET        | /bookings/{bookingId}/chat/messages                              | Read chat messages with cursor pagination           | Participant, after acceptance    |
| Chat                      | POST       | /bookings/{bookingId}/chat/messages                              | Send text message                                   | Participant, chat writable       |
| Reviews                   | GET        | /providers/{providerId}/reviews                                  | Read published provider reviews                     | Authenticated                    |
| Reviews                   | POST       | /bookings/{bookingId}/review                                     | Publish eligible booking review                     | Customer                         |
| Reviews                   | POST       | /reviews/{reviewId}/reply                                        | Publish provider reply                              | Provider                         |
| Shared Media              | POST       | /media/upload-sessions                                           | Create authorized signed upload session             | Authenticated                    |
| Shared Media              | POST       | /media/{mediaAssetId}/complete                                   | Confirm upload and validate asset                   | Authenticated                    |
| Shared Media              | GET        | /media/{mediaAssetId}/download-url                               | Issue authorized signed download URL                | Authenticated                    |
| Shared Media              | DELETE     | /media/{mediaAssetId}                                            | Delete eligible unused/unreferenced asset           | Authenticated, ownership checked |
| Device Registration       | PUT        | /devices/{deviceId}                                              | Register/reactivate device and FCM token            | Authenticated                    |
| Device Registration       | DELETE     | /devices/{deviceId}                                              | Deactivate device registration on logout            | Authenticated                    |

## 19.4 Command Contract Rules

- Every Booking Aggregate mutation listed in the approved design carries \`expectedVersion\`, except initial Booking creation. Initial Booking is created with \`version = 1\`.

- A successful Booking Aggregate mutation increments \`version\` exactly once for that command. Validation and persistence occur in the same Firestore transaction.

- A version mismatch returns HTTP 409 with \`error.code = VERSION_CONFLICT\`; the response may include expected/current versions. The client refreshes authoritative state before retrying as a new user action.

- Idempotency lookup/replay must occur before re-evaluating a now-stale expectedVersion for a duplicate request. Same key and same canonical payload returns the original outcome; same key and different payload returns 409.

- Booking versioning does not apply to independent Chat or Review aggregates. Their own write consistency/idempotency rules apply.

- All business-changing writes go through Flask. Direct Flutter Firestore access remains limited to approved reads/listeners protected by Security Rules.

- Firebase Auth sign-in and token refresh remain client SDK operations. OTP issuance/verification and password reset are Backend operations using the approved custom OTP + Firebase Admin approach.

- Media upload bytes travel directly from Flutter to Supabase Storage using a Backend-issued signed URL; Backend authorizes the session, validates completion, and controls signed downloads.

## 19.5 Initial Request/Response Contract Examples

**Create Booking — \`POST /bookings\`**

Headers: \`Authorization\`, \`Idempotency-Key\`. Body contains \`providerServiceId\`, problem description, optional allowed \`mediaAssetIds\`, booking-address snapshot, initial price offer in integer piastres, and requested appointment. Response returns \`bookingId\`, \`status\`, \`version: 1\`, and timestamps. Backend revalidates current service, coverage, schedule, and starting-price rules before saving snapshots.

**Mutate Booking — e.g. \`POST /bookings/{id}/offers\`**

Body includes \`expectedVersion\`, offer amount in integer piastres, and optional note. Response returns the created offer identifier/status and the resulting Booking version. Role, state, minimum price, and offer ownership rules are validated server-side.

**Cursor list — e.g. \`GET /discovery/providers\`**

Query parameters include required \`governorateId\`, optional \`serviceCategoryId\` and \`name\`, \`sortBy\` (\`rating\` or \`startingPrice\`), optional opaque \`cursor\`, and bounded \`limit\`. Response returns \`data\` and \`pagination.nextCursor/hasMore\`.

**Chat message — \`POST /bookings/{id}/chat/messages\`**

Body contains text only (maximum 1000 characters). No edit/delete/attachment endpoints are included. Chat availability and writability follow the approved Booking lifecycle rules.

**Media upload — \`POST /media/upload-sessions\`**

Body declares intended purpose, content type, and claimed size. Backend issues a short-lived signed upload URL and MediaAsset identifier; Flutter uploads directly to Supabase; a completion call triggers server-side verification. Client-supplied metadata is never trusted without checking the stored object.

## 19.6 API Design Status and Remaining Work

Approved: the five API-level design decisions in 19.1. Drafted: shared envelope, HTTP conventions, initial Endpoint Inventory, and representative command/query contracts. Not yet closed: exhaustive field-level DTO schemas, per-endpoint validation/error-code catalogue, exact query ordering/limits, authentication-registration compensation behavior across Firebase Auth and Firestore, detailed Security Rules, and practical contract/integration tests.

The inventory is a planning baseline, not a claim that every path or field has passed implementation validation. During module-by-module review, align each endpoint with the approved SRS, Domain ownership, Firestore collections/indexes, media lifecycle, and authorization matrix. Do not introduce new business behavior through API design.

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
