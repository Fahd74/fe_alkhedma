# Backend Module Context — Identity & Access

**Status:** Available — derived implementation guidance  
**Baseline date:** 08 December 2026  
**Canonical sources:** Architecture v1.0.1 EN; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1

> This file defines the approved trust and authorization boundary. It does not freeze a Firestore Rules implementation, authorization matrix file format, API error schema, or physical account schema.

## 1. Purpose and ownership

Identity & Access owns:

- Verification of Firebase ID Tokens on protected Backend requests.
- Resolution of the authenticated Firebase identity to the application's UserAccount.
- Loading the authoritative application role and account-verification state.
- Shared authentication context and authorization decisions based on role, resource ownership, booking participation, and current business state.
- The reference authorization matrix and enforcement integration at relevant application/domain boundaries.

It does **not** own:

- Issuing or verifying email/password OTP challenges; Authentication & OTP owns those flows.
- UserAccount and role-profile data lifecycle; Accounts & Profiles owns those records.
- Booking eligibility or lifecycle rules; Booking remains the sole owner of Booking state and its transition rules.
- Flutter-side route guards as a replacement for Backend authorization.

## 2. Identity layers — do not conflate them

The system has two related but distinct identity layers:

1. **Firebase identity:** Firebase Authentication establishes the credential/session identity. A Firebase ID Token is presented to Flask over HTTPS for protected requests.
2. **Application identity:** The Backend independently validates that token, resolves its Firebase UID to the UserAccount, and reads the authoritative application role and account state from the account record.

A token proves an authenticated Firebase identity; it does not, by itself, prove that the account has completed email verification, that the account has a valid application profile, or that the caller may access a particular resource.

Do not trust role, account ID, verification state, ownership, or booking participant claims supplied by Flutter as the authorization source. Resolve and validate them server-side.

## 3. Protected Backend request flow

For a protected request, the architecture-approved flow is:

1. Flutter sends its Firebase ID Token to the Flask HTTPS API.
2. A trusted Backend verifier validates the token using the Firebase server-side integration.
3. Resolve the authenticated Firebase UID to the application's UserAccount.
4. Load role and account-verification state from the authoritative account record.
5. Reject protected application access while the account is PendingVerification.
6. Build a trusted request context for the authenticated account.
7. Apply role-based authorization together with resource ownership, booking-participant, and current business-state checks.
8. Invoke the relevant Application Service; its Domain module enforces its own invariants. Return the committed result through the API contract.

The above is the trust sequence, not a promise that all checks live in one middleware function. Keep responsibilities testable and apply authorization at the appropriate application/service boundary. Controllers remain thin.

**Failure behavior:** Unauthenticated, unverified, missing-account, wrong-role, non-owner, non-participant, and invalid-state requests must fail closed. Do not infer exact status codes or response bodies from this context; SH-API-01 owns the common error contract.

## 4. Authoritative role and account state

- The Backend obtains the authoritative application role from the Firestore UserAccount record after independently validating the Firebase ID Token.
- MVP roles are Customer and Service Provider only.
- Each account has exactly one fixed role and exactly one matching role profile. Role is immutable after registration.
- Application access is blocked until mandatory email verification succeeds.
- Do not create an Admin role or an administration bypass for the MVP.
- Role/profile consistency is an account invariant; Identity & Access consumes it and Accounts & Profiles owns its data lifecycle.

Do not rely solely on a Firebase custom claim or a client-provided role field unless that mechanism is explicitly approved and reconciled with the authoritative UserAccount role. The approved architecture source identifies UserAccount as the application-role authority.

## 5. Authorization model

Authorization combines all applicable dimensions; passing one check does not imply passing the others.

| Dimension | Question the Backend must answer |
|---|---|
| Authentication | Is the Firebase ID Token valid for this protected request? |
| Account state | Does the corresponding UserAccount exist and is it beyond PendingVerification? |
| Role | Is this role allowed to invoke the capability? |
| Ownership | Does the authenticated account own the target resource where ownership is required? |
| Participation | Is the account an authorized participant in this Booking/Chat/address context? |
| Business state | Does the current state permit this actor and action? |
| Field visibility | Is the requested field safe to return to this particular caller? |

Use a central authorization matrix as the reference standard, implemented at the relevant Domain/Application boundaries. The exact matrix artifact, every resource/action row, and any field-level exceptions must be completed and tested under the security work; this context does not invent missing matrix entries.

### 5.1 Resource-specific rules

- Booking, Chat, and booking-address access must enforce the approved role and participant/ownership constraints.
- The Customer and relevant Provider may read their Booking's complete document, including the full address snapshot; all other accounts are denied.
- Customer and Provider phone numbers are private and must not be displayed to other users.
- A role-valid user is not automatically authorized for every resource owned by that role.
- Booking's owner module decides state eligibility. Identity & Access must not duplicate or redefine Booking transitions.

