# Cross-Cutting Context — Firebase & Security

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Architecture/security boundaries approved; complete Rules, authorization matrix, media policy, and Emulator evidence remain implementation work.  
**Canonical sources:** Architecture v1.0.1 EN Sections 3–4, 6, 12, 14, 17–21; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1.

> Firebase is part of a hybrid trust model. It is not a reason to move business authorization or privileged operations into Flutter. The Backend remains authoritative for business-changing actions.

## 1. Purpose and system boundary

The MVP uses a hybrid architecture:

- **Flutter Android:** Firebase client SDK for authentication/session operations; permitted Firestore reads/listeners only; HTTPS requests to Flask for business commands.
- **Flask Modular Monolith:** verifies Firebase ID Tokens, resolves application account/role, authorizes business operations, coordinates Domain use cases and Firestore writes, and owns privileged integrations.
- **Firebase Authentication:** email/password identity and client session/token lifecycle.
- **Cloud Firestore:** primary cloud database and real-time read source, protected by Security Rules.
- **Firebase Cloud Messaging:** push transport to registered Android app installations; trusted business-event sends are initiated by Backend only.

This is a security boundary, not a Microservices split. Flask modules communicate through internal application services/contracts, not HTTP calls to the same deployable application.

## 2. Authentication responsibilities

### 2.1 Flutter / Firebase Authentication

- Email/password sign-in is performed through the Firebase client SDK.
- Firebase token/session refresh remains a client SDK responsibility.
- The client attaches a current Firebase ID Token as `Authorization: Bearer <Firebase ID Token>` when calling protected Flask endpoints.
- Phone number is optional profile data; it is not an MVP sign-in identifier and there is no phone OTP flow.

### 2.2 Flask / Firebase Admin verification

For every protected API request, Flask must:

1. Verify the Firebase ID Token independently using the trusted Firebase verification integration.
2. Resolve the authenticated UID.
3. Load the authoritative `UserAccount` from Firestore.
4. Read the role and account state from trusted Backend data, not a client-submitted role.
5. Enforce account-state, role, resource ownership, Booking participation, and current business-state permissions before executing the use case.

A valid Firebase identity is not, by itself, permission to access every application resource.

### 2.3 Account-state and role guardrails

- Registration creates the UserAccount and the matching role-specific profile in the approved PendingVerification state.
- PendingVerification accounts have no application access until email verification succeeds.
- Each account has exactly one immutable role: Customer or Service Provider.
- Only the profile matching that fixed role exists.
- Do not allow clients to promote themselves, change their role, create both profiles, or use a supplied account ID to impersonate another account.

Detailed OTP issuance/verification and password-reset handling belong to [authentication-and-otp.md](../backend/authentication-and-otp.md). Detailed UserAccount/profile ownership belongs to [accounts-and-profiles.md](../backend/accounts-and-profiles.md).

## 3. Firestore access model

### 3.1 Business write boundary

**All business-changing writes from Flutter go through Flask.**

Flutter direct Firestore writes that mutate business state are prohibited. This includes, among other things, Booking, offers/proposals, Clarifications, Booking status, Chat messages, Reviews, rating aggregates, account/profile business changes, device-token business association, and media authorization state.

The Backend must validate the complete command and perform the required atomic write/transaction. Do not move a business write to Flutter to avoid writing an API.

### 3.2 Restricted direct reads/listeners

Flutter may access Firestore directly only for paths explicitly approved by the Architecture database/read design and only when the corresponding Security Rules and query constraints are proven.

Rules:

- Treat the approved read/listener allowlist as closed. A new collection, subcollection, document, query, or listener is not implicitly allowed because Flutter can technically access it.
- The exact allowed paths and query shapes must be taken from the current Architecture Section 18 mapping and approved security matrix. Do not invent a broader allowlist in this context.
- Every exposed query must carry ownership/participant constraints that Security Rules can prove.
- Every nested Booking and Chat subcollection requires explicit rule coverage; parent-document permission must not be assumed to protect child documents.
- Protected direct-read integration must wait for the Security Rules / Emulator Gate.
- Firestore Security Rules are independent protection for client reads; they do not replace Flask authorization for Backend business commands.

### 3.3 Backend writes and Admin SDK

Privileged Firebase Admin/service-account credentials remain Backend-only. The app must never include service-account JSON, Admin SDK credentials, FCM server credentials, or any privileged secret.

The Backend cannot rely on Firestore Rules to authorize its own privileged Admin SDK operations. It must enforce authentication, account role/state, ownership/participant checks, and domain-state rules in the Backend application layer before making privileged writes.

## 4. Authorization model

Use the central role/resource/action/state authorization matrix as the reference standard.

