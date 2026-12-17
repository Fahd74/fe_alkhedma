# BE-ACCOUNT-01 — Profile projection review follow-up

**WBS / task:** BE-ACCOUNT-01 — UserAccount and role-specific profile APIs
**Human Owner:** Ramez
**Branch:** `task/BE-ACCOUNT-01-review-followup`
**Base:** `main` at `f6a982f91e0354b552259dcc915438ebc8c0e0a8`
**Evidence date:** 17 December 2026 (Africa/Cairo)

## Change

- Bounded the in-transaction `providerDiscoveryEntries` query to 28 results: the approved maximum of 27 plus one overflow row. More than 27 entries raises an invariant error before any writes are queued, so an invalid fan-out cannot leave the account and projections partially updated.
- Added API tests for a Provider with no Discovery entries and for clearing a profile picture from both UserAccount and its Discovery card.
- Added Firestore Emulator tests for a successful 27-entry transaction and for rejecting 28 entries without partial writes.

The 27-entry limit follows Architecture v1.0.1 §18.6 and the Provider Management / Discovery rule of one projection per covered Egyptian governorate.

## Environment

- Linux, Python 3.12, pytest 9.2.0, Java 21.0.13.
- Firestore Emulator v1.22.0 at `127.0.0.1:8080`, project `demo-alkhedma`.
- Synthetic account/projection data only; anonymous Emulator credentials; no live Firebase project or user data.

## Checks

From `backend/`, with the Firestore Emulator running:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GOOGLE_CLOUD_PROJECT=demo-alkhedma \
GCE_METADATA_HOST=127.0.0.1:1 \
PYTHONDONTWRITEBYTECODE=1 \
PYTHONPATH=/home/ramez/.codex/worktrees/BE-ACCOUNT-01/fe_alkhedma/backend/src \
/home/ramez/Station/01-Workspace/Sandboxing/fe-alkhedma/fe_alkhedma/backend/.venv/bin/python \
-m pytest -p no:cacheprovider -q \
tests/test_accounts_profiles.py \
tests/test_accounts_profiles_emulator.py \
tests/test_provider_management_emulator.py \
tests/test_discovery_emulator.py \
tests/test_notifications_api.py \
tests/test_notifications_service.py \
tests/test_notifications_emulator.py \
tests/test_booking_notifications.py
```

**Result:** 64 passed, 3 existing Firestore client warnings, 0 skipped.

`git diff --check` — passed.

The complete Backend suite was also attempted with `--ignore=tests/test_brevo_email_poc.py`. Collection stopped at `tests/test_media_api.py` because this environment's Python environment lacks Pillow (`ModuleNotFoundError: No module named 'PIL'`); that suite did not run. No dependency was installed to alter the user's environment.

An initial Emulator fixture attempt failed because its synthetic UserAccount omitted `createdAt`; the fixture was corrected and the final 64-test run above passed. The first default-sandbox Emulator attempt stalled on loopback access; the final run used the authorized loopback test environment.

## Result and limitations

The account projection changes and relevant Firestore Emulator behavior are **Verified — Evidence Available** for this part. The full Backend suite remains unverified because of the missing Pillow test dependency. Task acceptance and task-register status remain with the human Owner.
