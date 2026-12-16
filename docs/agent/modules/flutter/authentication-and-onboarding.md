# Flutter Feature Context — Authentication & Onboarding

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation context; approved behavior is defined by SRS v2.1 and Architecture v1.0.1. API contract details and identity synchronization implementation remain open.  
**Canonical sources:** SRS v2.1 Section 3 and Appendix E; Architecture v1.0.1 EN Sections 5, 12, 19–21; Task Board v1.2; Backend contexts for Authentication & OTP and Identity & Access; cross-cutting API Client & Contracts and Firebase & Security.

> This is the Flutter presentation/application boundary. It does not replace Backend Authentication & OTP or Identity & Access, and it does not make the client authoritative for verification, role, account state, OTP policy, or authorization.

## 1. Purpose and ownership boundary

This feature owns the Arabic RTL user journeys and client-side state for:

- Customer and Service Provider registration.
- Email OTP verification.
- Email/password sign-in.
- Email OTP password recovery.
- Navigation between public onboarding screens and the authenticated application shell.
- Displaying authentication/session, validation, loading and error states.

The Backend owns OTP issuance/verification, password-reset operations, Firebase identity/account coordination and the authoritative account role/status. Firebase Authentication client SDK owns ordinary email/password sign-in and token refresh as specified in Architecture.

This feature does not own Customer profile maintenance after onboarding, Provider setup, authorization rules, email delivery, OTP storage or privileged Firebase administration.

## 2. Approved MVP behavior

### 2.1 Registration

Collect the SRS-required registration inputs:

- Full name.
- Email address.
- Password and password confirmation.
- Exactly one selected account role: Customer or Service Provider.
- Optional phone number.
- For a Customer, the required Default Address as part of Customer registration.

Validate required input and password confirmation in the UI for usability, but repeat all security/business validation on the Backend.

The selected role is fixed after account creation. No Admin role, role switching or later role-conversion flow exists in the MVP.

The optional phone number is not a sign-in identifier, does not trigger phone OTP, and must remain private from other users.

### 2.2 Email verification

- Email verification by numeric OTP is mandatory after registration.
- The user must not enter protected application flows before verification succeeds.
- Show the code-entry, resend, expiry, invalid-code and retry states.
- A verification screen or locally cached flag is not proof of verification; use the Backend's authoritative result/session/account state.
- Email-verification OTP and password-reset OTP are separate purposes. Do not reuse one purpose's code for the other.

Provider verification/approval is not part of MVP. Do not confuse the mandatory email verification step with the excluded Provider verification feature.

### 2.3 Sign-in

- Sign-in uses email address and password only.
- Use the Firebase Authentication client SDK for ordinary sign-in and token refresh.
- Do not introduce phone-number sign-in or phone OTP.
- After successful client SDK authentication, protected API requests attach the Firebase ID Token through the shared API client.
- The Backend independently validates the ID Token and resolves the authoritative UserAccount, role and account state before granting access.
- A Firebase-authenticated but unverified/ineligible account must not gain protected application access.

### 2.4 Password recovery

- Request a numeric OTP sent to the registered email address.
- Verify the password-reset OTP through the Backend.
- After successful verification, collect the new password and confirmation and submit the approved reset operation.
- Password-reset OTP verification and password update belong to the Backend custom flow, not a client-only password-reset shortcut.
- Do not reveal whether an arbitrary email belongs to an account through overly specific public error messages.

### 2.5 Password requirements

- Minimum 8 characters.
- Maximum supported length must be at least 64 characters.
- No mandatory uppercase/lowercase/digit/symbol composition rules.
- Confirm password equality in the UI; do not treat confirmation as a separate credential or persist it.
- Do not log, cache or place passwords in local application tables, analytics or crash reports.

### 2.6 Firebase-managed sign-in protection

Email/password sign-in remains a direct Firebase Authentication client SDK operation. Firebase manages abuse throttling and any temporary rejection/retry guidance; the MVP promises no fixed attempt threshold, time window, progressive-delay sequence, or permanent-lockout policy. Render Firebase Auth errors clearly and do not introduce a UI-only security timer or parallel Backend sign-in counter. App Check is not an MVP requirement.

## 3. Approved OTP policy

The approved project OTP policy is:

| Control | Policy |
|---|---|
| Format | Six numeric digits. |
| Expiry | Five minutes. |
| Resend interval | At least 60 seconds between sends for the same email/purpose. |
| Send rate | Maximum five emails per hour per email address and purpose. |
| Verification attempts | Maximum five attempts per issued code. |
| Single use | A successfully used code cannot be reused. |
| Superseding | Issuing a new code invalidates the previous code for that same purpose. |
| Purpose separation | Registration email verification and password reset use separate purposes and independent validity/rate-limit state. |

