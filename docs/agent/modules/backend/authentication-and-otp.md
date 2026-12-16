# Backend Module Context — Authentication & OTP

**Status:** Available — derived implementation guidance  
**Baseline date:** 08 December 2026  
**Canonical sources:** Architecture v1.0.1 EN; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1

> This file explains the approved module boundary and behavior. It does not freeze API routes, DTOs, Firestore collections, or an implementation sequence that the canonical sources leave open.

## 1. Purpose and ownership

The Authentication & OTP module owns:

- Email-verification OTP issuance, resend, verification, expiry, attempt limits, and single-use lifecycle.
- Password-reset OTP issuance and verification.
- Coordination of Firebase Authentication account operations with the application-account lifecycle.
- The approved email-provider adapter boundary and safe delivery/error handling.

It does **not** own:

- Firebase ID-token verification or per-request authorization; those belong to Identity & Access.
- UserAccount, CustomerProfile, ProviderProfile, or default-address data; those belong to Accounts & Profiles.
- Flutter screens, Bloc/Cubit state, or client-side session presentation.
- General email campaigns, marketing messages, or phone-number OTP.

## 2. Approved authentication model

- Firebase Authentication is the credential and session identity system for email/password sign-up and sign-in.
- The Android app communicates with Firebase Authentication for sign-up/sign-in. Flask coordinates domain-account creation and the custom email-verification/password-reset flows.
- Flask uses the Firebase Admin SDK for the required trusted Firebase account operations. Admin SDK credentials and any privileged credentials remain Backend-only.
- OTP issuance and verification are implemented by Flask; do not silently replace this with Firebase's built-in email-action flow or a client-generated code.
- The registration flow creates a UserAccount and exactly one matching role profile in the PendingVerification state. Application access remains blocked until email verification succeeds.
- The registered email address is fixed after registration. Phone number is optional and is not an authentication or verification channel in the MVP.

**Sequencing caution:** The architecture records the intended components and PendingVerification lifecycle, but explicitly leaves complete Firebase Auth ↔ UserAccount synchronization and detailed signup/verification sequencing as implementation work. Do not invent a route order, rollback policy, or recovery sequence. Specify and test it as part of the Auth implementation and the API contract.

## 3. Approved OTP policy

The same policy applies independently to the two permitted purposes:

| Policy | Approved value |
|---|---|
| Purpose | Email Verification or Password Reset; purposes must remain separate |
| Format | Six numeric digits |
| Validity | Five minutes |
| Use | Single use |
| Resend | Available after 60 seconds |
| Sending limit | Maximum five messages per hour per email address and purpose |
| Verification attempts | Maximum five attempts per code |
| New code | Issuing a new code invalidates the previous code for that same purpose |
| Exhausted attempts | Invalidate the challenge; require a new challenge |
| Phone OTP | Not in MVP |

The policy is not permission to weaken abuse controls. Enforce the limits server-side; a Flutter countdown or disabled button is only a user-experience aid.

### 3.1 OTP storage and delivery

Approved technical direction:

- Generate custom OTPs in Flask.
- Store only a one-way HMAC/hash representation, never plaintext OTP values.
- Keep the HMAC pepper in Backend environment variables. Never place it in Flutter, Firestore documents readable by the client, source control, or logs.
- Send through an email-provider adapter. Brevo is the initial provider selected for integration testing.
- Do not log OTP values, passwords, reset credentials, Firebase tokens, or provider secrets. Log only safe operational metadata needed to diagnose delivery and verification outcomes.

Brevo sender/domain verification, deliverability, rate-limit behavior, and free-tier suitability are **not verified** by the architecture selection. The email PoC must provide evidence before relying on live delivery.

## 4. Registration and verification behavior

The business behavior must satisfy this sequence without assuming unapproved endpoint names:

1. Collect full name, email, password, password confirmation, one fixed role, optional phone, and the Customer Default Address when registering as Customer.
2. Use Firebase Authentication for the email/password identity. Coordinate the Firebase UID with the application account through trusted Backend logic.
3. Create the UserAccount and exactly one matching CustomerProfile or ProviderProfile in PendingVerification, according to the approved domain model.
4. Issue an Email Verification OTP through Flask using the approved OTP policy.
5. Verify the submitted code on the Backend. Reject expired, incorrect, already-used, superseded, or rate-limited challenges.
6. On successful verification, complete the approved verification/account synchronization state change. Only then may the account enter protected application flows.
7. Do not treat a successful Firebase sign-in by itself as proof that the application account is verified and authorized.

The precise transaction boundary and compensation/recovery behavior across Firebase Authentication, Firestore, and email delivery remain implementation details. Define them explicitly and test partial failures; do not claim cross-service atomicity.

## 5. Sign-in behavior and throttling

