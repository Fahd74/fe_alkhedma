# BE-NOTIF-01 Verification Evidence

**WBS / task:** BE-NOTIF-01 — Device registration and business-event push delivery
**Human Owner:** Ramez
**Evidence date:** 14 December 2026 (Africa/Cairo)
**Status:** Implemented — Not Verified (Agent-executable checks only)
**Purpose:** Record Agent-executable verification for the device-registration endpoints, the direct post-commit FCM send adapter, technical send-outcome logging, and invalid-token deactivation. This record does not claim task acceptance or physical FCM delivery.

## Scope implemented

- `PUT /api/v1/devices/{deviceId}` and `DELETE /api/v1/devices/{deviceId}` implemented against the frozen `docs/api/openapi.json` contract (`DeviceRegistration`, `DeviceStatus`). Token content is write-only and never returned.
- Device registrations stored one record per installation in `deviceRegistrations/{deviceId}` with the authenticated caller's `accountId`. A live installation cannot be re-bound to another account (403 `FORBIDDEN`); a deactivated installation is reactivated for the signing-in account. Another account's registration is hidden on deactivation (404 `NOT_FOUND`).
- Application capability `NotificationService.notify_business_event(eventType, bookingId, recipientAccountId)` performs one direct best-effort FCM attempt per active recipient device, records the technical outcome, deactivates invalid tokens immediately, and never raises, retries, queues, or schedules work.
- Provider-specific FCM SDK usage is isolated in `backend/src/alkhedma_backend/infrastructure/fcm.py` (`FcmPushSender`), returning classified outcomes: `Sent`, `invalidToken`, `senderMismatch`, `quotaExceeded`, `authError`, `providerFailure`.
- Technical send log records `Attempted` → `Sent`/`Failed` with a safe `failureCategory`, minimal identifiers, and a `retentionExpiresAt` boundary of 30 days. It is separate from business state and is not a Domain notification-event history.
- Push payload contains only `eventType`, `bookingId`, and `notificationId` (data-only message; no Notification block, no private or descriptive content).
- Approved event families derived strictly from SRS v2.1 §9.2 and FR-NOTIF-002/003: `bookingRequested`, `offerSubmitted`, `offerResponded`, `clarificationRequested`, `clarificationResponded`, `appointmentProposed`, `appointmentResponded`, `bookingAccepted`, `bookingRejected`, `bookingCancelled`, `bookingExecutionStatusChanged`. Chat message events (`chatMessage`, `chatMessageSent`) and any unlisted value are rejected without any send.

## Checks run

Environment: Linux, `backend/.venv` Python 3.12, firebase-admin 7.8.0, Flask 3.1.3, pytest 9.2.0. Command run from `backend/`:

```bash
GOOGLE_APPLICATION_CREDENTIALS=/nonexistent/creds.json GCE_METADATA_HOST=127.0.0.1:1 \
  .venv/bin/python -m pytest -q --ignore=tests/test_brevo_email_poc.py
```

Result: **163 passed, 2 failed, 2 skipped** in 2.99s.

- `tests/test_notifications_api.py` — 16 passed: contract envelope, write-only token, refresh, multiple devices, cross-account isolation, logout deactivation, reactivation on login, 404/422/400/401/503 paths.
- `tests/test_notifications_service.py` — 15 passed: all active devices targeted, minimal payload, Sent/Failed logging, invalid-token deactivation, isolated sender exceptions, send-log write failure tolerance, unapproved/chat event rejection, no-device recipient, committed business state unchanged after total push failure, Firestore store round-trip, ownership conflict and missing deactivation.
- `tests/test_fcm_adapter.py` — 4 passed: data-only payload with correct priority, invalid-token classification, other provider failure categories, missing-configuration provider failure.
- The 2 failures are pre-existing on `main` in `tests/test_booking_api.py` (`test_create_booking_returns_201_contract_envelope_and_passes_verified_transport_values`, `test_create_booking_rejects_missing_or_invalid_idempotency_key`) and were reproduced before any BE-NOTIF-01 change; they are unrelated to Notifications.
- 2 skips are Firestore Emulator tests (`FIRESTORE_EMULATOR_HOST` not set). `tests/test_brevo_email_poc.py` was excluded because it performs outbound provider calls in this environment; it is unrelated to Notifications.
- `git diff --check` passed (whitespace check).

Note on the environment: the full suite hangs on unrelated tests when Google Application Default Credentials discovery attempts network metadata lookup. Pointing `GOOGLE_APPLICATION_CREDENTIALS` at a nonexistent path (and `GCE_METADATA_HOST=127.0.0.1:1`) makes the app factory's Firestore wiring fail fast and fall back to `SERVICE_UNAVAILABLE`; no production behavior changes.

## Constraints confirmed by implementation review

- No Queue, Outbox, Worker, Cloud Function, scheduler, or scheduled/automatic retry exists in the new code; each device receives exactly one attempt per event.
- No FCM call or send-log write occurs inside the originating business transaction; the capability is called after the business commit and catches every failure.
- FCM Admin credentials are only read server-side through the existing `get_firebase_app` helper; no credential or token is returned in any API response or committed to Git.
- Firestore Security Rules already deny all client reads/writes outside the approved allowlist, so `deviceRegistrations` and `notificationSendLogs` remain Backend-only without a rules change.

## Open items / not verified

**Project Owner decision update — 16 December 2026:** The send-log collection path is approved as `notificationSendLogs/{sendLogId}`. Automatic 30-day deletion/TTL is canceled. The code at the time of this verification still writes `retentionExpiresAt = attemptedAt + 30 days`, but no Firestore TTL policy or cleanup worker was configured; remove the legacy field in the implementation follow-up. This decision update is not new test evidence.

- **Physical FCM delivery**: not exercised by the Agent (no server credentials, no device); mocked adapter success is not physical-delivery evidence. The `POC-FCM-01` record documents Android token/permission behavior.
- **Physical send-log collection name**: Architecture v1.0.1 §18.2 marks the physical names for technical send-log storage and OTP challenge storage as "to confirm". `notificationSendLogs` is the working collection name used here; the `deviceRegistrations` collection matches the approved catalogue. Confirm the final name before any Firestore TTL/explicit index policy is attached.
- **Historical 30-day field**: at this verification, records carried `retentionExpiresAt = attemptedAt + 30 days`, with no cleanup worker or Firestore TTL policy applied. The Project Owner decision update above cancels automatic expiry; removal of this legacy field remains an implementation follow-up.
- **Event-name catalogue**: the event type strings are derived from SRS v2.1 event families and are internal capability input. Flutter routing (`FL-NOTIF-01`) and business-domain integration (`INT-CHAT-01`, `BE-BOOK-02/03`) must align on these identifiers when they consume the payload.
- **Domain integration**: Booking/Chat/Review modules do not yet invoke `NotificationService.notify_business_event`; wiring each originating domain's post-commit call is the scope of the respective integration tasks.
- **Firestore Emulator transaction tests**: skipped in this environment because `FIRESTORE_EMULATOR_HOST` was not set.

## Acceptance

This file records Agent-executable evidence only. Ramez remains the task Owner and retains final handoff/acceptance authority. Fahd74 is the only required reviewer for non-Fahd-authored PRs.

