# Firebase setup consolidation and live check — `fe-alkhedma`

**Date:** 23 December 2026 (Africa/Cairo)  
**Branch:** `task/firebase-setup-consolidation` (consolidated Firebase setup/verification PR authorized directly by `Fahd74`, base `origin/main` at `fcf88c5`)  
**Project:** `fe-alkhedma` (Project Number `715259512493`, Android package `com.example.fe_alkhedma`)

No secrets, API keys, service-account JSON contents, device tokens, or user emails are recorded in this document.

## 1. Live Firebase Console & CLI verification

| Area | Status | Observed evidence |
|---|---|---|
| Billing plan | **Verified — Spark** | Firebase Console Project Overview showed **Spark (`No cost ($0/month)`)**; no Blaze or billing enabled. |
| Registered Android app | **Verified — Active** | `firebase apps:list --project fe-alkhedma` returned `1:715259512493:android:859b049abc9a5c6af8e824` (`com.example.fe_alkhedma`, `ACTIVE`). |
| Authentication providers | **Verified** | Console → Authentication → Sign-in method: **Email/Password Enabled** (only provider enabled); **Phone disabled / not added**. |
| Cloud Messaging | **Verified** | Console → Project Settings → Cloud Messaging: **Firebase Cloud Messaging API (V1) Enabled**; **Legacy API Disabled**. |
| Firestore database | **Verified — Empty** | `firebase firestore:databases:list --project fe-alkhedma`: `(default)` (`FIRESTORE_NATIVE`, `STANDARD`, `eur3`, `freeTier: true`, created `2026-12-16`). Console Data tab showed no top-level collections (`"Your database is ready to go. Just add data."`). |
| Discovery backfill | **Not needed currently** | Firestore `(default)` is empty (0 documents in `providerDiscoveryEntries`). |
| Firebase Storage | **Verified — Not initialized** | Console → Build → Storage shows **Upgrade project** (Blaze required). Intentionally left disabled; MVP uses Supabase Storage Free. |
| Firestore Security Rules | **Verified — Deployed** | Released `firestore.rules` to `cloud.firestore` on `2026-12-23` (Console release timestamp `Today • 7:39 am`, replacing previous `Dec 16, 2026 • 7:11 am` release). Allows only approved `providerDiscoveryEntries`, `bookings`, and `bookingChats/{bookingId}/messages` participant reads; denies all other paths and all direct client writes. |
| Firestore composite indexes | **Verified — 13/13 Enabled** | Deployed `firestore.indexes.json` (previously 0 indexes on `fe-alkhedma`). `firebase firestore:indexes --project fe-alkhedma` returned 13 composite indexes (`4 bookings`, `8 providerDiscoveryEntries`, `1 reviews`, `0 fieldOverrides`). Console → Indexes (Manual) showed all **13 Enabled** (none Building or Error). |

## 2. Repository changes

- **`.firebaserc`**: added default project alias `fe-alkhedma`.
- **`firebase.json`**: updated Firestore emulator port from `8080` to `8180` (requested decision).
- **`backend/tools/seed_firestore_emulator.ps1` & `backend/tools/test_firestore_queries.ps1`**: aligned default `$EmulatorPort` with `firebase.json` (`8180`).
- **`.gitignore`**: added `/android/app/google-services.json` and `/.env.firebase.json` so local Firebase client config stays untracked.
- **`android/settings.gradle.kts` & `android/app/build.gradle.kts`**: declared `com.google.gms.google-services` `4.6.0` (compatible with AGP `9.1.1` / Gradle `9.3.1`) and applied it conditionally when `android/app/google-services.json` exists locally. Builds without the file (e.g., CI using `--dart-define`) continue to work.
- **`lib/core/firebase/firebase_configuration.dart` & `lib/core/config/firebase_app_configuration.dart`**: unified Firebase initialization into `FirebaseConfiguration` (explicit 4-flag `--dart-define` options take priority; otherwise falls back to native `Firebase.initializeApp()` backed by `google-services.json`). Preserved `FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false)`. Made `isConfigured` reflect `Firebase.apps.isNotEmpty || options != null`. Converted `FirebaseAppConfiguration` into a thin facade.
- **`lib/main.dart`**: removed unused `firebase_app_configuration.dart` import and used the boolean result of `FirebaseConfiguration.initialize()` to register `FirebaseMessaging.onBackgroundMessage` and `NotificationTapCoordinator` even when initialized from `google-services.json`.
- **`backend/.env.example`**: documented commented `GOOGLE_APPLICATION_CREDENTIALS` placeholder (no secret value).
- **`test/core/firebase/firebase_configuration_test.dart`**: added unit tests covering `--dart-define` priority, native default fallback, failed-init safety, already-initialized Firestore configuration, and the `FirebaseAppConfiguration` facade.

## 3. Automated checks run

Environment: Windows, Flutter 3.50.3 / Dart 3.14.3, Temurin JDK 25.0.5.1, Firebase CLI 16.0.1, Node.js, worktree `.worktrees/firebase-setup`.

