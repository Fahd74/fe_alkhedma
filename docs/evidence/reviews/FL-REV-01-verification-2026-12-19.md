# FL-REV-01 Verification Evidence

**WBS / task:** FL-REV-01 — Review submission and Provider reply UI
**Human Owner:** Aya
**Evidence date:** 19 December 2026 (Africa/Cairo)
**Status:** Implemented — Not Verified (live Backend integration and human acceptance remain outside this run)

## Scope implemented

- Customer Review form with a Completed Booking guard.
- 1–5 star selection and optional Arabic comment capped at 1,000 characters.
- Provider single-reply form capped at 1,000 characters.
- Published Review/reply state is read-only; edit/delete controls are not exposed.
- Stable `Idempotency-Key` reuse across an explicit retry after an uncertain/failed mutation.
- Typed API repository for the approved Reviews routes:
  - `GET /api/v1/providers/{providerId}/reviews`
  - `POST /api/v1/bookings/{bookingId}/review`
  - `POST /api/v1/reviews/{reviewId}/reply`
- DI registration and named GoRouter routes for the two forms.
- No review attachments, direct Firestore writes, rating-summary calculation, or unapproved moderation/edit flow.

## Files changed

- `lib/features/reviews/domain/review_models.dart`
- `lib/features/reviews/domain/review_repository.dart`
- `lib/features/reviews/data/api_review_repository.dart`
- `lib/features/reviews/application/review_cubit.dart`
- `lib/features/reviews/presentation/review_screens.dart`
- `lib/core/di/injection_container.dart`
- `lib/core/router/app_router.dart`
- `test/features/reviews/review_cubit_test.dart`
- `test/features/reviews/review_repository_test.dart`
- `test/features/reviews/review_screen_test.dart`

## Checks run

Environment: Windows, Flutter SDK from `C:\Users\EL-Hamd\flutter`, Android/Flutter widget test binding.

| Check | Command | Result |
|---|---|---|
| Reviews-focused tests | `flutter test test/features/reviews` | **14 passed** |
| Reviews-focused analyzer | `flutter analyze lib/features/reviews lib/core/di/injection_container.dart test/features/reviews` | **No errors**; 6 existing/info-level issues (initializing-formal suggestions and Flutter Material deprecation) |
| Dart formatting | `dart format lib/features/reviews lib/core/di/injection_container.dart lib/core/router/app_router.dart test/features/reviews` | Completed; 10 files checked, 6 reformatted |
| Whitespace/diff hygiene | `git diff --check` | Clean |
| Full Flutter suite | `flutter test` | **117 total; 116 passed, 1 failed** |

## Acceptance coverage

| Requirement | Evidence |
|---|---|
| Customer can review only after Completed | Cubit and Widget tests reject `Accepted` and render the form for `Completed` |
| Rating 1–5 and optional comment ≤1,000 | Cubit validation and repository contract tests |
| One review / duplicate response | Conflict mapping test for `409 DUPLICATE_REVIEW`; Backend remains authoritative |
| Published Review immutable | Cubit and Widget tests verify fields and submit are locked after publication |
| Provider one-time reply | Provider Cubit tests cover validation, publish and existing-reply immutable state |
| Approved API/auth/idempotency path | Repository tests verify routes, Bearer token and `Idempotency-Key` headers |
| Arabic RTL/accessibility basics | Arabic labels, Directionality, semantic star labels and shared Design System widgets |

## Not verified / limitations

- At the time of the original 19 December entry, `BE-REV-01` had not yet been merged into that base. It is now present in `canonical/main` through merged PR #56, with the later OpenAPI response fix from PR #88. Live API authorization, Completed-state enforcement, transaction atomicity, RatingSummary updates and real duplicate handling still require current integration evidence.
- Booking History/Provider Details production callers are not added here; their cross-feature wiring belongs to `INT-REV-01` and the completed Booking flow. The form routes expose typed arguments and dismissal behavior for that integration.
- Android/device and live Firebase verification were not required for this UI task and were not run.
- The full-suite failure is pre-existing and outside FL-REV-01: `test/features/booking/booking_request_screen_test.dart:30` expected `إرسال طلب الحجز`, but the current Booking screen rendered no matching button. No Reviews test failed.
- `flutter analyze` for the whole repository still reports unrelated existing Booking/`dio` errors in `lib/features/booking/data/booking_remote_data_source.dart`; the scoped Reviews analyzer has no errors.