Backend enforcement is authoritative. The Flutter UI may display a resend countdown and disable the resend control during the allowed interval, but the Backend must reject early/excessive requests even if the client is modified or bypassed.

Never store OTP values in Drift, SharedPreferences, local drafts, analytics, logs, crash reports or screenshots used as test artifacts. Only transient UI input is needed for code entry; clear it after success or when leaving the flow.

## 4. Architecture and request boundaries

### 4.1 Client and Backend responsibilities

| Operation | Owner / path |
|---|---|
| Email/password sign-in | Firebase Authentication client SDK. |
| Firebase ID Token acquisition/refresh | Firebase Authentication client SDK. |
| Registration OTP issue | Flask Backend custom OTP endpoint; Brevo is the initial delivery candidate. |
| OTP verification and account/profile creation | Flask Backend custom Auth/Accounts flow. |
| Password-reset OTP issue and validation | Flask Backend custom OTP flow. |
| Password update after OTP validation | Flask Backend using its approved Firebase Admin integration. |
| Protected app access | Backend validates ID Token and authoritative UserAccount role/status. |
| Protected API request token attachment | Shared Flutter API client/interceptor. |

Do not bundle Firebase Admin/service-account credentials, Brevo secrets or other privileged credentials in Flutter source or build assets.

### 4.2 Initial endpoint inventory

Architecture v1.0.1 Section 19.3 currently records this initial endpoint inventory under the /api/v1 prefix:

| Method | Path | Purpose |
|---|---|---|
| POST | /auth/registration-otp | Request registration email-verification OTP. |
| POST | /auth/register | Verify OTP and create account/profile. |
| POST | /auth/password-reset-otp | Request password-reset OTP. |
| POST | /auth/password-reset | Verify OTP and set the new password. |

These are initial route descriptions, not proof that the complete DTOs, field validation, error codes or registration compensation behavior are frozen. Follow SH-API-01 and the Backend Auth module before wiring a final request model.

### 4.3 Protected session and routing

- Keep the public onboarding/authentication route group separate from the authenticated application route group.
- Route to the correct Customer or Provider experience only after the authoritative account/role state is available.
- Do not derive role from a screen argument, local storage value or untrusted client request.
- On token expiry/revocation or 401 response, follow the shared session/error policy; do not silently keep displaying protected data as if the session remains valid.
- Do not persist credentials or privileged session material in custom local feature tables.
- Account logout/cache retention is governed by the shared Offline context; do not independently clear or retain encrypted disk data beyond the approved policy.

## 5. Account model and onboarding handoff

- One UserAccount represents the shared identity/account.
- Each account has exactly one fixed role: Customer or Service Provider.
- The account has only the matching role-specific profile.
- Shared identity/basic data such as name and profile picture belongs to UserAccount.
- Customer-specific default address belongs to CustomerProfile as the approved Value Object.
- Provider-specific bio/experience belongs to ProviderProfile; it is not part of this Customer/Authentication feature.
- The Customer Default Address is required during Customer registration. Follow the Customer Profile context for its fields and later maintenance.
- Provider service, coverage and schedule setup occurs in Provider Management after account onboarding; it is not a provider-verification gate.

The exact atomic sequencing/compensation behavior between Firebase Auth account creation, email verification, UserAccount creation and role-profile persistence remains open implementation work. Do not invent whether a Firebase user is created before or after OTP verification, what cleanup happens on partial failure, or how a retried registration reconciles partial state. Resolve this through the Backend Auth/Accounts design and API contract before implementation.

## 6. Flutter structure and UI state guidance

Follow the existing Flutter foundation and repository conventions:

- Feature-scoped presentation/state/data boundaries under the approved Flutter architecture.
- Bloc/Cubit for registration, OTP, sign-in and password-reset state transitions.
- Repository/Use Case boundaries for Backend API calls and Firebase Auth SDK operations.
- Shared API client for protected request headers, response mapping and typed errors.
- Approved Design System fields, buttons, dialogs, loading/error components and navigation.
- Arabic-only content and RTL layout; do not create an English/Arabic language picker for this MVP.

Keep screen state explicit. At minimum, distinguish:

- Idle/form editing.
- Submitting/request in progress.
- OTP sent and awaiting entry.
- Resend temporarily unavailable/countdown.
- Verification success.
- Invalid/expired/reused code.
- Rate-limited/temporarily delayed.
- Network/server failure with safe retry.
- Authenticated but account/session state still being resolved.
- Completed onboarding and permitted route selection.

Do not encode Backend business state in ad hoc widget booleans if a repository/Use Case/Bloc state is needed. Avoid duplicate OTP sends during repeated taps or navigation transitions; the Backend remains the final abuse-control boundary.

