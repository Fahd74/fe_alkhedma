# FL-OFF-01 Encrypted Persistence Evidence

**WBS / task:** FL-OFF-01 — Drift local schema and encrypted persistence

**Human Owner in Task Register:** Omnia

**Execution:** Fahd (Fahd74), Technical Lead

**Evidence date:** 14 December 2026 (Africa/Cairo)

**Recommended status:** Verified — Evidence Available; Human Owner acceptance pending

**Purpose:** Record local and Android emulator evidence. This file does not change task status or acceptance.

## Scope and results

- Implemented all ten Architecture v1.0.1 §22.2 logical tables with `owner_uid` scoping, composite primary keys, and the required query indexes.
- Configured the official `sqlite3` SQLCipher native asset source. Database initialization checks `PRAGMA cipher_version` and fails closed if SQLCipher is unavailable; there is no plaintext fallback.
- Generated separate 256-bit database and draft-media keys through `flutter_secure_storage` Android storage.
- Added AES-256-GCM draft-media encryption in app-private storage, with UID/media ID authenticated data and encrypted-file checksum verification.
- Added key-loss, wrong-key, schema creation/migration, account isolation, credential-field rejection, media tamper, expiry-boundary, and encrypted-reopen tests.
- Verified persisted database, draft, and encrypted media across a force-stopped Android app process using the same installed application package.

## Verification

| Check | Environment / command | Result |
|---|---|---|
| Static analysis | `flutter analyze --no-pub` | Passed; no issues found. |
| Flutter tests | `flutter test --no-pub` | Passed; all 18 tests passed. SQLCipher emitted expected page-HMAC errors during the wrong-key negative test. |
| Android debug build | `flutter build apk --debug --no-pub` | Passed; built `build/app/outputs/flutter-apk/app-debug.apk`. |
| Flutter app launch | `flutter run -d emulator-5554 --no-pub --debug` | Main Flutter app launched on the Android emulator. |
| Android storage phase 1 | `flutter run -t integration_test/offline_storage_keystore_smoke_app.dart -d emulator-5554 --no-pub --debug` | Passed; log marker `FL_OFF_01_KEYSTORE_PHASE1_PASS`. SQLCipher DB, marker, and encrypted `draft_media` directory were present under the app-private test folder. |
| Process restart | `adb shell am force-stop com.example.fe_alkhedma`; then `adb shell monkey -p com.example.fe_alkhedma 1` | Both commands exited successfully; the app process was stopped and relaunched without uninstalling or clearing app data. |
| Android storage phase 2 | `adb logcat -d -t 600 | Select-String 'FL_OFF_01_KEYSTORE'` | Passed; log marker `FL_OFF_01_KEYSTORE_PROCESS_REOPEN_PASS`. The draft and encrypted media were recovered using the Android secure-storage keys. The test folder was then removed; a follow-up `run-as ... ls` confirmed it was absent. |
| Diff whitespace | `git diff --check` | Passed. |

**Android test device:** Android 16 (API 36), `sdk gphone64 x86 64`, ABI `x86_64`. The smoke app uses the production `EncryptedStorageService.open()` path and its default `DatabaseKeyManager`.

The standard `flutter test integration_test/...` runner first hit an emulator process-start timeout (`ActivityManager: ... failed to attach`, `start timeout`). A retry and a `flutter drive` run each reported `All tests passed`, but those runners removed the app package after completion, so neither could prove data survived a separate app process. The direct smoke-app run and forced process restart above provide that evidence.

## Limits and open items

- Verification used an Android emulator, not a physical Android handset, and covered API 36 only.
- `DEC-01` (retain versus clear encrypted local data on logout) remains an open Project Owner decision. This task does not implement automatic deletion or retention policy.
- The Task Register records `SH-FL-01` as `In Progress — partial Flutter changes/setup merged; Owner acceptance pending`; PR #27 also identifies Android launch evidence as outstanding. The main app launch evidence is now available from this execution, but the registered Owner must record acceptance separately.
- FL-OFF-02 refresh/conflict behavior and the overall Offline Gate remain separate downstream work.

## Acceptance

This file records evidence only. The registered human Owner retains task acceptance authority.
