# INT-MEDIA-01 Verification Evidence

**WBS / task:** INT-MEDIA-01 — Booking and Clarification media integration
**Human Owner:** Alaa
**Evidence date:** 20 December 2026 (Africa/Cairo)
**Status:** Implemented — Not Verified

## Dependency evidence

- `POC-MEDIA-01` is merged through PR #50 and records a live provider-level Supabase check: private upload/download, checksum match, unauthorized-access denial, signed-URL expiry and cleanup all passed.
- `BE-MEDIA-01` is merged through PR #66 with follow-up fixes in PR #77. Its recorded API and Firestore Emulator checks pass, including media authorization, validation, idempotency, URL expiry handling and deletion eligibility.
- `FL-MEDIA-01` is merged into the current `canonical/main` through PR #102. Its booking request and clarification screens resolve the registered media services and connect selection, compression, upload-session completion, attach-reference, authorized download and cleanup behavior.

## Integration coverage present on current main

- Initial Booking request accepts at most one `mediaAssetId`.
- Customer clarification response accepts at most one `mediaAssetId`.
- Provider clarification request accepts the approved multi-image limit enforced by the Booking validator.
- Media references are sent through the Booking API commands; regular Chat and Review models do not receive media attachment fields.
- Staged clarification media is cleaned up on disposal, and clarification text/media are cleared only after a confirmed successful command.
- DI registers `MediaImageService` and `MediaRepository`; the screens resolve them from the shared container when route overrides are absent.

## Recorded automated evidence

| Check | Result | Source / limitation |
|---|---|---|
| Flutter media/booking/DI focused tests | **19 passed** | Recorded in the merged FL-MEDIA-01 verification evidence and PR #102 |
| Backend Media API and related contract tests | **74 passed** | Recorded in the BE-MEDIA-01 follow-up evidence |
| Backend Firestore/Auth Emulator suite | **330 passed, 0 skipped** | Recorded in the BE-MEDIA-01 follow-up evidence |
| Provider-level Supabase PoC | **Passed live** | PR #50 evidence; this is not the Flask server-key path |
| Fresh local Flutter rerun in this worktree | **Blocked** | Flutter command did not return output and was stopped; no pass is claimed |
| Fresh Flutter rerun by Codex | **Not Run / Blocked** | `flutter test --no-pub test/features/media test/features/booking/booking_request_screen_test.dart` produced no output and was interrupted after approximately 71 seconds; no pass is claimed |
| Android target discovery by Codex | **Not Run / Blocked** | `flutter devices` produced no output and was interrupted after approximately 30 seconds; no emulator/device evidence is available |
| Fresh Flask Media API live run | **Not Run** | Requires a reachable non-production Backend, Firebase test ID token and server-side Storage configuration |

## Current environment blocker

The available local `backend/.env` is ignored and contains only Supabase PoC variables; it does not provide the server-side `SUPABASE_SECRET_KEY` or `SUPABASE_MEDIA_BUCKET` required by the Flask Media service. A Python runtime was also not available in the execution environment. No credentials, tokens, signed URLs or user data were copied into this branch or included in this evidence.

## Acceptance and remaining verification

The code paths for the three approved attachment scenarios are present, and the component-level/API/Emulator evidence is recorded. The `INT-MEDIA-01` Definition of Done is not yet verified because the merged evidence does not include a live end-to-end request through the Flask Media API followed by authorized download, denial/expiry checks and cleanup.

Required next verification:

1. Run the Flask Media API against a non-production Firebase/Supabase environment using credentials supplied through the ignored local environment only.
2. Exercise initial Booking, Customer clarification response and Provider clarification request with the approved image counts.
3. Record successful upload/attach/download/cleanup, rejection of invalid or unauthorized access, and temporary URL expiry without recording secrets or signed URLs.

No credentials, tokens, signed URLs or user data are included in this evidence file.
