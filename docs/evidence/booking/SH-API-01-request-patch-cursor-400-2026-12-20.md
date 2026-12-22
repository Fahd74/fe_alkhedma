# SH-API-01 — Booking request PATCH and 400 invalid cursor, 20 Dec 2026

**WBS ID:** SH-API-01 (Capability API contract freeze and OpenAPI baseline)
**Human Owner:** Fahd
**Status recommended:** Implemented — Not Verified (Firestore emulator proof)
**PR:** #125, branch `task/SH-API-01-cursor-400-and-request-patch`

## Implemented

1. **D-02 (`ISS-11c`, FR-BOOK-008 / BR-06):** `PATCH /api/v1/bookings/{bookingId}/request`
   with `Idempotency-Key`, `expectedVersion`, customer-only access, and the
   `Pending` + `firstProviderResponseAt is None` guard. The transaction runs
   in two phases — every read and validation first (media, address coverage,
   schedule, pending offer/proposal), then writes only, with the Booking
   root written once and `version` bumped exactly once.
2. **Coverage:** the address check queries `providerCoverages` by
   `providerAccountId` + `governorateId` (one document per governorate),
   exactly as Booking creation does, and reports the same conflict code
   `PROVIDER_DOES_NOT_COVER_GOVERNORATE`.
3. **Offer/proposal ownership:** editing the offer or appointment requires
   exactly one pending record owned by the customer (`senderAccountId` /
   `proposedByAccountId`); a provider-owned, missing, or duplicated pending
   record is `409 STATE_CONFLICT` with zero writes. An accepted offer edit
   also updates `latestProposedPricePiastres` on the Booking root.
4. **D-03 (`ISS-11d`):** empty/invalid pagination cursors return
   `400 INVALID_REQUEST` across bookings, discovery (including provider
   search), chat, and reviews; other field errors stay `422`.
5. **ISS-16c:** `IDEMPOTENCY_IN_PROGRESS` unified in `mutate_booking`,
   `negotiate`, and `edit_booking_request`.
6. **ISS-16d:** catalogue loaded via `load_reference_catalogue()` instead of
   the hardcoded `parents[5]` path.

## Verification (20 Dec 2026, local)

- Failing-first: the new strict-fake tests (real coverage/offer/proposal
  shapes, read-after-write transaction fake, zero-write assertions) failed
  15 cases against the first implementation, then passed after the fix.
- Targeted: `test_booking_request_patch.py`, `test_discovery_api.py`,
  `test_discovery_cursor.py`, `test_chat_api.py`, `test_reviews_api.py` —
  **56 passed**.
- Full backend suite: **411 passed, 47 skipped** (emulator-gated),
  8 subtests passed.
- `python tools/build_openapi.py --check` — exit 0; regeneration produces
  no diff in `docs/api/openapi.json`.

## Not Verified

- Firestore emulator run of the PATCH transaction (no emulator available in
  the verification environment); the 47 skipped tests are the
  emulator-gated ones.
- Live/device proof; no Flutter caller uses this PATCH yet.
