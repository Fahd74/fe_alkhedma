# BE-NOTIF-01 — Current verification follow-up

**WBS / task:** BE-NOTIF-01 — Device registration and business-event push delivery
**Human Owner:** Ramez
**Branch:** `task/BE-NOTIF-01-review-followup`
**Base:** `main` at `f6a982f91e0354b552259dcc915438ebc8c0e0a8`
**Evidence date:** 17 December 2026 (Africa/Cairo)

## Checks

Environment: Linux, Python 3.12, pytest 9.2.0, Firestore Emulator v1.22.0 at `127.0.0.1:8080`, project `demo-alkhedma`; synthetic data and anonymous Emulator credentials only.

From `backend/`:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GOOGLE_CLOUD_PROJECT=demo-alkhedma \
GCE_METADATA_HOST=127.0.0.1:1 \
PYTHONDONTWRITEBYTECODE=1 \
PYTHONPATH=/home/ramez/.codex/worktrees/BE-NOTIF-01/fe_alkhedma/backend/src \
/home/ramez/Station/01-Workspace/Sandboxing/fe-alkhedma/fe_alkhedma/backend/.venv/bin/python \
-m pytest -p no:cacheprovider -q \
tests/test_notifications_service.py \
tests/test_notifications_api.py \
tests/test_booking_notifications.py \
tests/test_notifications_emulator.py
```

**Result:** 41 passed, 2 Firestore client warnings, 0 skipped.

## Physical FCM delivery

**Not Verified.** This run did not send a live FCM message. No physical Android installation or server-side FCM credential was available in the Agent environment. Mocked adapter success is not physical-delivery evidence.

The Owner procedure remains documented in [the 15 December follow-up evidence](BE-NOTIF-01-followup-2026-12-15.md#follow-up-item-1--physical-fcm-delivery-not-verified--owner-action-required). Use the approved send-log policy in [the 16 December policy-fix evidence](BE-NOTIF-01-policy-fix-2026-12-16.md): `notificationSendLogs/{sendLogId}`, with no fixed retention, TTL or automatic deletion. Keep FCM credentials server-side; do not add a Queue, Outbox, Worker or scheduled retry.

This evidence confirms the Agent-executable unit/API/Firestore checks only. It does not claim physical push delivery, provider acceptance, or task acceptance by the human Owner.
