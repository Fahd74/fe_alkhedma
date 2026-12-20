# INT-PROV-01 — Provider setup and listing integration

- **Owner** Amir
- **Status** Implemented — Not Verified
- **Environment** Windows, Flutter 3.50.3 / Dart 3.14.3, Python 3.15, local Firestore Emulator

## Scope

- Connect the existing provider setup screen to the shared image selection, compression and Media upload flow. Attach the completed image through the Accounts API.
- Preserve the previous picture on failure and reuse a completed upload when an attachment is explicitly retried.
- Read saved provider data back before showing completion. Retain inputs and avoid resubmitting unchanged, confirmed sections after a partial failure.
- Verify setup, Discovery results, profile changes and existing booking snapshots through Flask and the local Firestore Emulator.

## Automated checks

| Command | Result |
|---|---|
| `flutter test --no-pub --reporter expanded test/features/provider_setup test/features/media` | Passed, 27 tests |
| `flutter analyze --no-pub` | Exit 1 with informational diagnostics; the run reported no errors or warnings |
| `flutter analyze --no-pub --no-fatal-infos` | Passed, 85 informational diagnostics |
| `firebase emulators:exec --only firestore --project demo-alkhedma --non-interactive "backend/.venv/Scripts/python.exe -m pytest -q backend/tests/test_provider_management.py backend/tests/test_provider_management_emulator.py backend/tests/test_discovery_emulator.py backend/tests/test_provider_setup_integration.py"` | Passed, 13 tests, 2 SDK warnings |
| `git diff --check` | Passed |

The Flask integration test uses synthetic identities and a picture-validation stub. The Flutter tests use test doubles for external services. The emulator test confirms that an incomplete setup is absent from search, a completed setup appears, updated profile/service/coverage data appears in search, and an existing booking snapshot remains unchanged.

## Limits

- Live Supabase upload and download through the new provider screen were not run. The isolated checkout has no configured live test credentials.
- Android device picker and visual comparison with Figma were not run.
- No production deployment or external service configuration was performed.
