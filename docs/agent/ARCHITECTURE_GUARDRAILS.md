# Home Services Marketplace — Architecture Guardrails

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Source baseline:** System & Architecture Design v1.0.1 EN (07 Dec 2026), aligned with SRS v2.1 and MVP Scope Baseline v1.1.

> This is a derived checklist of architecture invariants. The Architecture document remains the technical source of truth. This file does not finalize unresolved schemas, API contracts, indexes, security rules, or provider integrations.

## 1. Architectural shape — do not redesign by default

The approved system direction is a **hybrid Flutter + Firebase + Flask architecture**:

- One Flutter Android application serves both Customer and Service Provider roles.
- Firebase Authentication provides client identity/session functionality.
- Cloud Firestore is the primary cloud database and realtime read source.
- A single Flask **Modular Monolith** handles trusted business-changing operations and server-side integrations.
- FCM provides push transport, initiated only by trusted Backend code.
- SQLite + Drift provides local read cache and unsent drafts.
- Supabase Storage Free is the selected MVP storage direction, subject to proof of suitability and policy.

This is not a Microservices design. Do not split the Backend into independent deployables, add internal HTTP calls between its modules, or introduce another major architectural pattern without an approved decision.

### 1.1 Technology and billing constraints

| Area | Current direction | Constraint |
|---|---|---|
| Mobile | Flutter Android + Bloc/Cubit | Arabic RTL; smartphone support; Android 10 / API 29 or later. |
| Backend | Python Flask Modular Monolith | One deployable application with explicit module boundaries. |
| Identity | Firebase Authentication | Backend independently verifies Firebase ID Tokens for protected operations. |
| Cloud data | Cloud Firestore | Rules-protected authorized reads/listeners; backend-owned business writes. |
| Push | Firebase Cloud Messaging | Server-side credentials only; post-commit direct best-effort attempt. |
| Local data | SQLite + Drift | SQLCipher with Android Keystore-protected key is selected; implementation/device proof remains required. |
| Storage | Supabase Storage Free | Selected MVP direction; quotas, privacy, access policies, signed URLs, and operational behavior require proof. |
| Firebase plan | Spark | No Blaze, billing account, Cloud Functions, or architecture dependent on paid Firebase services. |
| Hosting | PythonAnywhere Free is the current test/demo host; Render Free route blocked (payment-card requirement) | PoC verified for the health-check deployment only; monthly expiry/renewal, one web worker, outbound allowlist; cold-start evidence partial; not production approval. Evidence: [POC-HOST-01](../ops/POC-HOST-01.md). |

Never add a billing dependency to the MVP. If a proposed library/service requires a paid plan or an incompatible Firebase tier, stop and find an approved no-billing alternative rather than silently changing the constraint.

## 2. Trust boundaries and communication paths

The rule is not "all reads from Firebase" or "everything through Flask". Follow the operation-specific boundary:

| Operation | Approved path |
|---|---|
| Sign-up / sign-in | Flutter ↔ Firebase Auth, coordinated with Backend account creation, verification, and account-state checks as designed. |
| Protected business commands | Flutter → HTTPS Flask API → Application Service → owning Domain Module → persistence. |
| Direct cloud reads | Flutter → Firestore SDK only for explicitly approved read/listener paths, after Firestore Security Rules tests and gate pass. |
| Push delivery | Trusted Backend → FCM → every active registered device belonging to recipient account, after business commit. |
| Media | Flutter compresses; Flask validates ownership/context and mediates signed upload/download URLs for Supabase Storage. |
| Offline reads/drafts | Flutter local Drift database; server remains authoritative for business state. |

Mandatory rules:

- Every protected API request carries a Firebase ID Token; Flask validates it and resolves the application account.
- Backend checks verification/account state, role, authorization, ownership, Booking participation, and current business state before executing a protected use case.
- Client-side validation is for user experience only. It never replaces Backend validation.
- No client-side privileged Firebase Admin SDK, service-account credential, FCM server credential, or Backend secret.
- Client business writes to Firestore are denied. Do not bypass Flask by writing directly from a Flutter repository, BLoC/Cubit, or widget.
- Do not integrate a protected direct Firestore read before the applicable executable Security Rules / Emulator gate passes.
- Do not use Cloud Functions as a hidden substitute for Backend behavior; the approved MVP architecture excludes a Blaze-dependent path.

