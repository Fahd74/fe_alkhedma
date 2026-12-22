# INT-REV-01 — Reviews and Provider reply integration

- **Owner** Fares
- **Status** Implemented — Not Verified
- **PR** [#127](https://github.com/Fahd74/fe_alkhedma/pull/127), branch `task/INT-REV-01-review-integration`
- **Environment** Linux, Flutter 3.50.3 / Dart 3.14.3, Python 3.12.3

## Scope

- Customer review entry from completed Booking details and Booking History;
  Provider dashboard entry to the Provider's own details/reviews; the
  authenticated Provider can open only their own Provider Details and reply
  once to an unreplied published review. Existing replies stay read-only and
  Provider Details refreshes after returning from the reply form.
- `hasReview` contract (Team Leader decision, 2026-12-20): every Booking
  response carries the required boolean `hasReview`. The Backend resolves it
  from the Review document (its ID is the Booking ID) — directly for a single
  read, and with one batch get per list page restricted to Completed
  Bookings (no N+1, no reads for other statuses). OpenAPI schema, response
  example, contract decisions and `docs/api/CONTRACT_BASELINE.md` record it.
  Flutter parses it onto `Booking.hasReview`; an already-rated completed
  Booking shows «تم التقييم» instead of the review entry in History and
  Details, for the Customer only.
- History and Details reload after returning from the review form (History
  also after returning from Details), so a just-published review hides the
  entry without an app restart.
- 409 handling (updated by #138): only Customer `DUPLICATE_REVIEW` is terminal in `ReviewCubit` (`alreadyPublished`). Reply `STATE_CONFLICT` is ambiguous, retains the text and original key, and permits explicit retry after review. Other conflicts stay retryable. The Backend remains the eligibility authority.
- Compile fix: missing `AppButton` import in Booking History (the original
  branch did not compile; the author's Dart 3.11.1 could not resolve the
  project's `^3.12.0` SDK constraint, so the Flutter tests had never run).
  The provider dashboard body is now scrollable — the added reviews entry
  overflowed short screens.

## Automated checks

Failing-first: the new Backend tests failed 7/7 and the new Flutter tests
failed to compile (`hasReview`/`alreadyPublished` missing) before the
implementation; `flutter analyze` reproduced the `AppButton` error.

| Command | Result |
|---|---|
| `flutter analyze --no-pub --no-fatal-infos` | Passed; 0 errors, 0 warnings, 99 info diagnostics (pre-existing style/deprecation infos) |
| `flutter test` (full suite) | Passed, 266/266 |
| `python -m pytest -p no:cacheprovider -q` in `backend/` (full suite) | Passed, 399 passed, 47 skipped (Firestore Emulator not configured), 8 subtests passed |
| `python backend/tools/build_openapi.py` then diff `docs/api/openapi.json` | Clean — checked-in document matches the generator |
| `git diff --check` | Passed except the CRLF `TASK_REGISTER.md` lines, which keep that file's existing line endings |

New/strengthened coverage: Backend `hasReview` serializer, single-read and
batch page resolution (exactly one batch get, Completed only, no reads
otherwise), OpenAPI schema requirement; Flutter History/Details role ×
status × already-rated matrix with tap → route-args → return → reload
assertions, Provider reply tap → args → return → refresh (owner) and
non-owner/owner-already-replied absence, dashboard tap to the Provider's own
profile, `hasReview` wire parsing, and terminal duplicate-review 409 handling plus ambiguous reply conflict retry. The two-role API integration test from the original branch
(Customer submits → Provider reads → replies → reply visible) now runs as
part of the full Flutter suite.

## Limits

- Firestore Emulator cases were skipped (`FIRESTORE_EMULATOR_HOST` unset):
  RatingSummary atomicity/concurrency, the live `hasReview` batch read
  against a real Firestore, and live Customer/Provider API behavior are
  Not Verified by this run.
- Android/device verification and Figma comparison were not run.
- Mutation responses report `hasReview` as of that outcome (an idempotency
  replay returns the stored response); clients reload after mutations and
  after returning from the review form, which is what the UI relies on.
