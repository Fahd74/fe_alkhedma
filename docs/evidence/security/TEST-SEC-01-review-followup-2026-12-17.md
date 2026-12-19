# TEST-SEC-01 — Review follow-up verification

**WBS / task:** TEST-SEC-01 — Security Rules and authorization negative/positive suite
**Human Owner:** Ramez
**Branch:** `task/TEST-SEC-01-rules-rerun`
**Base:** `main` at `77a0fccb0ba847bd6999fab467fed3afa21c3d70`
**Evidence date:** 17 December 2026 (Africa/Cairo)

## Rules Emulator rerun including BE-ACCOUNT-01 PR #71 source

Environment: Linux, Node.js 26.8.1, npm 11.19.0, Java 21.0.13, Firestore Emulator v1.22.0 on loopback, project `demo-sh-sec-01`. Synthetic fixture data only; no production Firebase project or user data.

The review noted that original PR #75 had not covered the then-open BE-ACCOUNT-01 follow-up PR #71. To cover that source state, the Rules Emulator suite was run from the BE-ACCOUNT-01 review branch at commit `a812f4b3a7d962768ce1fe958598cf63602fbc6b` (`task/BE-ACCOUNT-01-review-followup`), which includes #71's account transaction changes and latest `main`.

Start Firestore Emulator from the repository root:

```bash
java -jar ~/.cache/firebase/emulators/cloud-firestore-emulator-v1.22.0.jar \
  --host 127.0.0.1 --port 8080 --rules firestore.rules --project_id demo-sh-sec-01
```

Run in `security/rules-tests` on the BE-ACCOUNT-01 review branch:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 npm test
```

**Result:** 4 consecutive runs; each run **11 passed, 0 failed, 0 skipped**.

## Backend authorization and account checks on the same PR #71 source

From `backend/`, with the project virtual environment active and the Firestore Emulator running:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GOOGLE_CLOUD_PROJECT=demo-sh-sec-01 \
GCE_METADATA_HOST=127.0.0.1:1 \
PYTHONDONTWRITEBYTECODE=1 \
PYTHONPATH=src \
python -m pytest -p no:cacheprovider -q \
tests/test_identity_access.py \
tests/test_accounts_profiles.py \
tests/test_accounts_profiles_emulator.py \
tests/test_chat_api.py --tb=short
```

**Result:** 54 passed, 0 skipped. This includes BE-ACCOUNT-01's 27-entry transaction success and 28-entry rejection without partial writes.

## Limitations

The review-specific gap is addressed by rerunning both Rules and Backend authorization/account tests on the BE-ACCOUNT-01 #71 source state. These are local Emulator checks only; they do not imply production deployment or human acceptance of TEST-SEC-01 or BE-ACCOUNT-01.