## 3. Backend Modular Monolith boundaries

The Backend is one Flask application with cohesive modules. Modules interact through Application Services or explicit in-process interfaces; there are no internal HTTP calls to another module in the same application.

| Module | Sole responsibility / ownership boundary |
|---|---|
| Authentication & OTP | Email verification and password-reset OTP lifecycle; Firebase Auth coordination. |
| Identity & Access | ID-token verification, application identity, role/account-state checks, authorization. |
| Accounts & Profiles | UserAccount, CustomerProfile, ProviderProfile, shared identity and Customer default address. |
| Provider Management | ProviderService, fixed ServiceCategory catalogue, ProviderCoverage, Governorate reference data, ProviderWorkingSchedule and WorkingPeriod. |
| Discovery | Read-only provider/service query, governorate filtering, rating/price ordering. No independent business write ownership. |
| Booking | Booking Aggregate Root, request snapshots, PriceOffer negotiation, AppointmentProposal, ClarificationRequest, cancellation, lifecycle/history. |
| Chat | BookingChat and immutable text messages; access gated by Booking-owned eligibility. |
| Reviews & Ratings | Review, ProviderReply, publication eligibility and RatingSummary read model. |
| Notifications | DeviceRegistration, direct post-commit push attempts, technical send-outcome logs and invalid-token handling. Push delivery only. |
| Shared Media | MediaAsset metadata, storage abstraction, physical file lifecycle and access integration. |

### 3.1 Dependency rules

- No circular dependencies between Backend modules.
- Controllers remain thin: validate request shape, invoke an Application Service, translate the result into the agreed HTTP response.
- Domain Entities must not depend directly on infrastructure SDKs or external provider clients; use adapters at the boundary.
- A module must not write another module's owned business state.
- Read Models may be denormalized for queries, but they do not become alternative owners of business rules.
- Use explicit contracts/eligibility checks when one domain needs another domain's rule. Do not duplicate the rule locally.

## 4. Domain ownership invariants

### 4.1 Accounts and identity

- Each account has one fixed role: Customer or Service Provider.
- Each account has exactly one matching role-specific profile. The other role profile does not exist.
- UserAccount owns shared identity/basic data: profile picture, full name, email, optional phone, immutable role, Firebase UID, internal ID, timestamps.
- CustomerProfile owns CustomerDefaultAddress as a Value Object. The address is manually entered; City/Area is not a discovery filter.
- ProviderProfile owns optional bio and yearsOfExperience. ProviderService, ProviderCoverage, and ProviderWorkingSchedule belong to Provider Management.
- Rating summary belongs to Reviews & Ratings, not ProviderProfile.
- PendingVerification accounts cannot access the application before email verification succeeds.
- Historical Booking/Chat/Review records keep UserAccountId and display the current name/profile picture; do not add historical identity snapshots unless an approved source changes this.

### 4.2 Provider Management

- One active ProviderService per Provider in MVP, using one fixed category from the original ten-category catalogue.
- Service replacement is atomic. Never temporarily delete the sole service and leave the profile without a valid service; never expose two active services during replacement.
- Starting Price is mandatory and at least EGP 300.
- At least one governorate must remain selected. Duplicate Provider/governorate coverage rows are prohibited.
- Weekly schedule stores selected working days and one shared set of working periods applied to each selected day.
- A working period uses minute precision; start time must be before end time; periods must not overlap; overnight periods are not supported.
- No date-specific holidays, vacation exceptions, or temporary booking pause are part of MVP.
- A Provider is not discoverable until at least one working day and valid working period are configured.
- Service, coverage, and schedule edits affect future discovery/new requests only; they do not rewrite existing bookings or confirmed appointments.

