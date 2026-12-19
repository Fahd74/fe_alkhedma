# Home Services Marketplace — Project Context

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Document type:** Derived project-context guide  
**Primary audience:** Project team members and AI Agents

> This document explains what the product is, what the MVP is intended to deliver, and how its main system parts fit together. It is a navigational summary, not an independent requirements or architecture authority. When a detail matters to implementation or testing, consult the canonical source documents listed in [START_HERE.md](START_HERE.md).

## 1. Product overview

Home Services Marketplace is an Android marketplace that connects people who need home services (**Customers**) with people who provide those services (**Service Providers**).

The MVP is designed to support one end-to-end service journey:

1. A Customer discovers a suitable Provider.
2. The Customer submits a booking request containing a problem description, an initial price offer, a requested appointment, a service address, and an optional image.
3. The Provider reviews the request and may respond with a price counteroffer, an appointment proposal, a clarification request, or a rejection.
4. The parties negotiate and clarify until **both the final price and appointment are agreed**.
5. The Provider performs the service and updates its execution status.
6. The Customer reviews the completed service; the Provider may reply to that review.

The product coordinates discovery, booking agreements, communication, service-status tracking, and reviews. **It does not process, collect, settle, or track payments.** Any real-world payment between the two parties takes place outside the application.

## 2. Users and account model

The MVP has exactly two user roles:

### Customer

A Customer can register and manage a profile and default address; discover and compare Providers; create booking requests; negotiate price and appointment; respond to clarification requests; track bookings; chat after acceptance; cancel where permitted; and review a completed service.

### Service Provider

A Service Provider can register and manage a profile; maintain one service listing, covered governorates, and working hours; receive and inspect booking requests; negotiate price and appointment; request clarification; accept or reject requests; update service-execution status; manage the schedule view; chat after acceptance; and reply to published reviews.

### Identity principles

- Each account has one fixed role, selected at registration: Customer or Service Provider.
- A role cannot be changed after account creation.
- Each account has exactly one corresponding role-specific profile; the other role profile does not exist.
- `UserAccount` owns shared identity/basic data, including profile picture, full name, email, optional phone number, immutable role, Firebase UID, and account timestamps.
- `CustomerProfile` and `ProviderProfile` contain role-specific data. The Customer's default address belongs to CustomerProfile; Provider bio and years of experience belong to ProviderProfile.
- Phone number is optional and private. There is no phone-number OTP or phone sign-in in the MVP.
- Email/password is the sign-in method. Email verification is mandatory before application access.

Do not interpret the conceptual model here as a finalized database schema. Use the Architecture document for the approved conceptual model and current persistence design.

## 3. Main product capabilities

### 3.1 Registration and profiles

The application supports Customer and Provider registration, email/password sign-in, mandatory email verification, email-based password recovery, profile-picture management, and editable profile details. The registered email is fixed after registration. The Customer must provide a default address during registration, but may later edit or delete it. A separate address may be chosen for an individual booking without replacing the account default address.

### 3.2 Provider setup and availability information

Each Provider maintains exactly one active service in the MVP, selected from the fixed ten-category catalogue. The service has a mandatory Starting Price of at least **EGP 300**. A Provider selects one or more of the 27 Egyptian governorates and configures a recurring weekly working schedule.

A Provider is not discoverable until the required service, coverage, and working-schedule setup is valid. Changing the sole service is an atomic edit/replacement; the profile must not be left without a valid service.

Working hours express when a Customer may request an appointment. They are **not guaranteed available slots**. The MVP has no service-duration model, no automatic overlap prevention, and no date-specific vacation/holiday exceptions.

### 3.3 Provider discovery

Customers can browse service categories and search by Provider name or service type. The Customer's governorate may be preselected from the default address and can be changed manually.

Geographic filtering is by **governorate only**. Manually entered City / Area is not a search or filtering criterion. Results can be sorted by average rating or Starting Price. Provider details include relevant service, coverage, working-hours, profile, and published review information.

Discovery is a read-only capability. It does not own or change Provider, Booking, or rating business state.

### 3.4 Booking, clarification, and negotiation

Each booking is between one Customer and one Provider for that Provider's single service. A Customer may create multiple independent bookings with different Providers.

The initial request includes a required problem description, an initial price offer, a requested appointment, a service address, and up to **one optional image** in the MVP. Customer request details can be edited only before the Provider's first response.

Price and appointment are separate but coordinated parts of the agreement:

- The Provider may accept the Customer's offer or submit a counteroffer.
- Either party may continue price negotiation without a fixed maximum number of rounds or a time limit.
- The Provider may propose a different appointment; the Customer may respond or propose another time.
- A booking becomes **Accepted only when both parties have agreed on the final price and appointment**. Agreement on price alone is insufficient.
- No offer or final agreed price may be below the Starting Price snapshot captured for the booking.

