# SH-DB-01 Firestore Query and Index Mapping

Source mapping: System Architecture v1.0.1, Sections 18.2–18.5; API contract baseline in `docs/api/openapi.json`.

| Query | Filter/order mapping | Index status |
|---|---|---|
| Customer active Bookings | `customerAccountId`, active `status`, `latestActivityAt DESC`, document ID tie-breaker | Manifest included; covered by the Emulator query test. |
| Provider Booking requests | `providerAccountId`, `status` in Pending/Clarification, `latestActivityAt DESC`, document ID tie-breaker | Manifest included; covered by the Emulator query test. |
| Provider schedule | `providerAccountId`, `status` in Accepted/On The Way/In Progress, `serviceAppointmentAt` within requested month, ascending by `serviceAppointmentAt` | Composite index included. `serviceAppointmentAt` is the current effective appointment timestamp on the Booking root. |
| Booking history | **Supported path is the Backend API**, not a direct Firestore client query: `participantAccountIds array_contains currentAccountId`, terminal `status` (optionally one selected status), descending by `serviceAppointmentAt` | Covered by the manifest index `participantAccountIds CONTAINS + status + serviceAppointmentAt DESC`. Direct client history lists are **not supported** (decision 20 Dec 2026): Flutter issues no direct `bookings` collection query, and an ordered role-field history query (`customerAccountId`/`providerAccountId` + `status` + `serviceAppointmentAt DESC`) has no composite index in the manifest — the Customer role index orders by `latestActivityAt`, not `serviceAppointmentAt`. Adding two composite indexes (one per role) for an unused path would add deploy/index-build cost with no caller; if a direct history read is ever approved, add those indexes and deployed-index evidence in that change. Rules still permit participant `get` and ownership/status-constrained `list` reads of Booking documents; only the ordered direct history query shape is unsupported. |
| Discovery by rating | Required `governorateId`; optional `serviceCategoryId` and `nameSearchPrefixes` array membership; `hasReviews DESC`, `averageRating DESC`, document ID tie-breaker | Manifest includes all four optional-filter combinations. Providers without reviews sort last. |
| Discovery by starting price | Required `governorateId`; optional `serviceCategoryId` and `nameSearchPrefixes` array membership; `startingPricePiastres ASC`, document ID tie-breaker | Manifest includes all four optional-filter combinations. |
| Booking chat messages | Subcollection `bookingChats/{bookingId}/messages`; `createdAt DESC`, document ID (`__name__`) `DESC` tie-breaker | No manifest entry added. Both directions match the automatic single-field index on `createdAt` scanned in reverse, whose stored order is `createdAt ASC, __name__ ASC`. Deployed-index confirmation is **Not Run**; the Emulator does not enforce index requirements, so only query behavior is evidenced. |

Firestore appends the document-name ordering for composite indexes when omitted. Query cursors must still use the approved document-snapshot cursor and never offsets. `nameSearchPrefixes` token normalization remains implementation-open; this manifest assumes the approved array-membership lookup and does not define token generation.

## Booking time-field convention

`serviceAppointmentAt` is a Firestore Timestamp on the Booking root. Initialize it from the initial requested appointment, and update it only when an appointment proposal is accepted; it therefore represents the current effective appointment for both the Provider Schedule and terminal Booking History views. `participantAccountIds` is an array containing exactly the Customer and Provider internal Account IDs; retain it for active and terminal Bookings. Keep the existing role-specific `customerAccountId` and `providerAccountId` fields for their role-constrained queries. Use a half-open UTC month range (`>= monthStart`, `< nextMonthStart`); sort the Provider Schedule ascending and Booking History descending by `serviceAppointmentAt`. Existing Booking domain validation and authorization remain authoritative.

## Local Emulator seed

Start the Firestore Emulator using `firebase emulators:start --only firestore --project alkhedma-test`, then run `./backend/tools/seed_firestore_emulator.ps1` and `./backend/tools/test_firestore_queries.ps1`. The seed uses deterministic document paths and PATCH requests, so rerunning it updates the same test documents. It contains synthetic Customer and Provider records only. The query script asserts December month bounds, role/status filters, sort order, and terminal history results.

## Deployed index comparison

The read-only comparison for project `alkhedma-test` is recorded in [SH-DB-01 verification evidence](../evidence/database/SH-DB-01-verification-2026-12-13.md). The Firebase CLI reported 12 compound indexes as `[READY]` and no field overrides. The collection groups and field/direction sequences match the four Booking and eight Discovery definitions in `firestore.indexes.json`; Firestore's output omits the implicit `__name__` tie-breaker shown explicitly in the manifest.
