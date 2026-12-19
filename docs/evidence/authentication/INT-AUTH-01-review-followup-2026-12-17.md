# INT-AUTH-01 — Emulator review follow-up

**WBS / task:** INT-AUTH-01 — Authentication and account journey integration
**Human Owner:** Ramez
**Branch:** `task/INT-AUTH-01-emulator-evidence`
**Base:** `main` at `77a0fccb0ba847bd6999fab467fed3afa21c3d70`
**Evidence date:** 17 December 2026 (Africa/Cairo)

## Firebase Auth and Firestore Emulator checks

Environment: Linux, Python 3.12, pytest 9.2.0, Java 21.0.13, Firebase CLI 15.39.0, Auth and Firestore Emulators, demo project `demo-alkhedma`. Synthetic accounts and a capturing email sender were used; the test did not contact Brevo.

From `backend/`, with the project virtual environment active:

```bash
firebase emulators:exec \
  --config ../firebase.json --project demo-alkhedma --only auth,firestore \
  "PYTHONPATH=src python -m pytest -p no:cacheprovider -q \
  tests/test_authentication_otp.py \
  tests/test_authentication_api.py \
  tests/test_authentication_service.py \
  tests/test_authentication_email.py \
  tests/test_registration_service.py \
  tests/test_password_reset_service.py \
  tests/test_firestore_registration.py \
  tests/test_accounts_profiles.py \
  tests/test_firebase_auth_emulator.py --tb=short"
```

**Result:** 60 passed, 2 existing Firestore positional-filter warnings, 0 skipped. This includes the Customer and Provider Auth Emulator cases (2 passed), including OTP-gated account creation, pre-verification access denial, verified access, password reset, new-password sign-in, and rejection of the old password.

## Flutter and live email limitations

PR #74 separately records the Flutter authentication widget tests: **8 passed** and changed-test analysis passed. This follow-up did not rerun Flutter tests because the Flutter SDK cache was not writable in the current environment. A single physical-device Android run and a Flutter-to-Backend session using the same emulator accounts were not performed.

Live Brevo delivery was not attempted; the Emulator tests use a capturing sender and no provider credential or verified test inbox was available. Inbox delivery and physical Android behavior remain **Not Verified**. No live email was sent.

## Result

The Agent-executable Backend Auth/Accounts journey against Firebase Auth and Firestore Emulators is **Verified — Evidence Available** for the tested Customer and Provider cases. This does not claim complete Flutter-to-Backend end-to-end acceptance, live Brevo delivery, physical Android verification, or task acceptance by the human Owner.