Clarification is a dedicated pre-acceptance operation, not regular chat:

- Only one clarification request may be open at a time.
- Each request receives one Customer response; after the response, that clarification closes and the Booking returns to Pending.
- A Provider clarification request may include up to three images.
- A Customer clarification response may include up to one image in the MVP.
- Clarification does not itself change the original price offer.
- There is no response deadline, reminder, or automatic expiry.

After acceptance, either party may propose a new appointment while the Provider has not started travelling. The confirmed appointment remains in force unless the alternative proposal is accepted.

### 3.5 Booking execution and status tracking

The current MVP Booking statuses are:

- **Pending** — request awaiting Provider review or negotiation.
- **Clarification** — an open clarification is waiting for the Customer.
- **Accepted** — both final price and appointment are agreed.
- **On The Way** — the Provider has actually started travelling; optional.
- **In Progress** — the Provider has started performing the service.
- **Completed** — the Provider declares the service finished.
- **Rejected** — the Provider finally rejects the request before acceptance.
- **Cancelled** — an authorized party cancels under the applicable rules.

There is no **Expired** status. Repriced and Rescheduled are operations/events with retained offer or appointment history, not main Booking statuses.

Only the Provider updates execution statuses and declares completion. Either party may cancel an Accepted booking only before On The Way / execution starts. Pending or Clarification cancellation is available to the Customer; a Provider declining a pre-acceptance request uses Rejected.

Customers have an active-bookings view and booking history. Providers have a separate booking-requests view, a schedule view for accepted active bookings, and booking history.

### 3.6 Booking chat and notifications

A separate Booking Chat becomes available only after the booking is Accepted. Regular chat is text-only; messages are immutable after sending. It is read-only after the booking closes. Chat is not used for price negotiation or clarification, which have their own dedicated operations.

The MVP uses **push notifications only** for important business events. There is no in-app notification center/history, no regular chat-message push, and no deadline or periodic reminders. The Backend initiates business-event pushes; the Flutter app registers device tokens and receives notifications. FCM server credentials remain Backend-only.

### 3.7 Reviews and ratings

After a booking is Completed, the Customer may publish one review for that booking. A review contains a 1–5-star rating and optional text comment. A Provider may add one text reply. Published reviews and replies cannot be edited or deleted in the MVP. Provider cards and details expose the review summary and published reviews/replies.

### 3.8 Offline behavior

The app may display previously cached browsing data and previously downloaded bookings in read-only mode. Users may save drafts locally. When connectivity returns, cached data is refreshed from the server; **drafts are not automatically submitted**. The user must open and explicitly submit a draft.

The Backend remains authoritative for business state. Local persistence is not an offline booking-write system and must not silently replay business mutations.

## 4. MVP platform and scope

### Included platform

- Arabic-only user experience with right-to-left (RTL) support.
- Android smartphones running Android 10 (API 29) or later.
- The same Flutter application serves both Customer and Service Provider roles.

### Important MVP exclusions

The following are not part of MVP delivery unless a formal scope change is approved:

- Admin role, dashboard, moderation, and administration workflows.
- Provider verification or approval before listing.
- Online payments, gateways, wallets, payment collection, commissions, receipts, or financial transaction tracking.
- Firebase Blaze, Firebase Billing, or any design that requires attaching a Firebase billing account.
- Phone-number sign-in or phone OTP verification.
- Maps, GPS, navigation, automatic precise-location detection, or City / Area / distance-based Provider filtering.
- iOS and tablet applications; English-language interface.
- Favorites, coupons, advanced analytics, or AI assistant features.
- In-app notification center/history, notification preferences, regular chat-message pushes, and time-based reminders.
- Image/file attachments in regular Booking Chat.
- Account-deletion workflow and post-deletion retention workflow.
- Rebooking shortcuts, multiple Provider services, service-duration management, and automatic booking-overlap prevention.
- Automatic offline sending or replay of drafts/business transactions.
- Daily Backup and MVP RPO/RTO acceptance targets. Backup/recovery targets remain Production scope, not MVP gates.

The exclusion list is a summary. Consult the SRS and Scope Baseline for exact boundaries and any Production-only treatment.

## 5. System architecture at a glance

The approved direction is a **hybrid Flutter + Firebase + Flask architecture**. It is not a Microservices system.