### 4.3 Discovery

- Discovery is query/read-only and owns no business Aggregate.
- Combined filters use AND.
- Search matches Provider name or service type using the approved prefix/token behavior; do not introduce general full-text behavior without an approved change.
- Governorate is the only geographic filter. No City/Area, distance, GPS, map, or precise-location filtering.
- Default sort is highest average rating; Providers with no reviews remain in results and appear last for rating sort. Price sort is ascending by Starting Price.
- Discovery never updates Provider services, schedules, Bookings, or Reviews-owned rating summaries.

### 4.4 Booking — sole lifecycle authority

Booking is the Aggregate Root and the only authority allowed to change Booking lifecycle state.

- Negotiation and Clarification are capabilities/entities inside the Booking boundary, not independent lifecycle owners.
- Customer request fields can be edited only before the Provider's first response; the first response locks those fields.
- Before Booking creation, revalidate the current Provider service, coverage, working schedule, and Starting Price. If stale/invalid, stop and ask the Customer to refresh. Create immutable snapshots only after validation.
- Store booking-time ProviderService and Starting Price snapshots; later Provider profile/service changes must not rewrite existing Booking context.
- Every PriceOffer/final agreed price must meet the Booking's Starting Price snapshot.
- Booking becomes Accepted only after both final price and appointment are agreed. Price and appointment negotiations may proceed in parallel; accepting a price alone does not make the Booking Accepted.
- Every new AppointmentProposal must be in the future and within the Provider schedule current at proposal time. Existing proposals and confirmed appointments are not retroactively changed when the schedule changes.
- Clarification permits one open request at a time, one Customer response per request, and returns Booking to Pending after the response. No response deadline exists.
- Current main statuses are Pending, Clarification, Accepted, On The Way, In Progress, Completed, Rejected, and Cancelled. No Expired status. Repriced/Rescheduled are events/operations, not main statuses.
- There is no four-hour response deadline, negotiation deadline, clarification deadline, reminder, or automatic expiry.
- Customer may cancel Pending/Clarification. Either party may cancel Accepted only before On The Way / execution starts. There is no cancellation after On The Way or In Progress.
- Only the Provider updates execution status and declares completion. On The Way is optional; Accepted may move directly to In Progress.
- Working hours do not guarantee availability. There is no service-duration model or automatic overlap prevention.

### 4.5 Chat

- One BookingChat per BookingId.
- Chat becomes available only after the Booking is Accepted.
- Booking acceptance and BookingChat creation must succeed or fail together in one transaction.
- Chat is text-only; message max length is 1,000 characters; sent messages are immutable.
- Chat becomes read-only after Completed or Cancelled. After Rejected there is no Chat at all (decision 20 Dec 2026; SRS FR-CHAT-005 wording conflicts and awaits a separate amendment).
- Chat does not own Booking state transitions and does not handle price negotiation or clarification.
- No image/file attachments and no push for regular chat messages.

### 4.6 Reviews & Ratings

- One Review per Completed Booking; rating 1–5; optional text comment up to 1,000 characters.
- Published Review is immutable. One Provider text reply may be added; it is immutable after submission.
- Reviews & Ratings owns RatingSummary. Discovery consumes the summary; it does not update it.
- Review publication and RatingSummary update must succeed/fail atomically. Idempotency prevents double counting.

### 4.7 Shared Media

- Shared Media owns MediaAsset metadata and physical file lifecycle.
- Every asset belongs to exactly one usage/context; do not reuse one asset across unrelated contexts.
- Consuming domains own attachment eligibility, file count, edit lock, and business retention rules.
- Approved image formats: JPG/JPEG/PNG/WEBP; maximum 5 MB per image before automatic compression.
- Flutter performs compression; Flask validates the uploaded result/metadata and mediates signed upload/download URLs.
- Booking image edit lock follows the Booking first-response rule; clarification attachments are fixed after submit.
- Unreferenced assets are cleanup candidates; follow the current approved cleanup design.
- Runtime defaults approved 17 Dec 2026 (private `media-private` bucket, `media/v1` opaque keys, 600-second download URL, provider-native two-hour upload URL, 1600 px / quality 80 compression, and daily cleanup cadence) are recorded in `OPEN_DECISIONS.md` EXT-01. Provider configuration, quality, and scheduler evidence remain outstanding.

