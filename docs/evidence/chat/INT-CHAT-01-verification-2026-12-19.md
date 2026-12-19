# INT-CHAT-01 Verification — 19 Dec 2026

**Human Owner:** Ramez
**Branch:** `task/INT-CHAT-01-chat-notification`
**Base:** `origin/main` at `9e0426a`
**Status:** Implemented — Not Verified (partial PR)

## Partial delivery mapping

### Covered by this PR

- FCM launch/open taps route to Booking details after Auth session restoration; the app fetches current Booking details through the protected API before rendering.
- No regular Chat message push path was added. Chat send/read implementation remains unchanged in this PR.
- Booking adapter call/delegation corrections support the protected Booking fetch used by the notification destination.

### Deferred or not revalidated by this PR

- Auth notification token registration and deactivation lifecycle belongs to FL-NOTIF-01 / PR #85, which remains open. This PR does not duplicate that wiring.
- The INT-CHAT-01 DoD real-device notification test, including physical FCM receipt and tap behavior, remains Not Run.
- The task criteria “Only Accepted participants can chat” and “closed booking chat is read-only” rely on the existing BE-CHAT-01 / FL-CHAT-01 implementation and evidence; this PR does not change or re-exercise those paths.
- “FCM token delivery is backend-initiated” remains governed by BE-NOTIF-01; this PR adds no client send capability and does not re-run the Backend checks.
- The Flutter and Backend suites below remain Not Run / Blocked. Ramez, the task Owner, completes them when a compatible environment is available.

## Integration completed

- Notification lifecycle registration and device deactivation are owned by FL-NOTIF-01 / PR #85. This integration leaves that Auth wiring to PR #85 and does not duplicate it.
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
| Flutter tests | Not run | Blocked by the Flutter SDK and missing resolved package configuration. Ramez completes when a Dart 3.14-compatible Flutter SDK is available. |
| Backend Chat/notification tests | `python3 -m pytest -q backend/tests/test_chat_api.py backend/tests/test_booking_notifications.py` | Not run: collection stopped because Flask is not installed and this worktree has no Backend virtual environment. Ramez completes when the Backend test environment is available. |
| Firestore Rules Emulator | Not run in this worktree | Node dependencies are not installed. Existing evidence on main records 11 Rules tests passed in `docs/evidence/security/TEST-SEC-01-verification-2026-12-17.md`. |
| Physical FCM receipt and tap | Not run | `adb` is unavailable in this environment; no device test was possible. Ramez completes this DoD check on a supported Android device. |

## Existing dependency evidence

- `SH-SEC-01` is recorded as accepted; the linked `TEST-SEC-01` evidence records 11/11 positive and negative Rules Emulator cases passed.
- `BE-CHAT-01` has passing API/Emulator evidence in `docs/evidence/chat/BE-CHAT-01-verification-2026-12-15.md`; physical listener behavior remains unverified there.
- `BE-NOTIF-01` has Agent-check and Emulator evidence in `docs/evidence/notifications/BE-NOTIF-01-verification-2026-12-17.md`; physical FCM receipt remains unverified there.
- `FL-CHAT-01` and `FL-NOTIF-01` implementation files are present on main. PR #85 supplies the Auth lifecycle wiring; this integration covers app-level tap routing.

## Ownership clarification

PR #85 owns Auth notification lifecycle registration/deactivation. INT-CHAT-01 owns the notification tap destination and Chat integration only; the duplicate Auth lifecycle wiring from the initial PR revision was removed.

## Limits and handoff

This is a partial INT-CHAT-01 delivery and is not the final task acceptance. The PR is ready for review as the notification tap integration portion. The remaining Auth lifecycle dependency is tracked in PR #85; Flutter/Backend checks and the physical Android permission, receipt, and tap checks remain Not Run / Blocked as listed above. Final INT-CHAT-01 acceptance remains deferred until PR #85 is completed and the remaining task evidence is addressed.
