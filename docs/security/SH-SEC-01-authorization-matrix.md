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
| `bookings/{bookingId}` — Customer active list | Authenticated active Customer; `customerAccountId` equals the caller's internal Account ID; status is Pending, Clarification, Accepted, On The Way, or In Progress; order by `latestActivityAt` descending then document ID. The Customer can read the complete Booking document, including its embedded full address. | Deny all. | Other Customer, Provider without matching provider ownership, unrelated account, unapproved status, or query without the caller constraint. |
| `bookings/{bookingId}` — Provider requests | Active Service Provider; `providerAccountId` equals the caller's internal Account ID; status is Pending or Clarification; order by `latestActivityAt` descending then document ID. Rules enforce Provider ownership and the approved persisted-status set; query ordering remains a client contract. | Deny all. | Other Provider, Customer, unrelated account, unknown status, or query without the caller constraint. |
| `bookings/{bookingId}` — Provider schedule | Active Service Provider; `providerAccountId` equals the caller's internal Account ID; status is Accepted, On The Way, or In Progress; constrain to the selected calendar view. Rules enforce Provider ownership and the approved persisted-status set; the selected calendar range remains a query contract. | Deny all. | Other Provider, Customer using this Provider-only query, unrelated account, unknown status, or query without the caller constraint. |
| `bookings/{bookingId}` — Customer history | Authenticated active Customer; `customerAccountId` equals the caller's internal Account ID; terminal status is Completed, Cancelled, or Rejected. Ordered history is served by the Backend API (`participantAccountIds` query); ordered direct client history lists are not supported (see SH-DB-01 query/index mapping). Full Booking/address snapshot remains readable by this participant. | Deny all. | Other Customer, wrong role, unknown status, or query without the caller constraint. |
| `bookings/{bookingId}` — Provider history | Authenticated active Provider; `providerAccountId` equals the caller's internal Account ID; terminal status is Completed, Cancelled, or Rejected; ordered history via Backend API as above. | Deny all. | Other Provider, Customer without matching customer ownership, unknown status, or query without the caller constraint. |
| `bookingChats/{bookingId}/messages/{messageId}` — Realtime messages | Active Customer or Service Provider who matches both role-specific Booking ownership and `participantAccountIds`; a `BookingChat` root exists (created atomically on acceptance) and the Booking status is exactly one of Accepted, On The Way, In Progress, Completed, or Cancelled. **Rejected has no Chat at all** (decision 20 Dec 2026, below): rejection is pre-acceptance, so no chat root or legitimate message can exist; `get` and `list` are denied even if a stray root/message document is present. Stored message must exactly match the safe Message projection (`messageId`, `senderRole`, `text`, `createdAt`). | Deny all. | Non-participant, missing Booking/chat root, pre-acceptance state (Pending, Clarification, **Rejected**), unsafe/extra message fields, or any write. |

## Backend authorization matrix

| Operation class | Required checks before application work |
|---|---|
| Any protected request | Verify the Firebase ID Token; resolve its UID to the authoritative UserAccount; reject missing, invalid, or PendingVerification accounts; use the stored role and account state, never client-supplied values. |
| Role-scoped capability | Confirm the stored Customer or Service Provider role is permitted for the operation. No Admin role or role-switch path is allowed in the MVP. |
| Booking or Chat access | Load the resource through the owning module and verify the authenticated internal Account ID is the allowed Customer or Provider participant. Check current Booking-owned state/eligibility for the requested action. |
| Booking address or counterpart identity | Return only fields permitted to the caller by the approved privacy rules; exclude private email/phone from counterpart projections. Do not use arbitrary caller-supplied Account IDs for identity lookup. |
| Business-changing operation | Keep the write in Flask and enforce the owning module's validation, ownership, participant, state, transaction, `expectedVersion`, and `Idempotency-Key` rules as applicable. |

## Resolved decision and remaining implementation blockers

The Customer Booking/address policy below is approved and recorded; the remaining items still require evidence or human review.

1. **Account fixture mismatch — resolved in seed:** Rules use the account shape written by the current registration implementation (`firebaseUid`, lower-case `role`, `status: "active"`; mapping `accountId`). The SH-DB seed fixture (`backend/tests/fixtures/firestore/seed.json`) now uses that same shape. The security test suite seeds identities in the production-writer shape.
2. **Customer Booking reads and embedded address — resolved 14 Dec 2026:** The Project Owner approved Customer access to the complete Booking document, including its embedded full address, and approved updating Architecture §12.3. This matches SRS v2.1 FR-BOOK-010 / NFR-PRIV-001 and Architecture §18.4. Rules grant access only when the caller's trusted role-specific owner field matches; all other accounts remain denied. No field redaction or schema change is introduced.
3. **Dependency acceptance records:** SH-DB-01 emulator/query/index evidence and SH-API-01 contract validation are present in merged PRs. The current `OPEN_DECISIONS.md` still records SH-DB field-catalogue/Owner closure and API capability-owner/Flutter agreement as pending. Those code paths were not used to block independently implementable rules, but the respective gates cannot be reported closed without updated canonical evidence.
4. **No Chat after Rejected — decided 20 Dec 2026 (Project Owner):** Chat is unavailable in every layer after Rejected — Firestore Rules `chatIsReadable`, Backend `READABLE_STATUSES` (`list_messages` returns `STATE_CONFLICT`), and Flutter `ChatCubit` availability all exclude Rejected; only Accepted, On The Way, In Progress (writable) and Completed, Cancelled (read-only) are readable. Rationale: rejection is pre-acceptance and the `BookingChat` root is created atomically on acceptance, so a Rejected Booking has no legitimate messages. **Recorded conflict:** SRS v2.1 FR-CHAT-005 (and the matching Architecture/MVP-baseline text) says chat becomes read-only after Completed, Cancelled, **or Rejected** and remains accessible from Booking History. That text is **not** edited here; it needs a separate SRS/Architecture amendment by the Project Owner. Until then this decision governs implementation and the SRS wording is known-stale for Rejected. Booking History itself still lists Rejected bookings (details readable, no Chat entry).
5. **Discovery query shape — human review complete 14 Dec 2026:** Fahd completed the human security review and accepted the card-only Discovery projection. Firestore Rules still cannot compare every client `where` and `orderBy` clause; future direct-read integration must follow the approved query mapping and TEST-SEC-01 evidence.

## Gate status

`firestore.rules` implements Discovery reads, role-scoped Customer and Provider Booking reads, and safe participant Chat message reads. It denies all other paths and all client writes. Historical evidence on merged `main` (`af38f0e`): `npm run test:emulator` from `security/rules-tests` — 10/10 (suite has since grown; the Rejected-chat denial cases added with the 20 Dec 2026 decision are emulator **Not Verified** in the fixing session — the local Firestore Emulator client connection was reset by the platform before any assertion ran, so no pass is claimed for them); `.venv/Scripts/python.exe -m pytest tests/test_identity_access.py -q` from `backend` — 12/12. Fahd completed human security review and accepted SH-SEC-01 on 14 Dec 2026. The overall Security Gate remains open pending SH-DB-01 field/index closure and TEST-SEC-01's full matrix and relevant Backend evidence. Protected direct-read integration remains gated on `docs/agent/QUALITY_GATES.md`.