Every protected command/read must evaluate all applicable dimensions:

| Dimension | Check |
|---|---|
| Identity | Is the Firebase ID Token valid, and which UID is authenticated? |
| Application account | Does a matching UserAccount exist and is its account state eligible? |
| Role | Is the account's trusted immutable role allowed to perform this operation? |
| Ownership | Does the target resource belong to this account where ownership applies? |
| Participation | Is the caller a Customer or Provider participant in the target Booking where required? |
| Business state | Is the target resource in a state where this operation is allowed now? |
| Data exposure | Are all returned fields permitted for this role/context? |
| Referential integrity | Do referenced records exist, have the expected type/role, and belong to the stated relationship? |

Never treat an existing document ID as sufficient evidence of permission. Validate target record type, role, ownership, relationship, participant access, current lifecycle state, and preconditions.

### Examples of approved privacy boundaries

- Provider name and profile picture may be visible to Customers in Discovery and Provider Details.
- Customer name and profile picture are visible only to the Provider participating in the relevant Booking.
- Phone number is not visible to other users.
- The Customer and relevant Provider may read the complete Booking document, including its full address snapshot; unrelated accounts cannot read it.
- Booking, Chat, and Media content are accessible only to authorized Booking participants, subject to lifecycle and attachment rules.
- Batch APIs use Booking IDs as input and resolve participants server-side; do not accept arbitrary Account IDs for unconstrained identity lookup.
- Return only counterpart display-safe fields. Do not expose private email/phone data.

## 5. Firestore Security Rules design and Emulator gate

### 5.1 Required rule coverage

The executable Rules and authorization matrix must cover:

- Every client-readable root collection/document and allowed query shape.
- Every nested collection/subcollection that Flutter can read/listen to.
- Current-account ownership and role-sensitive access.
- Booking participant access for Booking, address, Chat, and other private content.
- Booking-state-dependent visibility/read access where the Architecture requires it.
- Explicit denial of client business-changing writes.
- Cross-account and non-participant access denial.

Rules must fail closed. Do not use permissive catch-all rules during development and leave them in the release configuration.

### 5.2 Required Emulator verification

Routine Backend tests use Firebase Emulator Suite for Firebase Authentication and Cloud Firestore. Use isolated test data and repeatable setup/cleanup. Positive and negative tests should prove the policy, not merely compile the Rules.

At minimum verify:

- Valid authenticated Customer/Provider access to each approved path.
- Missing/invalid identity is denied where authentication is required.
- Customer cannot read another Customer's private data.
- Non-participant cannot read a Booking, address, Chat, or nested Chat message.
- A Provider cannot access a Booking belonging to a different Provider.
- Unauthorized role/owner/resource/state combinations fail closed.
- All client business writes are denied.
- A nested document cannot be read merely because its parent was readable.
- Every approved list/query shape satisfies the same constraints as direct document reads.

The Security Gate is not passed until executable Rules and positive/negative Emulator evidence are reviewed.

## 6. Media and storage security

- Booking/profile/Clarification media remains private.
- Supabase Storage Free is the selected MVP storage direction; Firebase Storage is not selected.
- Flutter compresses; Flask validates the resulting object and its association/authorization.
- Upload and download access is mediated by Backend-issued signed URLs.
- A caller must be authorized for the asset's exact usage context; for Booking media, validate the relevant participant and consumer-domain attachment rule.
- A signed URL is short-lived and does not replace the Backend authorization decision. A refreshed URL requires fresh authorization.
- Never expose a general public bucket or allow unrestricted path/object access.
- Shared Media owns the physical asset lifecycle; Booking/Accounts and other consuming Domains own attachment eligibility/count/edit/retention rules.

Runtime defaults were approved on 17 Dec 2026 in `OPEN_DECISIONS.md` EXT-01: private `media-private` bucket, `media/v1` opaque paths, 600-second download URLs, and the provider-native two-hour upload URL. Live configuration, access-denial/renewal behavior, and Supabase Free privacy/quota evidence remain Not Verified until validated.

## 7. Secrets, credentials, and cost constraints

- MVP secrets are supplied through environment variables; do not commit actual secrets.
- Keep only safe placeholders/documented variable names in `.env.example`.
- Firebase Admin/service-account credentials, FCM server credentials, email provider keys, storage secrets, and signing material remain Backend-only.
- Do not put passwords, OTP values, Firebase refresh tokens, service credentials, or private API secrets in logs, source control, Flutter assets, or Drift drafts/cache.
- Production may evaluate a managed Secret Manager; this does not change the MVP environment-variable direction.

### Locked no-billing constraint

