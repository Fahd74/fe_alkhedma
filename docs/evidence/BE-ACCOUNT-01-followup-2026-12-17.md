# BE-ACCOUNT-01 — Profile projection review follow-up

**WBS / task:** BE-ACCOUNT-01 — UserAccount and role-specific profile APIs
**Human Owner:** Ramez
**Branch:** `task/BE-ACCOUNT-01-review-followup`
**Base:** `main` at `77a0fccb0ba847bd6999fab467fed3afa21c3d70`
**Evidence date:** 17 December 2026 (Africa/Cairo)

## Change

- Bounded the in-transaction `providerDiscoveryEntries` query to 28 results: the approved maximum of 27 plus one overflow row. More than 27 entries raises an invariant error before any writes are queued, so invalid fan-out cannot leave the account and projections partially updated.
- Added API tests for a Provider with no Discovery entries and for clearing a profile picture from UserAccount and its Discovery card.
- Added Firestore Emulator tests for a successful 27-entry transaction and rejection of 28 entries without partial writes.

The 27-entry limit follows Architecture v1.0.1 §18.6 and the Provider Management / Discovery rule of one projection per covered Egyptian governorate.

## Environment

Linux, Python 3.12, pytest 9.2.0, Java 21.0.13, Firestore Emulator v1.22.0 at `127.0.0.1:8080`, project `demo-alkhedma`. Tests use synthetic data and anonymous Emulator credentials only; no live Firebase project or user data was accessed.

The task venv did not include Pillow. For the backend-wide run, the system-installed Pillow 10.2.0 was exposed to that venv through a temporary import-path shim outside the repository; the normal project venv should have the declared backend dependencies installed. No project or dependency files were changed.

## Checks

Start the Firestore Emulator from the repository root:

```bash
java -jar ~/.cache/firebase/emulators/cloud-firestore-emulator-v1.22.0.jar \
  --host 127.0.0.1 --port 8080 --rules firestore.rules --project_id demo-alkhedma
```

From `backend/`, with the project virtual environment active and its dependencies available, run the focused account and adjacent module checks:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GOOGLE_CLOUD_PROJECT=demo-alkhedma \
GCE_METADATA_HOST=127.0.0.1:1 \
PYTHONDONTWRITEBYTECODE=1 \
PYTHONPATH=src \
python -m pytest -p no:cacheprovider -q \
tests/test_accounts_profiles.py \
tests/test_accounts_profiles_emulator.py \
tests/test_provider_management_emulator.py \
tests/test_discovery_emulator.py \
tests/test_notifications_api.py \
tests/test_notifications_service.py \
tests/test_notifications_emulator.py \
tests/test_booking_notifications.py --tb=short
```

**Result:** 64 passed, 3 existing Firestore positional-filter warnings, 0 skipped. The dedicated account/API and Emulator files also passed independently: 21 passed, including the 27-entry commit and 28-entry no-partial-write cases.

With the project virtual environment active, Backend-wide suite excluding the external email PoC file:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GOOGLE_CLOUD_PROJECT=demo-alkhedma \
GCE_METADATA_HOST=127.0.0.1:1 \
PYTHONDONTWRITEBYTECODE=1 \
PYTHONPATH=src \
python -m pytest -p no:cacheprovider -q \
  --ignore=tests/test_brevo_email_poc.py --tb=short
```

**Result:** 324 passed, 2 skipped, 12 warnings, 8 subtests passed. The skips are Firebase Auth Emulator tests that require both Auth and Firestore Emulators through `firebase emulators:exec`. `tests/test_brevo_email_poc.py` was excluded because it exercises an external email provider; no live email was sent.

`git diff --check` — passed.

## Result and limitations

The account projection change and real Firestore transaction behavior are **Verified — Evidence Available**. The two Auth Emulator skips and excluded external email PoC are outside this account projection follow-up. Task acceptance and task-register status remain with the human Owner.