## 5. Cross-domain consistency and transactions

The following are binding invariants:

1. **Booking creation:** revalidate Provider service, coverage, schedule and Starting Price before creating snapshots/Booking.
2. **Appointment proposals:** validate against the Provider schedule at proposal creation; do not retroactively alter existing proposals or confirmed appointments.
3. **Booking + Chat:** create BookingChat in the same transaction that changes Booking to Accepted.
4. **Review + rating:** publish Review and update RatingSummary in one transaction; if summary update fails, Review publication must not succeed.
5. **Push:** commit the business mutation first; then directly attempt FCM and log the outcome separately.
6. **Identity display:** historical records use UserAccountId and current profile name/photo.
7. **Domain boundaries:** only Booking changes Booking state; Provider Management owns service/coverage/schedule; Reviews owns rating summary; Shared Media owns file lifecycle; Discovery is read-only.

Keep each Firestore atomic unit within SDK/plan transaction and batch limits. Fan-out and document/query limits require technical verification; do not assume a large batch or notification send can be executed atomically with a business mutation.

## 6. API consistency and idempotency

- Business mutations go through Flask over HTTPS.
- Use the approved `expectedVersion` and `Idempotency-Key` semantics for mutations as described in Architecture v1.0.1 and the API contract.
- Central Firestore Idempotency Records are designed with 24-hour retention.
- Same idempotency key + same payload must not apply the mutation twice; concurrent duplicate commands must be handled atomically.
- Same key + different payload returns Conflict.
- A stale Booking version/state returns HTTP 409 and requires user review. Do not silently overwrite, auto-merge, or automatically issue a fresh mutation.
- An uncertain timeout is not proof of failure or success. Preserve the same key and payload for an explicit retry within the defined idempotency window; first refresh/reconcile when the window has elapsed.
- Do not invent DTO names, field types, validation rules, error envelopes, pagination rules, or status codes beyond the frozen API contract. API Capability Gate must be satisfied before dependent capability integration.

## 7. Authentication, security, and sensitive data

### 7.1 Email OTP

The Architecture v1.0.1 baseline records:

- Separate purposes for Email Verification and Password Reset.
- Six numeric digits; five-minute validity; one-time use.
- Resend available after 60 seconds; maximum five messages per hour per email/purpose; a new code invalidates the previous code.
- Maximum five attempts per code; then invalidate and require a new challenge.
- Password reset collects and confirms the new password in the same flow after valid OTP.
- Flask-generated custom OTP, Firebase Admin SDK on Backend, HMAC/hash storage using a Backend-only pepper, and Brevo through a Provider Adapter.
- Detailed endpoint contracts, live sender/domain setup, deliverability, rate-limit enforcement and free-tier suitability remain implementation/validation work.

Never put OTP values, password material, refresh tokens, peppers, Admin credentials, or service credentials in logs, prompts, source control, local draft/cache tables, or Flutter assets.

### 7.2 Authorization

- Security in depth: Firestore Rules protect approved client reads; Flask independently verifies identity, role, account state, ownership, participant relationship, eligibility and current state.
- Booking, address, image and chat data are available only to their authorized Customer and Provider participants under the SRS rules.
- PendingVerification accounts have no application access.
- Client business writes are denied.
- Do not weaken Rules, Backend checks, ownership filtering, token validation, or participant checks to make a test pass.
- Apply account/UID isolation to every local cache/draft record. A different signed-in UID must never see another account's local data.

### 7.3 Firestore Security Gate

Before protected direct Firestore read/listener integration:

- Executable Security Rules must exist.
- Emulator tests must include authorized positive cases and unauthorized negative cases.
- Client business writes must be denied.
- Booking/Chat/address reads must enforce role and participant/ownership constraints.
- Backend authorization checks must be tested independently.

