# TEST-SEC-01 Verification Evidence — 17 Dec 2026

**Human Owner:** Ramez

**Branch:** `task/TEST-SEC-01-security-rules-suite`

**Base revision:** `f6a982f` (`main` at execution start)

## Scope verified

- Approved Customer and Provider reads for Discovery, Booking, and participant Chat paths.
- Rejection for unauthenticated, unmapped, pending, mismatched, and unsupported identities.
- Booking ownership and query constraints, participant access, Booking state, and safe Chat message projection.
- Denial of direct client writes to Discovery, Booking, UserAccount, role profiles, and Chat messages.
- Denial of private identity mappings and unapproved resources.

The tests use isolated synthetic fixtures in Firebase Emulator demo projects. No production data or Firebase project was used. Firestore Rules were not changed.

## Checks

Environment: Node.js v26.8.1, npm 11.19.0, Firebase CLI 15.39.0, Java 21.0.13.1, Python virtual environment in `backend/.venv`.

| Command | Environment | Result |
|---|---|---|
| `npm run test:emulator` (in `security/rules-tests`) | Firestore Emulator, project `demo-sh-sec-01` | **11 passed, 0 failed, 0 skipped** |
| `npm run test:emulator` (three repeat runs) | Same isolated setup | **11 passed, 0 failed, 0 skipped** on each run |
| `backend/.venv/bin/python -m pytest -q backend/tests/test_identity_access.py backend/tests/test_accounts_profiles.py backend/tests/test_chat_api.py` | Local Python environment; no external Firebase service | **49 passed** |
| `npx --yes firebase-tools@15.39.0 emulators:exec --project demo-test-sec-01 --only firestore --config firebase.json "FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GOOGLE_CLOUD_PROJECT=demo-test-sec-01 backend/.venv/bin/python -m pytest -q backend/tests/test_accounts_profiles.py backend/tests/test_chat_emulator.py` | Firestore Emulator | **31 passed** |
| `git diff --check` | Local checkout, after test and evidence updates | Passed |

Firebase CLI reported that Firebase Tools 16 will drop support for Java versions below 25. The pinned Firebase Tools 15.39.0 completed all four Rules Emulator runs successfully on Java 21.

## Limitations

- `BE-ACCOUNT-01` follow-up PR #71 remains open. These results cover the implementation present on `main` at `f6a982f`; they do not claim verification of that unmerged follow-up branch.
- No production Firestore deployment or live external service was accessed.
- This evidence records Agent-executable checks; it does not mark the WBS task as human accepted.
