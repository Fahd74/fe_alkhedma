# BE-MEDIA-01 — Shared Media backend evidence

- **Human Owner:** Amir
- **Branch:** `task/BE-MEDIA-01-shared-media`
- **Status:** Implemented — Not Verified

## Implemented scope

- Added authenticated upload-session, completion, download-URL, and eligible-delete routes under `/api/v1/media`.
- Added `mediaAssets/{mediaAssetId}` Firestore metadata, idempotency handling, owner/Booking-participant checks, exact-purpose validation, reference-aware deletion, and retryable `deleting` state.
- Added a server-side Supabase Storage adapter. It refuses upload signing unless the configured bucket is private, limited to 5,242,880 bytes, and restricted to JPEG, PNG, and WEBP. It reports expiry from the provider's signed token and verifies stored size, MIME type, and decodable image bytes before marking an asset ready.
- Connected ready profile-picture validation to Accounts & Profiles and Booking attachment validation to the consuming Booking module. Booking and clarification image counts remain enforced by Booking.
- Documented the implementation-backed MediaAsset fields in `docs/database/SH-DB-01-field-catalogue.md` and aligned Media schemas in the generated OpenAPI document.

## Automated verification

Environment: Windows worktree, Python 3.15.3 virtual environment at `backend/.venv`; Firestore Emulator ran locally with demo project `demo-alkhedma` and Temurin JDK 21. No Supabase credentials were read from `backend/env` or repository files.

| Command | Result |
|---|---|
| `\.venv\Scripts\python.exe tools/build_openapi.py` (from `backend`) | Passed; regenerated `docs/api/openapi.json`. |
| `\.venv\Scripts\python.exe -m pytest -q tests/test_media_api.py tests/test_supabase_storage.py tests/test_openapi_contract.py tests/test_firestore_idempotency.py tests/test_accounts_profiles.py tests/test_chat_api.py` (from `backend`) | 61 passed; 3 pre-existing deprecation warnings. |
| `firebase emulators:exec --only firestore --project demo-alkhedma --non-interactive ".venv\Scripts\python.exe -m pytest -q -o faulthandler_timeout=20"` (from `backend`) | **311 passed, 0 skipped, 10 warnings, 8 subtests passed**. Every backend pytest case, including Firestore Emulator cases, ran. |
| `firebase emulators:exec --only firestore --project demo-alkhedma --non-interactive ".venv\Scripts\python.exe -m pytest -q -o faulthandler_timeout=20 tests/test_firestore_media_emulator.py tests/test_firestore_booking_emulator.py::test_booking_counteroffer_supersedes_pending_offer_and_is_idempotent"` (from `backend`) | 6 passed; 0 skipped. |
| `\.venv\Scripts\python.exe -m compileall -q src` (from `backend`) | Passed. |

The API and adapter tests use fakes; they verify authorization, validation, metadata mismatch, idempotency/replay, URL host/expiry handling, bucket restrictions, bounded reads, deletion eligibility, and retry after a failed delete. The Firestore Media emulator tests ran and passed, including owner/participant scoping, idempotency, reference-aware deletion, and pending-upload expiry. Their pending-upload test now verifies the implemented `pending → deleting → document removed` lifecycle instead of calling a nonexistent rollback method. The first full Emulator run exposed that test defect and a Booking concurrency timeout; the Booking test passed in isolation and the subsequent complete run passed.

## Review follow-up (2026-12-17)

The original BE-MEDIA-01 PR #66 was already merged, so these review fixes are prepared on the follow-up branch `task/BE-MEDIA-01-review-followup`.

- Profile-picture upload purposes are role-scoped: `providerProfilePicture` requires a Provider, and `customerProfilePicture` requires a Customer. Both map to the shared UserAccount picture field; customer-picture access is limited to its owner and a Provider participating in a Booking with that Customer.
- Download-url requests now return the same 404 error for missing, not-ready, and inaccessible MediaAssets. The OpenAPI contract no longer advertises 403 for this operation.
- The approved 24-hour idempotency record continues to store the original upload response, including its bearer upload URL, so same-key retries preserve the frozen replay contract. The URL is absent from `mediaAssets` and logs; the provider URL expires after two hours. Clock-controlled API and Firestore Emulator tests verify that a replay after expiry returns the original expired `expiresAt`; a new idempotency key creates a fresh session. A replayed URL must not be treated as live after expiry.

Follow-up verification environment: Windows, Python 3.15.3, Firestore/Auth Emulators with Temurin JDK 25.0.5.1+2.

| Command | Result |
|---|---|
| `python tools/build_openapi.py` (from `backend`) | Passed; regenerated `docs/api/openapi.json`. |
| `python -m pytest -q tests/test_media_api.py tests/test_supabase_storage.py tests/test_openapi_contract.py tests/test_firestore_idempotency.py tests/test_accounts_profiles.py tests/test_chat_api.py tests/test_reviews_api.py` (from `backend`) | 74 passed; 3 deprecation warnings. |
| `firebase emulators:exec --only auth,firestore --project demo-alkhedma --non-interactive "python -m pytest -q -o faulthandler_timeout=20"` (from `backend`) | **330 passed, 0 skipped, 14 warnings, 8 subtests passed**. Both Auth- and Firestore-emulator tests ran on the latest `origin/main` base. |
| `python -m compileall -q src` (from `backend`) | Passed. |
| `git -c core.whitespace=cr-at-eol diff --check` | Passed; treats the repository's CRLF markdown endings as line endings. |

## External evidence and limitations

- `docs/testing/POC-MEDIA-01.md` records Fahd's 15 Dec 2026 live provider-level PoC: private signed upload/download, checksum match, unauthorized denials, 12-second URL expiry, and cleanup. That PoC used its test-user flow; it does not prove this new Flask adapter's server-key path.
- The BE-MEDIA-01 live upload/download proof through this Flask API is **not yet available**. The current process has no `SUPABASE_SECRET_KEY`, media bucket/prefix/TTL, Firebase project configuration, idempotency pepper, or Firebase test ID token. The separate provider-level PoC is live evidence but does not exercise this Flask adapter. `backend/env` was left completely untouched. A non-production run through this Flask API remains necessary before marking the task verified.
- No scheduled orphan-cleanup worker was added. This task provides reference-aware immediate deletion; provider cleanup policy, scheduling, free-tier fit, and long-term reliability remain open under `EXT-01`.
- Firestore transaction behavior for Media was covered by `tests/test_firestore_media_emulator.py`; all five cases passed against the local Firestore Emulator with no skips.
