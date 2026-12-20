# BE-BOOK-01 — Party-display batch, clarification purpose, missing notifications, 20 Dec 2026

**WBS ID:** BE-BOOK-01 (Booking creation, initial offer and booking read APIs;
also touches BE-BOOK-02/BE-BOOK-03/SH-API-01 items below)
**Human Owner:** Fares
**Status recommended:** Implemented — Not Verified (live/device proof)
**PR:** #113, branch `task/BE-BOOK-01-p0-batch-media-notifs`
**Merge order:** after PR #112 (BE-NOTIF-01 generic Arabic FCM payload);
the notification contexts dispatched here use the approved event types and
the unchanged minimal data payload from #112.

## Changes

1. **ISS-02 (BE-BOOK-03):** `_validate_clarification_media` now passes the
   keyword-only `purpose=` (`bookingClarificationRequest` /
   `bookingClarificationResponse`) so clarification media is validated
   against the right purpose.
2. **ISS-01 (SH-API-01 / BE-BOOK-01):** `POST /api/v1/bookings/party-display/batch`
   implemented to the OpenAPI contract (1..50 unique IDs, caller must
   participate in every Booking, input order preserved, whole batch fails
   with 404 on a missing/foreign Booking).
3. **ISS-04 (BE-BOOK-01 / BE-BOOK-02):** the 6 missing approved
   notifications are dispatched post-commit (`bookingRequested` on create;
   `offerSubmitted`, `offerResponded`, `appointmentProposed`,
   `appointmentResponded`, `bookingAccepted` on negotiate), recorded via
   `idempotencyRecords` so replays never double-send and push failures
   never roll back the committed Booking change.

## Edge-case fixes (20 Dec 2026 review follow-up)

Each was proven first by a failing test in
`backend/tests/test_booking_party_display.py`:

- **Third participant:** an account present in `participantAccountIds` but
  neither customer nor provider previously received the customer's display
  data. The caller must now be one of the two parties; anyone else gets
  404, and a self-booking (`customerAccountId == providerAccountId`) is
  also 404.
- **Deleted/blank counterpart:** a missing counterpart account or blank
  `fullName` previously failed the whole batch with 503, breaking the
  booking list behind it. It now returns the placeholder display name
  `مستخدم محذوف` with no profile picture, keeping the required
  `counterpartDisplayName` contract field valid.
- **ID containing `/`:** IDs that can never be Firestore document IDs
  (`/`, `.`, `..`, reserved `__.*__`, surrounding whitespace) are now
  rejected in request validation with 422 instead of raising inside
  `document()` and surfacing as 503. A corrupt counterpart ID stored on a
  Booking is treated like a deleted account, never passed to `document()`.
- **N+1 reads:** the batch previously did one read per Booking plus one
  per counterpart. It now does two batch reads (`get_all` for the
  Bookings, `get_all` for the distinct counterpart accounts), verified by
  a counting fake in tests.

## Verification (agent-executed, 20 Dec 2026)

- Targeted booking/notification/party-display/OpenAPI suites — see PR body
  for the exact counts.
- Full backend suite, emulator/live tests skipped as recorded by pytest:
  `PYTHONPATH=.:src pytest -q` — see PR body for the exact result.
- `python tools/build_openapi.py --check` — exit 0 (no contract change in
  the edge-case fixes).
- Live Firestore, physical-device push delivery, and end-to-end booking
  journeys: **Not Verified** in this round.

## Remaining

- Human (Fahd) review and merge of PR #113 (after #112); the agent does
  not approve or merge.
- TASK_REGISTER status for BE-BOOK-01 is updated in this PR; it lagged the
  implemented booking APIs.
