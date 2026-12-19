# BE-NOTIF-01 — Current verification follow-up

**WBS / task:** BE-NOTIF-01 — Device registration and business-event push delivery
**Human Owner:** Ramez
**Branch:** `task/BE-NOTIF-01-review-evidence`
**Base:** `main` at `77a0fccb0ba847bd6999fab467fed3afa21c3d70`
**Evidence date:** 17 December 2026 (Africa/Cairo)

## Checks

Environment: Linux, Python 3.12, pytest 9.2.0, Java 21.0.13, Firestore Emulator v1.22.0 at `127.0.0.1:8080`, project `demo-alkhedma`; synthetic data and anonymous Emulator credentials only.

Start the Firestore Emulator from the repository root:

```bash
java -jar ~/.cache/firebase/emulators/cloud-firestore-emulator-v1.22.0.jar \
  --host 127.0.0.1 --port 8080 --rules firestore.rules --project_id demo-alkhedma
```

From `backend/`, with the project virtual environment active:

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
GOOGLE_CLOUD_PROJECT=demo-alkhedma \
GCE_METADATA_HOST=127.0.0.1:1 \
PYTHONDONTWRITEBYTECODE=1 \
PYTHONPATH=src \
python -m pytest -p no:cacheprovider -q \
tests/test_notifications_service.py \
tests/test_notifications_api.py \
tests/test_booking_notifications.py \
tests/test_notifications_emulator.py --tb=short
```

**Result:** 41 passed, 2 existing Firestore positional-filter warnings, 0 skipped. This run was performed on the review branch against the real Firestore Emulator.

## Physical FCM delivery

**Not Verified.** No live FCM message was sent. A physical Android installation and server-side FCM credential were unavailable in this environment. Mocked adapter success is not physical-delivery evidence.

The Owner procedure remains documented in [the 15 December follow-up evidence](BE-NOTIF-01-followup-2026-12-15.md#follow-up-item-1--physical-fcm-delivery-not-verified--owner-action-required). The approved send-log policy is in [the 16 December policy-fix evidence](BE-NOTIF-01-policy-fix-2026-12-16.md): `notificationSendLogs/{sendLogId}`, with no fixed retention, TTL or automatic deletion. FCM credentials remain server-side; no Queue, Outbox, Worker or scheduled retry is introduced.

This evidence confirms Agent-executable unit/API/Firestore checks only. It does not claim physical push delivery, provider acceptance, or task acceptance by the human Owner.