<escape>
Flutter Android App
    |
    |-- Firebase Authentication
    |       `-- identity/session; Backend validates Firebase ID Tokens
    |
    |-- Authorized Firestore SDK reads/listeners
    |       `-- only approved read paths, after Security Rules gate
    |
    |-- HTTPS business commands
    |       `-- Flask Modular Monolith Backend
    |              |-- Authentication & OTP
    |              |-- Identity & Access
    |              |-- Accounts & Profiles
    |              |-- Provider Management
    |              |-- Discovery (read-only)
    |              |-- Booking (sole Booking lifecycle owner)
    |              |-- Chat
    |              |-- Reviews & Ratings
    |              |-- Notifications (push delivery only)
    |              `-- Shared Media
    |
    |-- Local SQLite + Drift
    |       `-- encrypted read cache and unsent drafts
    |
    `-- FCM client registration/receipt
            `-- trusted Backend sends business-event pushes after commit

Backend integrations:
    Firebase Authentication / Cloud Firestore
    Firebase Cloud Messaging
    Email delivery provider (Brevo initial PoC direction)
    Supabase Storage (selected MVP direction, subject to proof)
    Current test/demo free hosting: PythonAnywhere Free (Render Free blocked — payment-card requirement)
</escape>

### 5.1 Flutter application

- Flutter for Android, with Bloc/Cubit for state management.
- Presentation, Application/State, Domain, and Data/Integration layers.
- Shared API client, Firebase adapters, local database, media abstraction, design tokens, reusable UI, localization, and error handling.
- Client-side validation supports user experience; it does not replace Backend validation.
- No privileged Firebase Admin SDK or FCM server credentials in the app.

### 5.2 Flask Backend

The Backend is one deployable Flask Modular Monolith. Modules have explicit business ownership and communicate through Application Services or explicit interfaces; modules do not call one another through internal HTTP requests.

High-level module responsibilities:

| Module | Responsibility |
|---|---|
| Authentication & OTP | Email verification and password-reset OTP lifecycle and Firebase Auth coordination. |
| Identity & Access | Firebase ID-token verification, application identity, role/account-state checks, authorization. |
| Accounts & Profiles | UserAccount and role-specific profile data, including Customer default address. |
| Provider Management | Provider service, fixed category catalogue, governorate coverage, and working schedules. |
| Discovery | Read-only Provider/service search, governorate filtering, and rating/price ordering. |
| Booking | Booking aggregate, request snapshots, negotiation, appointment proposals, clarification, cancellation, lifecycle, and history. |
| Chat | Booking-specific text chat, available only under Booking-owned eligibility rules. |
| Reviews & Ratings | Reviews, Provider replies, publication eligibility, and rating summary. |
| Notifications | Device registrations, direct post-commit FCM attempts, send-outcome logs, invalid-token handling. |
| Shared Media | Media asset metadata, physical file lifecycle, storage abstraction, and access integration. |

### 5.3 Cloud and local persistence

- Firebase Authentication provides identity and sessions. Flask independently validates ID tokens and authorizes protected operations.
- Cloud Firestore is the primary cloud database and realtime read source, protected by Security Rules.
- All business-changing commands go through Flask. Flutter direct Firestore access is limited to the approved read/listener allowlist; client business writes are not permitted.
- SQLite with Drift supports the local cache and drafts. SQLCipher with an Android Keystore-protected key is the selected encryption design; implementation and device compatibility still need evidence.
- Supabase Storage Free is the selected MVP file-storage direction. Flutter compresses images; Flask validates ownership/context and mediates signed upload/download URLs. Free-tier, privacy, policy, and operational suitability must be proven before being marked verified.

### 5.4 Trust and consistency boundaries

- The Backend is authoritative for business state, permissions, lifecycle transitions, and sensitive integrations.
- Firestore Security Rules protect the approved direct read paths; Flask independently verifies identity, role, ownership, participant access, and current state.
- Booking alone owns Booking lifecycle state transitions. Chat and Reviews consume Booking-owned eligibility contracts and do not change Booking state directly.
- Provider Management owns services, coverage, and schedules. Discovery is read-only. Reviews & Ratings owns rating summaries. Shared Media owns physical asset/file lifecycle; consuming domains own attachment rules.
- Mutating API operations follow the approved `expectedVersion` and `Idempotency-Key` behavior. A stale-state/version conflict requires the user to review the latest state; do not silently overwrite or automatically replay an ambiguous mutation.
- A successful business change is committed before a direct best-effort FCM attempt. Push failure does not roll back the business change. No Queue, Outbox, Worker, or scheduled retry is part of the MVP design.
- Local cache and drafts remain subordinate to server state. No offline business-write queue, automatic replay, or Last Write Wins is allowed.

## 6. External services and verification status

The architecture specifies directions and boundaries; selection does not mean that an integration has passed its proof of concept.

| Area | Current direction | What must not be assumed |
|---|---|---|
| Firebase plan | Spark only; no Blaze or billing account | Do not introduce a dependency requiring Blaze/Billing. |
| Email / OTP | Brevo is the initial email-provider testing direction | Sender/domain setup, free-tier suitability, deliverability, rate limits, and failure behavior need evidence. |
| Push | FCM, initiated by trusted Backend code after business commit | Physical device receipt, token lifecycle, invalid-token handling, and permission behavior require tests. |
| File storage | Supabase Storage Free selected as MVP direction | Free-tier quota, privacy, bucket/path policies, signed URL behavior, reliability, and no-billing fit need proof. |
| Backend hosting | PythonAnywhere Free is the current test/demo host; Render Free route blocked (payment-card requirement) | PoC verified for the health-check deployment only ([POC-HOST-01](../ops/POC-HOST-01.md)); monthly expiry/renewal, one web worker, outbound allowlist, partial cold-start evidence; not production approval. |
| Offline database | Drift/SQLite with SQLCipher + Android Keystore design | Encryption integration, migration behavior, key handling, account isolation, and device compatibility need tests. |
| Firestore security | Rules-protected permitted reads; business writes through Backend | Executable positive/negative Emulator tests and the Security Gate must pass. |
| API contracts | Flask HTTPS APIs with shared mutation semantics | Capability DTOs, validation, error catalogue, pagination, idempotency, and expectedVersion contracts must be frozen and tested before dependent integration. |

Do not report an external service as integrated, delivered, or verified based only on a selected provider, configuration, mock, or successful local build. Refer to [START_HERE.md](START_HERE.md), the Architecture, Handoff, and current Task Board for dated open items and required gates.

## 7. Product behavior principles to preserve

1. **Agreement is explicit:** a Booking is Accepted only when price and appointment are both agreed.
2. **No artificial expiry:** Booking negotiation and clarification have no time limit; no Expired status or deadline reminders.
3. **No payment processing:** the application records the agreed price as part of the booking agreement only.
4. **Privacy by participation:** Booking, address, image, and chat data are accessible only to authorized participants.
5. **Server authority:** the Backend validates business-changing operations; client-side state is not authoritative.
6. **Read-only discovery:** search and listing do not change domain state.
7. **Owned domain rules:** each business domain owns its own invariants; Booking owns Booking lifecycle transitions.
8. **Offline is not queued execution:** cached data is read-only; drafts require explicit user submission.
9. **Evidence before status claims:** an intended design, task date, generated code, or mock is not proof of a passing gate or working integration.

## 8. Non-functional context

The SRS defines the detailed requirements. The most visible MVP targets include:

- Under normal connectivity and the agreed workload, 95% of page/data display operations within 3 seconds.
- 95% of Booking, negotiation, and chat operations within 2 seconds; image-upload time and external-service latency are excluded.
- A guaranteed test/support reference baseline of at least 3 GB RAM; Android 10/API 29 or later smartphones.
- HTTPS/TLS in transit, secure password handling, Backend and Frontend permission validation, and role/participant-restricted access to Booking data.
- Reliable recording of bookings, price/appointment changes, negotiation history, and messages.
- Cached browsing/booking data can be read offline; drafts remain local and are not automatically sent.
- No mandatory MVP monthly availability percentage, Daily Backup requirement, or MVP RPO/RTO target. Production backup/recovery targets are separate from MVP acceptance.

## 9. Relationship to other project documents

Use this file to understand the product and system. It does not replace:

- **SRS v2.1** for functional and non-functional requirements.
- **MVP Scope Baseline v1.1** for included, deferred, and excluded MVP scope and Production-only treatment.
- **System & Architecture Design v1.0.1** for the current architecture, conceptual domain ownership, data/API/security design, Offline model, and validation gates.
- **Final Task Board v1.2 Reconciled** for WBS IDs, single human Owners, dependencies, deliverables, gates, acceptance criteria, and dates.
- **Implementation Handoff v1.0.1** for execution sequence, kickoff requirements, evidence, and human review rules.

See [START_HERE.md](START_HERE.md) for the full reference list and conflict-resolution rules. If any summary in this file conflicts with an authoritative source, follow the source authority and update this derived file; do not change the source interpretation to match this summary.

## 10. Source basis and maintenance

This context snapshot was prepared from:

- `Home_Services_Marketplace_SRS_English_v2.1` — 01 December 2026.
- `Home_Services_Marketplace_MVP_Scope_Baseline_English_v1.1` — 01 December 2026.
- `Home_Services_Marketplace_System_Architecture_Design_v1.0.1_EN` — 07 December 2026.
- `Home_Services_Marketplace_Implementation_Handoff_v1.0.1` — 07 December 2026.
- `Home_Services_Marketplace_Final_Task_Board_v1.2_Reconciled` — execution register; consult its current copy for task-level facts.

Update this derived context when one of its source documents changes. Record the source version/date used and keep it concise enough for Agents to load quickly. It must never become a competing source of truth.
