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
| `bookingChats/{bookingId}/messages/{messageId}` — Realtime messages | Active Customer or Service Provider who matches both role-specific Booking ownership and `participantAccountIds`; a `BookingChat` root exists (created atomically on acceptance) and the Booking is Accepted or terminal. Stored message must exactly match the safe Message projection (`messageId`, `senderRole`, `text`, `createdAt`). | Deny all. | Non-participant, missing Booking/chat root, pre-acceptance state, unsafe/extra message fields, or any write. |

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

1. **Account fixture mismatch:** Rules use the account shape written by the current registration implementation (`firebaseUid`, lower-case `role`, `status: "active"`; mapping `accountId`). The SH-DB seed fixture still uses `accountState: "Active"` and title-cased roles, so these shared seed accounts are not used as Rules identity fixtures. The security test suite seeds identities in the production-writer shape.
2. **Customer Booking reads and embedded address:** SRS v2.1 FR-BOOK-007 requires full-address access for the associated Provider; FR-BOOK-010 and NFR-PRIV-001 limit Booking/address access to the associated parties but do not explicitly grant the Customer the embedded full-address field. Architecture v1.0.1 §12.3 says that full address is visible only to the relevant Provider. However, Architecture §18.4 and the approved direct-read path specify Customer reads of whole Booking documents, while the address snapshot is embedded in Booking. Rules cannot redact a field from a document. Customer Booking reads therefore remain denied until the Project Owner / Technical Lead decides whether to change that direct-read path or approve a data projection/schema change.
3. **Dependency acceptance records:** SH-DB-01 emulator/query/index evidence and SH-API-01 contract validation are present in merged PRs. The current `OPEN_DECISIONS.md` still records SH-DB field-catalogue/Owner closure and API capability-owner/Flutter agreement as pending. Those code paths were not used to block independently implementable rules, but the respective gates cannot be reported closed without updated canonical evidence.
4. **Discovery query shape:** Rules restrict Discovery to active accounts and card-only document keys, but Firestore Rules do not expose every client `where` and `orderBy` clause for exact allowlist comparison. The security reviewer must confirm the card-only exposure is acceptable or identify an approved enforcement mechanism.

## Gate status

`firestore.rules` implements Discovery reads, active Provider reads of their own Booking documents, and safe participant Chat message reads. It denies Customer Booking reads, all other paths, and all client writes. The Firestore Emulator suite passes 8 positive/negative cases; Backend identity/role/owner/participant/state helpers pass 11 unit cases. The Security Gate still requires the Customer Booking/address decision, formal dependency/gate records, and human security review. Protected direct-read integration remains gated on `docs/agent/QUALITY_GATES.md`.
