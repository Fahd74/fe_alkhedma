# FL-NOTIF-01 verification — 16 December 2026

**Human Owner:** Alaa  
**Branch / commit:** `task/FL-NOTIF-01-notifications-codex` / `153958c3cae014d0516ea54bd40f6cc4804f4698`

## Automated checks

- `flutter test --no-pub test/features/notifications` — **Passed, 27/27** on Windows with Dart SDK 3.14.3.
- `dart analyze lib/features/notifications test/features/notifications` — no errors; two informational `material.dart` deprecation notices remain in existing presentation screens.
- `git diff --check` — **Passed** before commit.

## Firebase project plan

Firebase Console project overview for `fe-alkhedma` displayed **Spark / No cost ($0/month)** on 16 December 2026. No billing setting was changed. See [Spark plan evidence](../firebase/fe-alkhedma-spark-plan-2026-12-16.md).

## Android device attempt

- ADB authorized device: Vivo V2529, Android API 36, ABI `arm64-v8a`.
- The Android debug build was attempted with the existing local Firebase client configuration for project `fe-alkhedma`; values were passed through a temporary local Dart-defines file and were not printed or committed. The original checkout configuration was left unchanged.
- Command shape: `flutter build apk --debug --no-pub --target-platform android-arm64 --dart-define-from-file=<temporary local file> --verbose`.
- **Blocked:** Gradle was downloading Flutter's `arm64_v8a_debug` artifact from `storage.googleapis.com`. Its reported content length was 190,781,689 bytes; 13,354,453 bytes had arrived when the build was stopped due to very slow transfer. No APK was produced or installed.
- Therefore Android's permission prompt, FCM token retrieval, and physical push receipt were **not run** on this device.

## Integration limits

- The notification permission/login adapters and lifecycle factory are implemented and covered by unit tests, but this repository checkout has no completed Auth sign-in flow to invoke them. App-level post-login explanation/registration remains to be integrated with Auth.
- No Firebase Auth or Firestore operation and no business-event push was performed against `fe-alkhedma`.
- Firebase Messaging `17.1.0` retains the current Backend `fcmToken` contract; migration to Firebase Installation IDs requires a coordinated Backend/API change.
