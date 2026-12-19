# INT-CHAT-01 Verification — 19 Dec 2026

**Human Owner:** Ramez
**Branch:** `task/INT-CHAT-01-chat-notification`
**Base:** `origin/main` at `7fa0338`
**Status:** Implemented — Not Verified

## Integration completed

- Auth calls the notification lifecycle after successful sign-in, session restoration, and registration verification.
- Device deactivation runs before Firebase sign-out so the authenticated API request can complete.
- The production notification permission flow uses the shared Android permission policy and the existing app dialog component. A prior system denial is not automatically prompted again.
- FCM launch/open taps route to Booking details. The app restores Auth first, fetches the latest Booking through the protected API, and builds the existing details screen with that response.
- Chat continues to send through Flask and read through the approved participant-only Firestore path. No Chat message push path was added.

## Checks

| Check | Environment / command | Result |
|---|---|---|
| Dart formatting | Dart 3.13.7 formatter on changed Dart files | Passed; formatter reported package-resolution warnings because `.dart_tool/package_config.json` is unavailable. |
| Diff whitespace | `git diff --check` | Passed. |
| Flutter dependencies | `flutter pub get --enforce-lockfile` | Blocked: repository lock requires Dart `>=3.14.0`; installed Flutter 3.47.9 bundles Dart 3.13.7. Enforcing the lock would change three transitive resolutions, so the lockfile was left untouched. |
| Auth/notification Flutter tests | Not run | Blocked by the Flutter SDK and missing resolved package configuration. |
| Backend Chat/notification tests | `python3 -m pytest -q backend/tests/test_chat_api.py backend/tests/test_booking_notifications.py` | Not run: collection stopped because Flask is not installed and this worktree has no Backend virtual environment. |
| Firestore Rules Emulator | Not run in this worktree | Node dependencies are not installed. Existing evidence on `main` records 11 Rules tests passed in `docs/evidence/security/TEST-SEC-01-verification-2026-12-17.md`. |
| Physical FCM receipt | Not run | `adb` is unavailable in this environment; no device test was possible. |

## Existing dependency evidence

- `SH-SEC-01` is recorded as accepted; the linked `TEST-SEC-01` evidence records 11/11 positive and negative Rules Emulator cases passed.
- `BE-CHAT-01` has passing API/Emulator evidence in `docs/evidence/chat/BE-CHAT-01-verification-2026-12-15.md`; physical listener behavior remains unverified there.
- `BE-NOTIF-01` has Agent-check and Emulator evidence in `docs/evidence/notifications/BE-NOTIF-01-verification-2026-12-17.md`; physical FCM receipt remains unverified there.
- `FL-CHAT-01` and `FL-NOTIF-01` implementation files are present on `main`. The Auth lifecycle wiring and app-level tap routing are covered by this integration change.

## Limits and handoff

The task is not claimed as verified or accepted. The local Flutter SDK must be upgraded to a Dart 3.14-compatible version to run the Flutter suite without changing the committed lockfile. Physical Android permission, notification receipt, and notification tap behavior still require device verification. The Owner should provide or approve that environment evidence at handoff; this does not block the Agent from preparing the PR under the current Agent-executable verification policy.
