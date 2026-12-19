# INT-CHAT-01 Verification — 19 Dec 2026

**Human Owner:** Ramez
**Branch:** `task/INT-CHAT-01-chat-notification`
**Base:** `origin/main` at `7fa0338`
**Status:** Implemented — Not Verified

## Integration completed

- Notification lifecycle registration and device deactivation are owned by `FL-NOTIF-01` / PR #85. This integration leaves that Auth wiring to PR #85 and does not duplicate it.
- FCM launch/open taps route to Booking details. The app restores Auth first, fetches the latest Booking through the protected API, and builds the existing details screen with that response.
- Chat continues to send through Flask and read through the approved participant-only Firestore path. No Chat message push path was added.
- Fixed compile-time defects in the Booking data adapter required by the notification route: the API call syntax was malformed and repository delegation used method names not exposed by its remote data source.

## Checks

| Check | Environment / command | Result |
|---|---|---|
| Dart formatting | Dart 3.13.7 formatter on changed Dart files | Ran; package-resolution warnings occurred because `.dart_tool/package_config.json` is absent, and the formatter could not overwrite two read-only worktree files. Their touched code was formatted manually. |
| Diff whitespace | `git diff --check` | Passed. |
| Booking adapter consistency | Source inspection | Fixed the malformed `ApiClient.get` invocation and aligned repository delegates with the remote data source method names. |
| Flutter dependencies | `flutter pub get --enforce-lockfile` | Blocked: repository lock requires Dart `>=3.14.0`; installed Flutter 3.47.9 bundles Dart 3.13.7. Enforcing the lock would change three transitive resolutions, so the lockfile was left untouched. |
| Flutter tests | Not run | Blocked by the Flutter SDK and missing resolved package configuration. |
| Backend Chat/notification tests | `python3 -m pytest -q backend/tests/test_chat_api.py backend/tests/test_booking_notifications.py` | Not run: collection stopped because Flask is not installed and this worktree has no Backend virtual environment. |
| Firestore Rules Emulator | Not run in this worktree | Node dependencies are not installed. Existing evidence on `main` records 11 Rules tests passed in `docs/evidence/security/TEST-SEC-01-verification-2026-12-17.md`. |
| Physical FCM receipt | Not run | `adb` is unavailable in this environment; no device test was possible. |

## Existing dependency evidence

- `SH-SEC-01` is recorded as accepted; the linked `TEST-SEC-01` evidence records 11/11 positive and negative Rules Emulator cases passed.
- `BE-CHAT-01` has passing API/Emulator evidence in `docs/evidence/chat/BE-CHAT-01-verification-2026-12-15.md`; physical listener behavior remains unverified there.
- `BE-NOTIF-01` has Agent-check and Emulator evidence in `docs/evidence/notifications/BE-NOTIF-01-verification-2026-12-17.md`; physical FCM receipt remains unverified there.
- `FL-CHAT-01` and `FL-NOTIF-01` implementation files are present on `main`. PR #85 supplies the Auth lifecycle wiring; this integration covers app-level tap routing.

## Ownership clarification

PR #85 owns Auth notification lifecycle registration/deactivation. INT-CHAT-01 owns the notification tap destination and Chat integration only; the duplicate Auth lifecycle wiring from the initial PR revision was removed.

## Limits and handoff

The task is not claimed as verified or accepted. The local Flutter SDK must be upgraded to a Dart 3.14-compatible version to run the Flutter suite without changing the committed lockfile. Physical Android permission, notification receipt, and notification tap behavior still require device verification. This does not block the Agent from preparing the PR under the current Agent-executable verification policy.
