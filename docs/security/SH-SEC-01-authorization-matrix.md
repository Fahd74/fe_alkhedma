# SH-SEC-01 Authorization Matrix

**Status:** Draft — partial Rules implementation; remaining paths and security-gate evidence pending
**Human Owner:** Ramez
**Purpose:** Trace the approved direct Firestore read paths and Backend authorization responsibilities without introducing a new data schema or changing product policy.

This matrix is derived from Architecture v1.0.1, Sections 12.3 and 18.2–18.7, the SH-API-01 `x-direct-read-paths` contract, and the SH-SEC-01 record in `docs/agent/TASK_REGISTER.md`. It does not claim that Firestore Rules or the Security Gate are complete.

## Shared enforcement rules

| Boundary | Required decision |
|---|---|
| Unlisted Firestore path | Deny client read and write. |
| Client write to listed paths | Deny. Client business changes go through Flask. |
| Client identity | Derive Firebase UID from the authenticated Firebase request; never trust a client-supplied UID, account ID, role, or account state. |
| Application identity | Resolve Firebase UID to the internal Account ID through the approved mapping, then load the authoritative UserAccount role and account state. PendingVerification accounts cannot access protected application resources. |
| Backend authorization | Independently verify the ID Token and check account existence/state, trusted role, resource ownership or Booking participation, current Booking state, and field visibility. Firestore Rules do not replace these checks. |
| Nested paths | Authorize each nested Booking or Chat path explicitly; parent-document access does not grant child access. |

## Direct Firestore read matrix

| Resource / operation | Permitted actor and constraints | Client writes | Required negative cases |
|---|---|---|---|
| `providerDiscoveryEntries/{providerId}_{governorateId}` — Discovery cards | Authenticated active Customer or Service Provider resolved through `firebaseUidMappings` and `userAccounts`; document keys are restricted to the Architecture's card-only projection. The approved query behavior remains the SH-API-01/Discovery contract. | Deny all. | Unauthenticated, missing/mismatched account mapping, non-active account, unsupported role, extra/private projection fields, or any write. |
| `bookings/{bookingId}` — Customer active list | Authenticated, eligible Customer; `customerAccountId` equals the caller's internal Account ID; status is Pending, Clarification, Accepted, On The Way, or In Progress; order by `latestActivityAt` descending then document ID. | Deny all. | Other Customer, Provider, unrelated account, unapproved status, or query without the caller constraint. |
| `bookings/{bookingId}` — Provider requests | Active Service Provider; `providerAccountId` equals the caller's internal Account ID; status is Pending or Clarification; order by `latestActivityAt` descending then document ID. Rules enforce Provider ownership and the approved persisted-status set; query ordering remains a client contract. | Deny all. | Other Provider, Customer, unrelated account, unknown status, or query without the caller constraint. |
| `bookings/{bookingId}` — Provider schedule | Active Service Provider; `providerAccountId` equals the caller's internal Account ID; status is Accepted, On The Way, or In Progress; constrain to the selected calendar view. Rules enforce Provider ownership and the approved persisted-status set; the selected calendar range remains a query contract. | Deny all. | Other Provider, Customer, unrelated account, unknown status, or query without the caller constraint. |
| `bookings/{bookingId}` — Booking history | Provider participant only in the current Rules implementation; `providerAccountId` equals the caller's internal Account ID; terminal status is Completed, Cancelled, or Rejected. Customer history remains denied pending the address-visibility decision. | Deny all. | Non-owner, Customer, unknown status, or query without the caller constraint. |
| `bookingChats/{bookingId}/messages/{messageId}` — Realtime messages | Authenticated Customer or Service Provider who is a participant in the parent Booking; Chat availability follows the Booking-owned eligibility contract. | Deny all. | Non-participant, missing/unavailable Booking relationship, or caller-supplied participant identity. |

## Backend authorization matrix

| Operation class | Required checks before application work |
|---|---|
| Any protected request | Verify the Firebase ID Token; resolve its UID to the authoritative UserAccount; reject missing, invalid, or PendingVerification accounts; use the stored role and account state, never client-supplied values. |
| Role-scoped capability | Confirm the stored Customer or Service Provider role is permitted for the operation. No Admin role or role-switch path is allowed in the MVP. |
| Booking or Chat access | Load the resource through the owning module and verify the authenticated internal Account ID is the allowed Customer or Provider participant. Check current Booking-owned state/eligibility for the requested action. |
| Booking address or counterpart identity | Return only fields permitted to the caller by the approved privacy rules; exclude private email/phone from counterpart projections. Do not use arbitrary caller-supplied Account IDs for identity lookup. |
| Business-changing operation | Keep the write in Flask and enforce the owning module's validation, ownership, participant, state, transaction, `expectedVersion`, and `Idempotency-Key` rules as applicable. |

## Unresolved implementation blockers

These are intentionally left unresolved; this matrix does not choose a new contract.

1. **Account fixture mismatch:** Rules follow the live registration writer's concrete account shape (`firebaseUid`, lower-case `role`, and `status: "active"`) and mapping shape (`accountId`). The SH-DB seed fixture still uses `accountState: "Active"` and title-cased roles, so it cannot serve as a Rules identity fixture until SH-DB-01 reconciles the fixture with the registration writer. SH-DB-01's field catalogue and Owner acceptance remain open in `docs/agent/OPEN_DECISIONS.md`.
2. **Booking address visibility:** SRS v2.1 FR-BOOK-007 says the Provider sees the full service address upon request, while SRS NFR-PRIV-001 describes Booking details and full addresses as accessible to both associated participants. Architecture v1.0.1 Section 12.3 says the full Booking address is available only to the relevant Provider. The approved direct-read paths permit Customer reads of whole Booking documents, where the address is embedded. Firestore document Rules cannot redact an embedded field, so Customer Booking reads remain denied pending an explicit Project Owner / Technical Lead decision on this exposure.
3. **Chat document schema:** The direct-read path and response DTO are identified, but the exact stored ChatMessage fields and projection are not frozen in the database design. Chat reads remain denied until the storage shape can be checked for private or unapproved fields.
4. **Dependency acceptance and API gate:** SH-DB-01 query/index evidence and SH-API-01 baseline validation are present in merged PRs, but their Owner acceptance and capability-level API review are still pending. The relevant gate is not marked passed in `OPEN_DECISIONS.md`.
5. **Discovery query shape:** Rules can restrict the Discovery path and stored card fields, but Firestore Rules do not expose every client `where` and `orderBy` clause for exact allowlist comparison. The security reviewer must confirm that active-account access to card-only documents is acceptable under the approved Discovery query contract or identify an approved enforcement mechanism.

## Gate status

`firestore.rules` currently implements the Discovery card read and active Provider reads of their own Booking documents; it denies Customer Booking reads, Chat, every other path, and all client writes. Emulator positive/negative evidence and Backend authorization test helpers remain outstanding; this partial Rules file does not pass the Security Gate. Protected direct-read integration remains gated on `docs/agent/QUALITY_GATES.md`.