This record is technical evidence only. It does not mark the WBS task accepted or replace the required human review/merge and live integration evidence.

## Recheck after syncing main — 19 Dec 2026

Base: `origin/main` at `8878f80` (`chore(FL-BOOK-01): remove unused Dio dependency (#99)`). The router conflict was resolved while retaining the current Booking History, Provider Inbox and Schedule routes alongside the Customer Review and Provider Reply routes. The earlier Booking screen test failure no longer reproduces on this base.

| Check | Command | Result |
|---|---|---|
| Reviews-focused tests | `flutter test --no-pub --reporter expanded test/features/reviews` | **14 passed** |
| Full Flutter suite | `flutter test --no-pub` | **130 passed** |
| Scoped analysis | `flutter analyze --no-pub lib/core/router/app_router.dart lib/core/di/injection_container.dart lib/features/reviews test/features/reviews` | **No errors**; 7 info-level Flutter Material deprecation / initializing-formal notices under Flutter 3.50.3. Command exits 1 because info-level findings are enabled. |
| Effective PR whitespace check | `git diff origin/main...HEAD --check` | Clean before this evidence update; the added evidence contains no code changes. |

The live Reviews API and Android/device checks remain Not Run. Although `BE-REV-01` is now merged into the current canonical history, this UI PR does not claim live authorization, Backend Completed-state enforcement, transaction atomicity, RatingSummary updates, or real duplicate handling as verified without current integration evidence. `INT-REV-01` remains responsible for Booking History and Provider Details caller wiring.

## Backend Reviews evidence recheck — 20 Dec 2026

`BE-REV-01` is present in the current `canonical/main` history. The merged PR #56 records the following Backend checks:

| Check | Recorded command/environment | Result |
|---|---|---|
| Reviews API contract tests | `.venv\\Scripts\\python.exe -m pytest -q tests/test_reviews_api.py` on the BE-REV-01 branch | **5 passed** |
| Backend full suite | `.venv\\Scripts\\python.exe -m pytest -q` on the BE-REV-01 branch | **237 passed, 16 skipped, 9 warnings, 8 subtests passed** |
| Firestore Reviews Emulator tests | Emulator environment from PR #56 | **Not Run**; loopback startup was blocked by the workspace restriction and the elevated retry was unavailable because of disk space |

These are existing merged-PR results, not a fresh run on this host. A fresh local rerun was attempted from this clean worktree but is **Blocked** because no Python interpreter or `pytest` executable is available on `PATH`, and no project virtual environment is present. No new test result is claimed from that attempt. The Emulator transaction, rollback, and concurrent-duplicate scenarios therefore remain **Not Verified**. `INT-REV-01` remains responsible for Booking History and Provider Details caller wiring.

## Idempotency regression fix — 20 Dec 2026

The Review Cubit now binds an idempotency key to the normalized operation payload. An explicit retry with the same payload reuses the key; changing the rating/comment or Provider reply text generates a new key before the next request. This prevents a changed payload from reusing a server idempotency record and being rejected as a key/payload conflict.

| Check | Command | Result |
|---|---|---|
| Reviews test suite | `flutter test --no-pub test/features/reviews` | **16 passed** |
| Full Flutter suite | `flutter test --no-pub` | **165 passed** |
| Regression coverage | `review_cubit_test.dart` | Same-payload retry reuses the key; changed Customer and Provider payloads each receive a new key |
| Scoped analysis | `flutter analyze --no-pub lib/features/reviews test/features/reviews` | **No errors**; 6 info-level existing initializing-formal / Material deprecation notices; command exits 1 because info findings are enabled |
| Formatting | `dart format lib/features/reviews/application/review_cubit.dart test/features/reviews/review_cubit_test.dart` | **2 files formatted; 0 changed** |
| Whitespace | `git diff --check` | Clean |