- Firebase Spark only.
- No Firebase Blaze upgrade.
- No Firebase billing account or paid Firebase dependency.
- Cloud Functions are excluded from the current architecture.
- Firebase Storage is not selected; Supabase Storage Free is the MVP media direction.
- Any proposal that requires Blaze, billing activation, or paid Firebase capability is a scope/cost change requiring explicit Project Owner approval and an alternative compatible with the constraint.

## 8. Related Firebase services

### FCM

- Flutter registers/updates device tokens and receives notifications.
- Only trusted Backend code initiates business-event Push Notifications.
- FCM server credentials remain Backend-only.
- Backend sends after the business commit, directly and best-effort; no Queue/Outbox/Worker or scheduled retry is part of MVP.
- Push failure does not roll back business state.
- No Chat-message push, in-app notification center, or deadline reminders.

See [notifications.md](../backend/notifications.md) for the detailed device and send lifecycle.

### Email OTP

- Custom OTP generation/verification is a Flask operation using Firebase Admin integration for Firebase account operations.
- OTP values are stored as one-way HMAC/hash representations with Backend-only pepper; never persist plaintext OTPs.
- Brevo is the initial provider for integration testing, subject to sender/domain, delivery, rate-limit and free-tier proof.
- The six-digit, five-minute, 60-second resend, five/hour, five-attempt and separate-purpose policy is owned by Authentication & OTP.

See [authentication-and-otp.md](../backend/authentication-and-otp.md) for the full policy.

## 9. Controls still open / not approved as requirements

Architecture v1.0.1 records the following security implementation work as remaining:

- Complete Firestore Security Rules for every client-readable path/query.
- Complete role/resource/action/state/field-exposure authorization matrix.
- Final storage authorization and signed/temporary URL policies.
- Exact rate limits and abuse-protection controls beyond the approved OTP/login rules.
- Detailed audit logging policy and safe event fields.
- Final secrets rotation/runtime handling evidence.
- App Check and other client-integrity controls are candidates for technical evaluation only; they are **not** approved MVP requirements by virtue of appearing in this context.

Do not silently turn a candidate control into a mandatory dependency or weaken an approved control to meet schedule.

## 10. WBS and gates

Relevant WBS IDs — always re-check current Owner, dependencies, deliverables, acceptance criteria, and status in Task Board v1.2:

- `SH-SEC-01` — Firestore Security Rules and authorization matrix implementation.
- `TEST-SEC-01` — Positive/negative Security Rules and authorization Emulator suite.
- `SH-API-01` — Capability API contracts, including protected endpoint requirements.
- `BE-AUTH-01` / `BE-ACCOUNT-01` — Backend identity/account lifecycle and protected account APIs.
- `BE-CHAT-01` — Participant-only Chat reads and server message writes.
- Relevant `BE-MEDIA-01` / `INT-MEDIA-01` — Media ownership, signed URLs, and storage authorization.
- `INT-CHAT-01` — Participant-only Chat and business-event push integration.

Protected direct Firestore read integration must not begin before the Security Gate passes. The Task Board assigns the Security work and the Security Rules test suite to their specific human Owners; never reassign by reading this context file.

## 11. Required security verification scenarios

- Missing, malformed, expired, or revoked token on protected API requests is rejected safely.
- Firebase UID resolves to the matching authoritative UserAccount; client-supplied role/account ID cannot override it.
- PendingVerification account cannot access protected app resources.
- Wrong role, wrong owner, non-participant, wrong resource relationship, or invalid lifecycle state is denied.
- Flutter direct reads succeed only for exact approved paths/query shapes and only for permitted owners/participants.
- Flutter client business writes are denied.
- Nested Booking/Chat subcollections have explicit positive/negative rule tests.
- Private media cannot be downloaded without a permitted owner/participant and a valid access flow.
- Short-lived signed URL access expires as designed; renewal re-checks authorization.
- FCM/Admin/service-account secrets cannot be found in Flutter source/build assets or Git history.
- Test suite uses isolated emulator/test data and does not rely on production users or data.
- No security bypass requires enabling Firebase Blaze or billing.

## 12. Change traceability

- **Architecture v1.0.1 EN:** Sections 3–4, 6, 7, 12, 14, 17, 18.6–18.8, 19, 20, and 21.
- **SRS v2.1:** Sections 3, 12, 15, and requirements concerning authentication, booking privacy, client/backend access, and push.
- **MVP Scope Baseline v1.1:** Sections 13–15, especially the no-billing and client/backend credential boundaries.
- **Task Board v1.2:** `SH-SEC-01`, `TEST-SEC-01`, `SH-API-01`, `SH-API-02`, related capability/integration WBS.
- **Handoff v1.0.1:** Security Rules Emulator Gate, API Capability Gate, and release evidence requirements.