## 7. Security and privacy

- Do not request phone OTP, phone verification or phone-number sign-in.
- Do not expose private phone/email data on public or cross-user views.
- Do not trust role/status/account ID supplied by the client.
- Do not let an unverified account access protected resources.
- Do not store OTP/password/token/secret data in local application persistence.
- Avoid detailed account-enumeration errors on public OTP/password-recovery screens.
- Backend must enforce OTP expiry, rate limits, single-use, invalidation and verification-attempt counts.
- Auth/OTP logs must never contain raw codes, passwords, tokens, provider secrets or full private request bodies.
- Do not implement client-side authorization as a replacement for Backend and Firestore Rules checks.

## 8. Testing requirements

### Widget/state tests

- Required-field validation, email formatting, password minimum length and password confirmation mismatch.
- Passwords of at least 64 characters are accepted where the UI input implementation permits.
- Role selection allows only Customer or Provider and is submitted once.
- Customer registration requires the Default Address; Provider registration is not forced to enter a Customer address.
- Optional phone is handled without phone OTP/sign-in.
- Loading, invalid input, network failure, rate-limit, OTP resend countdown, invalid/expired code and navigation states.
- OTP resend and repeated submit UI interactions do not issue accidental duplicate requests.
- Arabic RTL layout, text wrapping, keyboard/input behavior and accessible labels.

### Repository/API/Auth tests

- Firebase email/password sign-in success and failure mapping.
- ID Token attached to protected API requests by the shared API client.
- Registration OTP issue/verify and password-reset OTP issue/verify through mocked Backend APIs.
- Correct handling of 401/403 and account state/role responses.
- The app never enters protected routes for unverified or disallowed account state.
- The client does not bypass Backend OTP or password-reset validation.

### Integration/E2E

The authentication/account journey is part of INT-AUTH-01 and TEST-E2E-01. Verify Customer and Provider registration, email verification, sign-in and password reset in the isolated environment. Real inbox receipt requires the Brevo email PoC and approved test credentials; deterministic tests should otherwise use fakes.

## 9. Related WBS and gates

Relevant existing WBS IDs — verify current dependencies, Owner, status and acceptance criteria in Task Board v1.2:

- SH-FL-01 — Flutter application foundation.
- SH-API-02 — Flutter API client and integration layer.
- SH-DS-01 — Design System implementation from completed Figma.
- POC-EMAIL-01 — Brevo OTP email-delivery PoC.
- BE-AUTH-01 — Backend Authentication, OTP and password-reset lifecycle.
- BE-ACCOUNT-01 — UserAccount and role-specific profile APIs.
- FL-AUTH-01 — Flutter Authentication, onboarding and OTP screens.
- SH-SEC-01 — Firestore Security Rules and authorization matrix.
- INT-AUTH-01 — Integrated authentication and account journey.
- TEST-SEC-01 / TEST-E2E-01 — Authorization and core E2E evidence.

Do not copy Owner/status into this context. The Task Board controls allocation and acceptance.

## 10. Open implementation items

- Final request/response DTOs, validation/error codes, API examples and generated OpenAPI must be frozen through SH-API-01.
- Exact Firebase Auth ↔ UserAccount synchronization, registration/verification order, partial-failure compensation and retry recovery remain open.
- Brevo sender/domain, delivery reliability and free-tier suitability require POC-EMAIL-01; the provider is a candidate, not verified infrastructure.
- Preserve Firebase-managed sign-in protection and display its responses; do not implement a separate fixed delay policy.
- Confirm session restoration/refresh and the protected-route behavior against the shared Identity & Access contract.
- No account deletion workflow or email-change workflow is included in MVP.

Do not mark authentication complete from screen generation, mocked tests alone, or a successful Firebase sign-in. Required Backend, integration, email-delivery and authorization evidence remain separate.

## 11. Change traceability

- **SRS v2.1:** Section 3.1–3.3; Appendix E FR-AUTH-001 through FR-AUTH-010 and profile/address requirements.
- **Architecture v1.0.1 EN:** Sections 5, 12, 19.3–19.6, 20 and 21.
- **Task Board v1.2:** SH-FL-01, SH-API-02, SH-DS-01, POC-EMAIL-01, BE-AUTH-01, BE-ACCOUNT-01, FL-AUTH-01, SH-SEC-01, INT-AUTH-01, TEST-SEC-01 and TEST-E2E-01.
- **Related contexts:** Backend Authentication & OTP; Backend Identity & Access; Backend Accounts & Profiles; cross-cutting API Client & Contracts; cross-cutting Firebase & Security; cross-cutting Design System & Localization.

