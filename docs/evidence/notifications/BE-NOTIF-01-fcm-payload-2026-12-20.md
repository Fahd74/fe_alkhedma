# BE-NOTIF-01 — Generic Arabic FCM notification payload, 20 Dec 2026

**WBS ID:** BE-NOTIF-01 (Device registration and business-event push delivery)
**Human Owner:** Ramez
**Status recommended:** Implemented — Not Verified (physical FCM delivery)
**PR:** #112, branch `task/BE-NOTIF-01-fcm-arabic-notification`
**Merge order:** before PR #113 (BE-BOOK-01), whose new notification
dispatches rely on this payload shape.

## Change (approved decision D-01, ISS-03c backend part)

`FcmPushSender` previously sent a data-only message, which Android does not
display in the background. It now sends, alongside the unchanged minimal
`data` payload (`eventType`, `bookingId`, `notificationId`):

- a generic Arabic `messaging.Notification` (title `تحديث الحجز`, one short
  body per approved event type, generic fallback for unknown types) with
  zero private booking details, names, addresses, prices, or message
  content;
- Android: `priority="high"` plus `AndroidNotification` with
  `channel_id="booking_updates"` and `default_sound=True`. The same channel
  ID is declared as the manifest default channel
  (`com.google.firebase.messaging.default_notification_channel_id`), so
  background display works before the Flutter side creates the channel
  with its Arabic name/importance; creating a channel with this ID later
  only updates its presentation;
- iOS: `APNSConfig` with `apns-priority: 10` and `apns-push-type: alert`
  headers and `Aps(sound="default")`. No aps alert/badge is set: FCM fills
  the alert from the generic top-level notification, and no badge count is
  known server-side.

The `data` payload shape is unchanged, so the Flutter tap router and
PR #113's dispatch contexts stay compatible. No queue, outbox, worker, or
retry was introduced; sends remain direct, single-attempt, post-commit
best-effort.

## Verification (agent-executed, 20 Dec 2026)

- `pytest tests/test_fcm_adapter.py tests/test_notifications_service.py -q`
  — see PR body for the count. Coverage now parametrises **all 11 approved
  event types** (`APPROVED_EVENT_TYPES`) with their exact Arabic body,
  channel/APNS fields, unchanged data payload, and no private IDs in the
  visible text; a newly approved event type fails the test until it gets
  its own body.
- Full backend suite, emulator/live tests skipped as recorded by pytest:
  `PYTHONPATH=.:src pytest -q` — see PR body for the exact result.
- Physical-device FCM delivery (background display, sound, tap routing):
  **Not Verified** in this round.

## Remaining

- Human (Fahd) review and merge of PR #112 (before #113); the agent does
  not approve or merge.
- Physical FCM proof remains an owner follow-up.
- TASK_REGISTER status for BE-NOTIF-01 is refreshed in this PR.