## 6. Firestore client access boundary

The architecture is hybrid; it is not “all reads direct” and not “all data through Flask.”

- Flutter may use the Firestore SDK only on explicitly approved read/listener paths where Security Rules can enforce the intended access.
- Flutter must not perform business-changing Firestore writes. Business commands go through Flask HTTPS APIs.
- Firestore Security Rules must enforce the approved direct-read allowlist, role/resource ownership, Booking/Chat participant restrictions, and privacy boundaries.
- Flask independently validates Firebase identity, application role, account state, ownership, participation, and business state. Firestore Rules do not replace Backend authorization.
- No Firebase Admin SDK/service-account credential or other privileged Firebase credential belongs in the Flutter app.

Do not add a new direct-read path because it is convenient. First document its data exposure/query shape, prove Rules can enforce it, and pass the Security Gate.

## 7. Security implementation and gate status

**Implementation / evidence still required:**

- Complete authorization matrix for role, resource, action, participant, state, and field visibility.
- Executable Firestore Security Rules for every permitted direct client read/listener path.
- Emulator positive and negative test coverage, including query-compatible constraints.
- Backend tests for invalid token, PendingVerification, missing/mismatched account, wrong role, ownership, participant, and state denial.
- Proof that no privileged credential is present in Flutter or committed to Git.
- A reviewable mapping from each direct Firestore read path to its rule and test case.

The Handoff v1.0.1 records Firestore Rules + Emulator coverage as open in its 07 December 2026 snapshot. Re-check current evidence before treating the gate as passed.

Consult [QUALITY_GATES.md](../../QUALITY_GATES.md), [OPEN_DECISIONS.md](../../OPEN_DECISIONS.md), and [ARCHITECTURE_GUARDRAILS.md](../../ARCHITECTURE_GUARDRAILS.md). Security Rules are not approved merely because a rules file compiles; positive and negative Emulator evidence is required.

## 8. Contracts and persistence status

**Open / not frozen:**

- Complete API authentication middleware contract and exact error envelope/status mapping.
- Final Firestore collection/field/index mapping and executable Rules.
- Authorization matrix implementation format and complete resource/action coverage.
- Token verification configuration and operational handling details beyond the approved Firebase ID Token verification requirement.
- Exact UserAccount lookup schema and account synchronization recovery behavior.
- Any additional App Check or client-integrity control; Architecture v1.0.1 treats these as candidates for evaluation, not approved MVP requirements.

Do not invent collection names, custom claims, database fields, middleware class names, endpoint paths, or additional security products. Resolve detailed technical choices through the relevant WBS and Project Owner/Technical Lead approval where required.

## 9. Dependencies and adjacent contexts

- **Authentication & OTP:** produces the verified account lifecycle; this module consumes the resulting account state.
- **Accounts & Profiles:** owns UserAccount and matching role-profile records; this module reads authoritative identity/role state.
- **Booking:** owns Booking authorization eligibility and current status rules.
- **Chat:** uses Booking eligibility and participant checks.
- **Cross-cutting Firebase and Security:** direct-read allowlist, Rules, Emulator, token integration, and security test practices.
- **Cross-cutting API contracts:** shared auth header, error envelope, and protected endpoint conventions.

Read [authentication-and-otp.md](authentication-and-otp.md) and [accounts-and-profiles.md](accounts-and-profiles.md) for adjacent ownership.

## 10. WBS and verification map

Relevant Task Board items:

- SH-API-01 — common API contract and error behavior.
- SH-DB-01 — approved query/index foundation and test fixtures.
- SH-SEC-01 — Firestore Rules and authorization matrix implementation.
- BE-AUTH-01 and BE-ACCOUNT-01 — protected auth/account capability paths.
- TEST-SEC-01 — positive/negative Security Rules and authorization test suite.
- INT-AUTH-01 — integrated verified Customer and Provider journeys.

Use the current Task Board for the single human Owner, dependencies, deliverables, acceptance criteria, and status. Do not infer completion from this context or from a successful Firebase sign-in alone.

## 11. Source traceability

- Architecture v1.0.1 EN: Sections 4–7, 9.1, 12, 14, 17, and the data/access mapping sections.
- SRS v2.1: Section 3; FR-AUTH-002, FR-AUTH-004, FR-AUTH-005, FR-AUTH-007, FR-PROF-007, and account/profile privacy requirements.
- MVP Scope Baseline v1.1: Sections 2–3.
- Task Board v1.2: SH-API-01, SH-DB-01, SH-SEC-01, BE-AUTH-01, BE-ACCOUNT-01, TEST-SEC-01, INT-AUTH-01.
- Handoff v1.0.1: Open Items Register and Security Gate evidence requirements.
