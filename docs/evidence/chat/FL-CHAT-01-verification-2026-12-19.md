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
- The attached device is now authorized (`CPH1823`). A local Firebase Auth/Firestore Emulator is running under demo project `demo-fl-auth-chat` on host ports `9199` and `8180`; `adb reverse --list` confirms both ports are forwarded to the device. The app has no `useAuthEmulator` or `useFirestoreEmulator` wiring, so it is not connected to these services. No Chat login, accepted-booking conversation, message send, or realtime-update scenario was executed.
- This checkout has no `backend/.env` or `android/app/google-services.json`; the local Backend is not running and no Accepted test booking is seeded. The installed APK's update time predates PR #73's merge, so it cannot be identified as a build of the merged Chat implementation.
- The local Firebase emulators do not prove live email OTP delivery. The project's custom registration OTP is sent through the Backend email provider; `POC-EMAIL-01`/`EXT-02` still need an authorized inbox and verified sender/provider setup.
- TEST-SEC-01 evidence on `main` records passing emulator and backend suites, but the overall Firestore Security Gate remains open in the project register. No external Firestore data was accessed.

## Required follow-up before verification

1. Implement bounded latest-message listening and cursor-based older-page loading aligned with the frozen Chat GET contract, after the required Security Gate is evidenced as ready.
2. After the Security Gate is ready, add test-only app emulator wiring and a current build, then use the forwarded ports for the Android run. The temporary emulator config used to start the local services was removed from the repository.
3. Seed an authorized Customer/Provider pair and an Accepted booking in the demo environment; then verify login, message send, and that a second message appears without reopening the screen.
4. Compare a screenshot from that run with the Figma frame and record visible differences. Query against the non-production Cloud Firestore project only if a deployed-index listing is still required; CLI authentication is not available currently.

No task or gate status is self-accepted by this report.
