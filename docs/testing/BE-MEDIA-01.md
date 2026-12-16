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

Environment: Windows worktree, Python 3.15.3 virtual environment at `backend/.venv`; no Supabase credentials were read from repository files.

| Command | Result |
|---|---|
| `\.venv\Scripts\python.exe tools/build_openapi.py` (from `backend`) | Passed; regenerated `docs/api/openapi.json`. |
| `\.venv\Scripts\python.exe -m pytest -q tests/test_media_api.py tests/test_supabase_storage.py tests/test_openapi_contract.py tests/test_firestore_idempotency.py tests/test_accounts_profiles.py tests/test_chat_api.py` (from `backend`) | 61 passed; 3 pre-existing deprecation warnings. |
| `\.venv\Scripts\python.exe -m pytest -q -o faulthandler_timeout=20` (from `backend`) | 275 passed, 36 skipped, 9 warnings, 8 subtests passed. The skipped cases require a running Firestore Emulator. |
| `\.venv\Scripts\python.exe -m compileall -q src` (from `backend`) | Passed. |

The API and adapter tests use fakes; they verify authorization, validation, metadata mismatch, idempotency/replay, URL host/expiry handling, bucket restrictions, bounded reads, deletion eligibility, and retry after a failed delete. No live Flask-to-Supabase request was made.

## External evidence and limitations

- `docs/testing/POC-MEDIA-01.md` records Fahd's 15 Dec 2026 live provider-level PoC: private signed upload/download, checksum match, unauthorized denials, 12-second URL expiry, and cleanup. That PoC used its test-user flow; it does not prove this new Flask adapter's server-key path.
- The BE-MEDIA-01 live upload/download proof is therefore **not yet available**. `backend/env` was left completely untouched. A non-production run through this Flask API remains necessary before marking the task verified.
- No scheduled orphan-cleanup worker was added. This task provides reference-aware immediate deletion; provider cleanup policy, scheduling, free-tier fit, and long-term reliability remain open under `EXT-01`.
- Firestore transaction behavior for Media was covered by emulator test cases in `tests/test_firestore_media_emulator.py`, but those cases were skipped because no Firestore Emulator was running.
