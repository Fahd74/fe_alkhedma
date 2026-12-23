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
| Local Backend `create_app()` + live Firebase Admin verification (service-account JSON outside Git via `GOOGLE_APPLICATION_CREDENTIALS`) | **Exit 0 — Verified.** After configuring both `GOOGLE_APPLICATION_CREDENTIALS` and `SUPABASE_SECRET_KEY` in the ignored `backend/.env`, **14/14** extensions initialized `True` with zero `*_dependencies_unavailable` warnings. Live checks on `fe-alkhedma`: Firestore `collections()` = `[]`, Auth `list_users(max_results=1)` succeeded (`HAS_USERS: True`, no PII printed), invalid ID token rejected via `FirebaseTokenError`, FCM v1 `dry_run=True` probe authenticated and rejected the synthetic token (`InvalidArgumentError`), and Supabase `media-private` bucket check passed (`public: False`, `file_size_limit: 5242880`, `['image/jpeg', 'image/png', 'image/webp']`). |
| Brevo read-only inspect (`backend/tools/brevo_email_poc.py --inspect`) | **Exit 0:** `sender_found: true`, `sender_active: true`, `domain_found: false`, `email_send_plans: ["free"]` (consistent with `docs/poc/POC-EMAIL-01.md`). |
| Hosted Backend update & live probe (`https://FahdM002.pythonanywhere.com`) | **Verified.** Fast-forwarded `/home/FahdM002/fe_alkhedma` from `84a3455` to `fcf88c5`, installed `requirements-hosting.txt` in `/home/FahdM002/.virtualenvs/fe-alkhedma-env` (`pip check`: no broken requirements), placed secrets outside Git in `/home/FahdM002/.secrets/` (`chmod 700` dir, `chmod 600` files) with fresh server-generated `APP_SECRET_KEY`, `OTP_HMAC_PEPPER`, and `IDEMPOTENCY_KEY_PEPPER`, updated `/var/www/fahdm002_pythonanywhere_com_wsgi.py` to load env vars before importing `wsgi`, and reloaded the web app (HTTP `200`). Server-side WSGI check returned `EXTENSIONS_COUNT: 14 / 14`, `FALSE_EXTS: []`, `FIRESTORE_COLS: []`, `AUTH_OK: True`, `HAS_USERS: True`, `SUPABASE_BUCKET_OK: True`. Public HTTPS probes: `/health=200`, `/api/v1/accounts/me` (no auth & bad token)=`401` (live Firebase token verification), `/api/v1/provider-services/me=401`, `/api/v1/discovery/providers=401`, `/api/v1/media/upload-sessions=401`, `/api/v1/devices/{id}=401`, `/api/v1/providers/{id}/reviews=401`, `/api/v1/bookings/{id}/chat/messages=401`, `/api/v1/auth/registration-otp=422`, `POST /api/v1/bookings=422`. *(Free plan expires `13 Jan 2027`.)* |

## 4. Remaining items (manual / external — Not Verified)

1. **Physical Android end-to-end Firebase checks** (no physical device connected via `adb` during verification):
   - Sign-in & authorized API call (`/api/v1/accounts/me`) using an APK built without `--dart-define=FIREBASE_*` against `https://fahdm002.pythonanywhere.com`.
   - Real Backend → FCM push delivery (background Arabic `booking_updates` notification, foreground banner, tap routing, `notificationSendLogs` without `retentionExpiresAt`, `invalidToken` deactivation, and no Chat push).
   - Physical permission-denied and no-repeat-prompt scenarios (`POC-FCM-01`).
   - Realtime Chat listener against live `fe-alkhedma` once test accounts/bookings exist.
2. **Security hygiene & operations**:
   - Revoke the unused/unretrieved earlier Firebase IAM key (`7120adf691`) in Google Cloud IAM while keeping active key `537b3e1e06`. (Re-check was blocked by Google sign-in redirect in the browser pane.)
   - Rotate `SUPABASE_SECRET_KEY` after testing and update both local `backend/.env` and `/home/FahdM002/.secrets/alkhedma.env` on PythonAnywhere, then reload.
   - Renew the PythonAnywhere Free web app before **13 January 2027**.
3. **Non-Firebase caveats**:
   - Brevo custom-domain authentication remains unconfigured (`EXT-02`; PoC passed on Free plan with active sender).
   - `applicationId` remains `com.example.fe_alkhedma` — fine for testing, finalize and register a new Firebase Android app before any store release.
   - Note observed during live probe: `POST /api/v1/bookings` returned `422` validation error without an auth header (pre-existing ordering in `bookings.py`, out of scope here).