- Sign-in uses email address and password only.
- Phone-number sign-in and phone-number OTP are excluded.
- Keep email/password sign-in directly on the Firebase Authentication client SDK. Firebase-managed abuse protection governs throttling and any temporary rejection or retry guidance.
- The MVP does not promise a fixed failed-attempt threshold, time window, progressive-delay sequence, or permanent-lockout behavior. Do not add a parallel Backend counter or a UI-only delay as a substitute for Firebase-managed protection.
- Display Firebase Auth errors/retry guidance without exposing sensitive implementation details or weakening protected API authorization.

## 6. Password-reset behavior

- Recovery uses a numeric OTP delivered to the registered email address.
- Password Reset is a distinct OTP purpose from Email Verification; limits and invalidation must be scoped by email and purpose as approved.
- After a valid Password Reset OTP, the user enters and confirms the new password in the same flow.
- Flask performs the password reset through Firebase Admin SDK only after successful OTP validation.
- Do not expose whether a submitted email belongs to an account in a way that creates an account-enumeration leak. The exact public response wording and timing controls must be defined in the API/security contract.

Password policy follows SRS v2.1: minimum eight characters, supports at least 64 characters, and no mandatory character-composition rules. Do not add arbitrary uppercase, digit, or symbol requirements.

## 7. Failure and security requirements

Handle and test at least:

- Invalid, expired, already-used, superseded, and exhausted OTP challenges.
- Resend too early and hourly send-limit exhaustion.
- Wrong-purpose OTP use (for example, Password Reset code submitted for Email Verification).
- Email provider timeout, rejection, and delivery failure without leaking the code.
- Firebase Auth operation failure, account synchronization failure, and partial registration recovery.
- Repeated sign-in failures and Firebase Auth temporary rejection/error responses are handled without inventing a local delay sequence.
- A Firebase-authenticated but PendingVerification account attempting to enter protected application paths.

Do not silently convert a delivery failure into successful verification, or a Firebase identity into a complete application account.

## 8. Contracts and persistence status

**Open / not frozen:**

- Authentication endpoint paths, HTTP methods, request/response DTOs, public error envelope, and exact validation catalogue.
- OTP challenge physical schema, identifiers, indexes, transaction strategy, cleanup/retention mechanism, and rate-limit counter storage.
- Exact sequencing and recovery/compensation for Firebase identity creation, UserAccount/profile creation, OTP delivery, and verification.
- Exact Firebase-managed throttling thresholds and timing are provider-controlled and are not an MVP contract; the app must preserve Firebase Auth responses.
- Brevo sender configuration, delivery evidence, limits, and free-tier suitability.

These items are governed by SH-API-01, the detailed technical design work, and the relevant PoC/gates. Do not create a guessed schema or endpoint inventory in this module context. Check [OPEN_DECISIONS.md](../../OPEN_DECISIONS.md) and [QUALITY_GATES.md](../../QUALITY_GATES.md).

## 9. Dependencies and adjacent contexts

- **Identity & Access:** validates Firebase ID Tokens and blocks unverified application accounts from protected access.
- **Accounts & Profiles:** creates and owns UserAccount and the matching role profile.
- **Email provider adapter:** transports OTP email; Brevo remains subject to PoC.
- **Flutter Authentication & Onboarding:** renders sign-up, OTP, sign-in, and reset journeys. It must not decide verification or authorization locally.
- **Cross-cutting API and Firebase/Security contexts:** own shared request contract and Firebase/Rules integration guidance.

Read [identity-and-access.md](identity-and-access.md) and [accounts-and-profiles.md](accounts-and-profiles.md) whenever the task crosses their ownership.

## 10. WBS and verification map

Relevant Task Board items:

- SH-BE-01 — Backend foundation prerequisite.
- SH-API-01 — API contract prerequisite; authentication DTOs and errors must match the frozen contract.
- POC-EMAIL-01 — Brevo delivery proof.
- BE-AUTH-01 — registration OTP, OTP verification/account creation, sign-in integration, and password-reset lifecycle.
- INT-AUTH-01 — integrated registration, verification, account creation, sign-in, and password-reset journey.
- FL-AUTH-01 — matching Flutter journeys.
- TEST-SEC-01 — authorization and Security Rules positive/negative coverage.

Use the current Task Board for the single human Owner, dependencies, deliverables, acceptance criteria, and status. The presence of this context file is not evidence that any WBS item or external-service PoC has passed.

Minimum Auth test coverage includes valid, expired, reused, incorrect, wrong-purpose, resend-limited, attempt-limited, send-rate-limited, Firebase-failure, and pending-verification cases. Live inbox delivery is verified separately from unit/API tests.

## 11. Source traceability

- Architecture v1.0.1 EN: Sections 4–7, 9.1, 12, 14, and the authoritative technical-decision update in Section 17.
- SRS v2.1: Section 3; FR-AUTH-001 through FR-AUTH-010; relevant account/profile and security requirements.
- MVP Scope Baseline v1.1: Section 3.
- Task Board v1.2: SH-BE-01, SH-API-01, POC-EMAIL-01, BE-AUTH-01, FL-AUTH-01, INT-AUTH-01, TEST-SEC-01.
- Handoff v1.0.1: Open Items Register and acceptance/evidence requirements.