| Command | Result |
|---|---|
| `firebase emulators:exec --project demo-sh-sec-01 --only firestore --config .worktrees/firebase-setup/firebase.json "npm --prefix security/rules-tests test"` | **Exit 0 — 11 passed, 0 failed, 0 skipped** (on port `8180`). |
| `firebase deploy --only firestore:rules,firestore:indexes --project fe-alkhedma --config .worktrees/firebase-setup/firebase.json --non-interactive` | **Exit 0 — Rules compiled/released and 13 indexes deployed.** |
| `firebase firestore:indexes --project fe-alkhedma --non-interactive` | **Exit 0 — 13 composite indexes, 0 fieldOverrides.** |
| `flutter pub get --offline --directory .worktrees/firebase-setup` | **Exit 0.** |
| `flutter analyze --no-pub --no-fatal-infos lib/core/firebase lib/core/config/firebase_app_configuration.dart lib/main.dart test/core/firebase test/core/network/api_client_test.dart` | **Exit 0 — 0 errors, 0 warnings** (5 pre-existing Flutter `material.dart` deprecation infos in `lib/main.dart`). |
| `flutter test --no-pub --reporter compact test/core/firebase test/core/network/api_client_test.dart test/features/notifications` | **66 passed, 0 failed.** *(Initial command also passed invalid path `test/features/auth`; rerun below used `test/features/authentication`.)* |
| `flutter test --no-pub --reporter compact test/features/authentication` | **Exit 0 — 18 passed, 0 failed.** |
| `flutter build apk --debug --no-pub` *(without `--dart-define=FIREBASE_*`)* | **Exit 0 — `build/app/outputs/flutter-apk/app-debug.apk` built (930.6s cold worktree build).** Verified `build/app/generated/res/processDebugGoogleServices/values/values.xml` contains `project_id=fe-alkhedma`, `gcm_defaultSenderId=715259512493`, and `google_app_id=1:715259512493:android:859b049abc9a5c6af8e824` (API keys redacted). |
| `git check-ignore -v android/app/google-services.json` | Ignored by `.gitignore:51:/android/app/google-services.json`. |
| Runtime APK launch on `Pixel_7a` headless emulator (no `--dart-define=FIREBASE_*`) | **Exit 0 — Verified.** `logcat` recorded `FirebaseApp: Device unlocked: initializing all Firebase APIs for app [DEFAULT]`, `FirebaseInitProvider: FirebaseApp initialization successful`, and `FLTFireContextHolder: received application context.` with no `AndroidRuntime:E` crashes; `topResumedActivity` was `com.example.fe_alkhedma/.MainActivity`. *(Cold-boot headless System UI ANR dialog covered visual text; emulator stopped cleanly afterward.)* |
| Local Backend `create_app()` + live Firebase Admin verification (service-account JSON outside Git via `GOOGLE_APPLICATION_CREDENTIALS`) | **Exit 0 — Verified.** **13/14** extensions initialized `True` (zero `*_dependencies_unavailable` warnings; only `media_service: False` because `SUPABASE_SECRET_KEY` is empty). Live checks on `fe-alkhedma`: Firestore `collections()` = `[]`, Auth `list_users(max_results=1)` succeeded (`HAS_USERS: True`, no PII printed), invalid ID token rejected via `FirebaseTokenError`, FCM v1 `dry_run=True` probe authenticated and rejected the synthetic token (`InvalidArgumentError`), and Flask routes returned `/health=200`, `/api/v1/accounts/me=401` (no auth & bad token), `/api/v1/devices/{id}=401`, `/api/v1/discovery/providers=401`. |
| Brevo read-only inspect (`backend/tools/brevo_email_poc.py --inspect`) | **Exit 0:** `sender_found: true`, `sender_active: true`, `domain_found: false`, `email_send_plans: ["free"]` (consistent with `docs/poc/POC-EMAIL-01.md`). |
| Live probe of `https://fahdm002.pythonanywhere.com` | `/health` returned `200`, `/api/v1/auth/registration-otp` returned `422`, `/api/v1/auth/register` and `/password-reset` returned `405`; `/api/v1/accounts/me`, `/providers`, `/discovery/providers`, `/bookings`, `/media/upload-sessions`, `/reviews`, `/provider/service`, and `/devices/{id}` returned Flask default **`404`** (deployed commit is outdated). |

## 4. Remaining items (manual / external — Not Verified)

1. **Hosted Backend (`fahdm002.pythonanywhere.com`)**: pull latest `main`, upload a `fe-alkhedma` service-account JSON **outside Git**, configure environment variables in WSGI (`backend/wsgi.py` does not call `load_dotenv()` automatically), including `FIREBASE_PROJECT_ID=fe-alkhedma`, `GOOGLE_APPLICATION_CREDENTIALS`, `SUPABASE_SECRET_KEY`, `BREVO_*`, and peppers/secret key, then reload the web app.
2. **Physical Android end-to-end Firebase checks**:
   - Sign-in & authorized API call (`/api/v1/accounts/me`) using an APK built without `--dart-define=FIREBASE_*` against the updated Backend.
   - Real Backend → FCM push delivery (background Arabic `booking_updates` notification, foreground banner, tap routing, `notificationSendLogs` without `retentionExpiresAt`, `invalidToken` deactivation, and no Chat push).
   - Physical permission-denied and no-repeat-prompt scenarios (`POC-FCM-01`).
   - Realtime Chat listener against live `fe-alkhedma` once test accounts/bookings exist.
3. **Non-Firebase MVP services**:
   - Supabase Storage (`media-private`): `SUPABASE_SECRET_KEY` is still empty locally (`EXT-01`; `POC-MEDIA-01` already passed for `media-poc` on 15 Dec 2026).
   - Brevo Email OTP: custom-domain authentication remains unconfigured (`EXT-02`; PoC passed on Free plan with active sender).
   - PythonAnywhere Free: monthly renewal reminder (`EXT-04`).
4. **Pre-release note**: `applicationId` remains `com.example.fe_alkhedma` — fine for testing, finalize and register a new Firebase Android app before any store release.
5. **Firebase key hygiene**: revoke any unused/unretrieved IAM key generated during earlier console troubleshooting.
