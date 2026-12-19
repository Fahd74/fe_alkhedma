# FL-CHAT-01 Follow-up Verification — 19 Dec 2026

**Human Owner:** Bilal

**Related implementation:** PR [#73](https://github.com/Fahd74/fe_alkhedma/pull/73), merged to `main`

**Current recommendation:** Implemented — Not Verified

## Pagination decision

Unbounded message loading is not the approved behavior. Architecture v1.0.1 §18 requires stable cursor pagination and explicitly says not to load all results. The accepted API baseline specifies Chat messages newest first, default page size 20, maximum 50, with an opaque cursor. See [`CONTRACT_BASELINE.md`](../../api/CONTRACT_BASELINE.md).

The current Flutter listener in `lib/features/chat/data/chat_firestore_data_source.dart` orders `bookingChats/{bookingId}/messages` by `createdAt DESC` and document ID `DESC`, but applies no limit. Flutter currently has no Chat history-page request; its Chat API data source only sends messages. This leaves unbounded reads in the merged implementation and means older-page loading is not implemented. The approved decision is bounded cursor pagination; the implementation gap remains open.

The protected direct Firestore listener remains subject to the Firestore Security Gate. `OPEN_DECISIONS.md` records that gate as open pending SH-DB-01 field/index closure and the full TEST-SEC-01 matrix/evidence. This follow-up records the discrepancy; it does not bypass the gate or change the listener.

## Firestore index assessment

The current listener query has no filter and orders only by `createdAt DESC`, then document ID `DESC`. Firestore's default automatic single-field indexes include a final `__name__` ordering in the same direction as the last ordered field. Therefore this query shape does not require a custom composite index. The repository's `firestore.indexes.json` also contains no `bookingChats` composite definition.

The deployed index list was not verified: `pnpm dlx firebase-tools@15.39.0 --non-interactive firestore:indexes --project alkhedma-test --pretty` returned `Error: Failed to authenticate, have you run firebase login?`. Thus, **no composite is required by the observed query shape**, while the deployed-project index listing remains **Not Verified**. See [Firestore index types](https://firebase.google.com/docs/firestore/query-data/index-overview) for automatic index defaults and the `__name__` ordering rule.

## Figma comparison

The view-only Figma frame [“شات بينى وبين عميل”](https://www.figma.com/design/Sodo0v1LRx38E9b7aJMl0o/Untitled?node-id=31-812) is 430×932. Its visible structure includes a conversation header/back affordance, accepted-booking badge, incoming/outgoing message bubbles, and bottom composer with send action. The Flutter source contains corresponding header/status, role-aligned bubbles with timestamps, and composer/send controls in `lib/features/chat/chat_screen.dart`.

This is a source-to-design structural comparison only. No current Chat APK screenshot was available, so pixel-level and device-render comparison is **Not Run / Not Verified**. PR #73's prior note says the Chat screen was not installed/launched on the device.

## Verification and blockers

- PR #73 records its earlier Chat and regression test results; they were not rerun in this follow-up because the installed Flutter CLI cannot open `C:\Users\flutter_windows_3.41.4-stable\flutter\bin\cache\lockfile` in this environment.
- The Android device was listed by ADB as `unauthorized`; no Chat login, accepted-booking conversation, message send, or realtime-update scenario was executed.
- This checkout has no `backend/.env` or `android/app/google-services.json`; no non-production app/backend/Firebase configuration or accepted test booking was available here.
- TEST-SEC-01 evidence on `main` records passing emulator and backend suites, but the overall Firestore Security Gate remains open in the project register. No external Firestore data was accessed.

## Required follow-up before verification

1. Implement bounded latest-message listening and cursor-based older-page loading aligned with the frozen Chat GET contract, after the required Security Gate is evidenced as ready.
2. Run the query against the non-production Firebase project with authenticated CLI access and retain the exact query/index result.
3. Install and run the Chat screen on an authorized Android device/emulator using an authorized Customer/Provider test pair and an Accepted booking; capture a current screenshot and verify that a second message appears without reopening the screen.
4. Compare that screenshot with the Figma frame and record visible differences.

No task or gate status is self-accepted by this report.