Do not mark this gate passed from a rules file existing or compiling alone; retain the Emulator report.

## 8. Notifications — direct post-commit only

Notifications is responsible for push delivery only.

- The business command commits first.
- Backend then attempts direct best-effort FCM delivery to all active DeviceRegistrations of the recipient account.
- Send outcomes are logged separately (Attempted, Sent, Failed) as technical logs; they are not a notification Domain history or queue.
- Push failure never rolls back the business change.
- Invalid/unregistered tokens are deactivated immediately according to the approved design.
- FCM credentials stay Backend-only.
- Android notification permission is requested after login, preceded by a contextual explanation. After denial, do not automatically prompt repeatedly on every launch.
- No Queue, Outbox, Worker, Cloud Function, or scheduled retry in the MVP.
- No push for regular Booking Chat messages, no in-app notification center/history, no preferences, and no deadline/periodic reminders.

## 9. Offline and local consistency

The server is authoritative. Local SQLite/Drift is an encrypted read cache plus unsent drafts, not an offline business-write engine.

### 9.1 Storage and encryption

- SQLCipher + Android Keystore-protected key is the selected/required design.
- No plaintext fallback if the required encryption setup is unavailable.
- Keep local data scoped by `owner_uid`; enforce immediate in-memory/session isolation when an account logs out or switches.
- Logout retain-vs-clear for encrypted on-disk cache/drafts remains an open Project Owner decision. Do not destructively delete or indefinitely retain based on an Agent's preference.
- Never store passwords, OTPs, Firebase refresh tokens, or service credentials in Drift cache/draft tables.

### 9.2 Cache policy

Use Architecture v1.0.1 Section 22 / Task Board Offline & Sync sheet for full schema and exact field/index definitions. Current approved TTL summary:

| Data | TTL / behavior |
|---|---|
| Discovery listings/search | 15 minutes; mark stale and refresh on next trigger; stale fallback may remain on failure. |
| Provider details | 30 minutes. |
| Provider reviews | 30 minutes. |
| Active bookings | 5 minutes; offline display is read-only and visibly stale when refresh fails. |
| Closed Booking history | 24 hours; read-only. |
| Account/profile | 30 minutes. |
| Chat history | No offline cache. |
| Unsent drafts | No TTL; local until server confirms submission or user deletes. |
| Draft media | Encrypted app-private storage while its draft exists; delete only after successful submission or explicit draft deletion. |

Refresh eligible read data on connectivity restoration while active, app resume, screen entry and pull-to-refresh. Deduplicate by cache key. On fetch failure, retain the previous cache, mark it stale, show the offline indicator and last successful sync time.

### 9.3 Draft and conflict rules

- A draft is local input, not a server Booking/Offer/Message/Review.
- Do not send drafts automatically on reconnect or in a background worker.
- Before submitting a new Booking draft, refresh current Provider service/price/schedule; show changed critical data and require explicit user confirmation.
- Before an existing-Booking mutation, fetch latest state, compare the draft base version, then submit with `expectedVersion` and `Idempotency-Key`.
- On 409, keep the draft, fetch current Booking, show the differences and require user review.
- On uncertain timeout, keep draft and mark outcome unknown. No automatic mutation retry.
- A retry, when allowed, is explicit and reuses the same key and payload during the idempotency window.
- On successful submission, delete the draft/media only after positive server acknowledgement.
- Chat history is not cached offline; only an unsent text draft may be stored.

## 10. Performance, reliability, and operational constraints

Follow the SRS and Architecture performance/test sections:

- 95% of page/data display operations within 3 seconds under normal connectivity and the agreed workload.
- 95% of Booking, negotiation and chat operations within 2 seconds; image-upload time and external-service latency are excluded.
- There is no mandatory monthly availability percentage for MVP.
- Reliable persistence of Bookings, offer/appointment changes, negotiation history and messages is required.
- 25-user performance testing and Android physical-device/network regression require recorded evidence; do not substitute a local unit-test pass.
- No Daily Backup or RPO/RTO target is required for MVP. Production backup/recovery targets remain Production scope.
- Do not run destructive load or integration tests against production systems or real user data.

