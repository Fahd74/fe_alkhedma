# BE-NOTIF-01 Send-Log Policy Fix Evidence

**WBS / task:** BE-NOTIF-01 — Device registration and business-event push delivery

**Human Owner:** Ramez

**Contribution:** Fahd / Codex implementation follow-up

**Date:** 16 December 2026
**Status:** Focused Agent checks passed; physical FCM delivery remains Not Verified; Owner acceptance pending.

## Change

Applied the Project Owner's TECH-03 decision:

- Kept the approved Firestore path `notificationSendLogs/{sendLogId}`.
- Removed `retentionExpiresAt` and the 30-day retention constant from the send-log writer.
- Updated unit and Emulator assertions to verify that the obsolete field is absent.
- Updated the BE-NOTIF-01 field catalogue and task record. The 15 December evidence remains historical and is marked as superseded for current retention behavior.
- No TTL policy, deletion process, queue, outbox, worker, or scheduled retry was added.

## Environment

- Windows, Python 3.11.16, pytest 9.2.0.
- Focused unit/API/business tests imported the source from this worktree using `PYTHONPATH`.
- Persistence tests used Firestore Emulator `cloud-firestore-emulator-v1.22.0` on `127.0.0.1:8080`, project `demo-alkhedma`.
- No live Firebase project, Google credentials, or real user data was used.

## Checks

From `backend/`, focused unit/API/business tests:

```powershell
$env:PYTHONPATH='C:/Users/ASUS/.codex/worktrees/firebase-be-notif/fe_alkhedma/backend/src'
$env:PYTHONDONTWRITEBYTECODE='1'
& 'C:/Users/ASUS/StudioProjects/fe_alkhedma/backend/.venv/Scripts/python.exe' -m pytest -p no:cacheprovider -q tests/test_notifications_service.py tests/test_notifications_api.py tests/test_booking_notifications.py
```

**Result:** 39 passed.

Firestore Emulator persistence tests:

```powershell
$env:PYTHONPATH='C:/Users/ASUS/.codex/worktrees/firebase-be-notif/fe_alkhedma/backend/src'
$env:PYTHONDONTWRITEBYTECODE='1'
$env:FIRESTORE_EMULATOR_HOST='127.0.0.1:8080'
$env:GOOGLE_CLOUD_PROJECT='demo-alkhedma'
$env:GCE_METADATA_HOST='127.0.0.1:1'
& 'C:/Users/ASUS/StudioProjects/fe_alkhedma/backend/.venv/Scripts/python.exe' -m pytest -p no:cacheprovider -q tests/test_notifications_emulator.py
```

**Result:** 2 passed. Two existing Firestore client warnings note positional `where` filters; no test failed.

The Emulator assertions verified send-log `Attempted`/`Sent`/`Failed` behavior and confirmed that `retentionExpiresAt` is absent.

## Limitations

- Physical FCM delivery with a real Android installation and server credentials was not run.
- The full Backend suite was not rerun after this focused policy fix; the 15 December full-suite result is historical.
- Human Owner acceptance remains pending.