## 11. Architecture gates and unverified implementation work

The current Architecture/Handoff distinguish approved direction from implementation proof. The following are not automatically complete:

| Gate / area | Evidence needed before dependent integration or acceptance |
|---|---|
| API Capability Gate | Frozen DTOs, validation, success/error response, pagination, idempotency and expectedVersion semantics; OpenAPI, examples, contract tests and approval record. |
| Firestore Security Gate | Executable Rules; positive/negative Emulator report; proof client business writes are denied; Backend authorization tests. |
| External Services Gate | Free-tier/no-billing viability, secure credentials, permissions, timeouts, failure behavior, logs and relevant live proofs. |
| Supabase Storage | Private upload/download, signed URL expiry, unauthorized denial, bucket/path/ownership policy, quotas/privacy/no-billing evidence. |
| Brevo / OTP | Test inbox delivery and failure behavior, sender/domain, provider limits/free-tier and no OTP leakage in logs. |
| FCM | Test device receipt, device-token lifecycle, direct post-commit attempt, failed-send logging, invalid-token deactivation, contextual permission after login. |
| Hosting | Reachable HTTPS deployment, health checks, cold-start/runtime/egress/free-tier limits, logs and fallback outcome. |
| Offline | Drift schema/migrations, SQLCipher/Keystore proof with no plaintext fallback, UID isolation, TTL/refresh, drafts, 409 conflict and physical-device/network evidence. |
| Release | E2E, regression, security, Offline, performance and Android-device evidence; no unresolved critical/high defects; build ID, environment, demo data and known limitations. |

A selected technology or written design is not proof of a passed gate. Report exact evidence and remaining gaps.

## 12. Safe change procedure

Before proposing an architecture change:

1. Identify the exact requirement, WBS task, module boundary, and current Architecture section.
2. Check SRS/Scope Baseline and the Document Authority guide for conflicts.
3. Identify affected domains, APIs, data model, Security Rules, tests, hosting/cost constraints and migration implications.
4. Prefer the smallest solution that satisfies the approved requirement.
5. Do not implement a cross-module, security, data-contract, or system-wide change based only on an Agent suggestion.
6. Obtain the Project Owner / Technical Lead decision and any separately required review. Fahd is Technical Lead; PRs authored by other contributors are reviewed by Fahd or Ramez (either one final, see [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md)), with cross-module/security changes requiring particular scrutiny and any SRS/scope/architecture decision remaining Fahd's — Ramez cannot change such decisions. No separate PR reviewer is required when Fahd authored the PR; a Ramez-authored PR is reviewed by Fahd. This exception does not waive separately defined quality/security gates, and only human Fahd may approve/merge his own PR.
7. Record the decision in the canonical Architecture/API/requirements/task source as applicable before dependent work proceeds.
8. Update derived Agent Context files only after the approved source changes.

## 13. Source references

- `Home_Services_Marketplace_System_Architecture_Design_v1.0.1_EN` — Sections 3–10, 12–16, 18–22, Appendices A–C.
- `Home_Services_Marketplace_SRS_English_v2.1` — current functional and non-functional behavior, especially Bookings, Chat, Notifications, Reviews, privacy and Offline behavior.
- `Home_Services_Marketplace_MVP_Scope_Baseline_English_v1.1` — MVP boundaries and no-billing / Production-only scope.
- `Home_Services_Marketplace_Final_Task_Board_v1.2_Reconciled` — task-level dependencies, deliverables, gates and Offline & Sync details.
- `Home_Services_Marketplace_Implementation_Handoff_v1.0.1` — mandatory gates, evidence and human review.
- See [START_HERE.md](START_HERE.md) and [DOCUMENT_AUTHORITY.md](DOCUMENT_AUTHORITY.md) for source hierarchy and conflict handling.
