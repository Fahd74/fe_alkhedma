# BE-NOTIF-01 Follow-up Verification Evidence

**WBS / task:** BE-NOTIF-01 — Device registration and business-event push delivery
**Human Owner:** Ramez
**Evidence date:** 15 December 2026 (Africa/Cairo)
**Context:** Post-acceptance review follow-up on the merged BE-NOTIF-01 PR (#40). The reviewer asked for three follow-up items: (1) physical FCM delivery with a device and valid credentials, (2) a Firestore Emulator run, and (3) review of the two pre-existing failures and two skipped tests with the outcome recorded.
**Status:** Emulator verification complete; physical FCM delivery still Not Verified / Owner action required.

> Historical note (16 December 2026): this run accurately records the implementation and tests as they existed on 15 December, including the then-present `retentionExpiresAt` field. Project Owner decision TECH-03 superseded that retention behavior. The 16 December follow-up removes the field and reruns the affected tests; use that newer evidence for current behavior.

## Environment

- Linux, `backend/.venv` Python 3.12, firebase-admin 7.8.0, Flask 3.1.3, pytest 9.2.0.
- Firestore Emulator: `cloud-firestore-emulator-v1.22.0.jar` (cached in `~/.cache/firebase/emulators/`), run directly with Java 21 because the `firebase` CLI is not installed in this environment:

```bash
java -jar ~/.cache/firebase/emulators/cloud-firestore-emulator-v1.22.0.jar \
  --host 127.0.0.1 --port 8080 --project_id alkhedma-test
```

- All emulator tests use the anonymous emulator credential pattern already used by `test_provider_management_emulator.py`; no live Google credentials are used.

## Follow-up item 2 — Firestore Emulator run: PASS

```bash
cd backend
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GOOGLE_CLOUD_PROJECT=alkhedma-test GCE_METADATA_HOST=127.0.0.1:1 \
  .venv/bin/python -m pytest -q \
  tests/test_firestore_booking_emulator.py \
  tests/test_provider_management_emulator.py \
  tests/test_discovery_emulator.py \
  tests/test_notifications_emulator.py
```

Result on a clean emulator: **13 passed** in 12.21s.

- `test_firestore_booking_emulator.py` — 9 passed (atomic/idempotent booking creation, negotiation, clarification, lifecycle, participant scoping, pagination).
- `test_provider_management_emulator.py` — 1 passed (atomic provider replacement and discovery projection).
- `test_discovery_emulator.py` — 1 passed (Discovery query/deterministic ordering).
- `test_notifications_emulator.py` — **2 passed (new for this follow-up)**: device registration lifecycle/ownership and technical send-log `Attempted`/`Sent`/`Failed` + 30-day retention against the real emulator.

The new `backend/tests/test_notifications_emulator.py` verifies the actual BE-NOTIF-01 Firestore stores rather than only the fake store:

- One record per installation in `deviceRegistrations/{deviceId}` with `deviceRegistrationId`, `deviceId`, `accountId`, `fcmToken`, `active`, `createdAt`, `updatedAt`.
- Same-account refresh preserves `createdAt` and updates `fcmToken`; `list_active` returns only active records.
- A live installation cannot be re-bound to another account (`DeviceOwnedByAnotherAccount`); deactivation sets `active=false` and adds `deactivatedAt`; a deactivated installation can be reactivated by a different account; another account cannot deactivate it (`DeviceRegistrationNotFound`).
- `notificationSendLogs/{id}` is `Attempted` with null `completedAt`/`failureCategory`/`providerMessageId`, then `Sent` with `providerMessageId` or `Failed` with `failureCategory`; `retentionExpiresAt - attemptedAt == 30 days`.

### Known pre-existing flake (not caused by BE-NOTIF-01)

`tests/test_firestore_booking_emulator.py::test_text_clarification_lifecycle_is_atomic_repeatable_and_participant_scoped` is order/state dependent. It asserts the order of an unordered `statusHistory` stream and can fail once the emulator has accumulated state from earlier runs. Running the file as its own suite against a freshly started emulator passes (9 passed). This is a Booking test issue on `main`, outside BE-NOTIF-01 scope; it should be fixed by ordering the `statusHistory` query by `createdAt` in the BE-BOOK-03 test. On a clean emulator the full emulator set is 13 passed.

## Follow-up item 3 — two pre-existing failures and skipped tests: outcome

### The two `test_booking_api.py` failures: RESOLVED on `main`

The original BE-NOTIF-01 evidence (14 Dec) recorded two failures in `tests/test_booking_api.py`:

- `test_create_booking_returns_201_contract_envelope_and_passes_verified_transport_values`
- `test_create_booking_rejects_missing_or_invalid_idempotency_key`

Root cause: the shared `body()` fixture hard-coded `requestedAppointmentAt = "2026-12-14T10:30:00Z"`. Once that date passed, Booking validation correctly returned `422` (`must_be_future`) instead of the expected `201`/`400`.

Outcome: already fixed on `main` by the date-relative fixture (`datetime.now(timezone.utc) + timedelta(days=1)`); `tests/test_booking_api.py` now reports **8 passed**. No BE-NOTIF-01 change was required. Re-confirmed on the follow-up branch.

### The skipped tests: now executed under the Emulator

On the original snapshot the two skipped tests were the Firestore Emulator tests (skipped because `FIRESTORE_EMULATOR_HOST` was unset). `main` now contains 13 emulator tests across Booking, Provider Management, Discovery and Notifications. Without the emulator they are skipped by the existing `skipif` guards; with `FIRESTORE_EMULATOR_HOST` set they execute, and all 13 pass on a clean emulator as shown above.

## Non-emulator suite result

```bash
cd backend
GOOGLE_APPLICATION_CREDENTIALS=/nonexistent/creds.json GCE_METADATA_HOST=127.0.0.1:1 \
  .venv/bin/python -m pytest -q --ignore=tests/test_brevo_email_poc.py
```

Result: **227 passed, 13 skipped, 0 failed** in 5.21s. The 13 skips are exactly the emulator tests above (they run in the emulator command). No `test_booking_api.py` failures remain.

## Follow-up item 1 — physical FCM delivery: Not Verified / Owner action required

This item cannot be executed by the Agent in this environment: there is no physical Android device, no FCM server service-account credential, and no APNs/FCM registration for a real app installation. A mocked adapter success is not physical-delivery evidence, and the reviewer's comment correctly requires a real device.

Recommended Owner procedure (to be recorded as evidence when run):

1. Configure a real Firebase project and keep the FCM service account server-side only (never in Flutter or Git).
2. Build/install the Android app on a physical device, sign in, and confirm `PUT /api/v1/devices/{deviceId}` registers an active `deviceRegistrations` record with a real token.
3. From a trusted Backend environment call `NotificationService.notify_business_event(...)` (or trigger an approved business event after commit) and confirm:
   - the device receives the data-only push (`eventType`, `bookingId`, `notificationId`);
   - `notificationSendLogs` records `Attempted` → `Sent` with a provider message ID;
   - an invalid/unregistered token produces `Failed`/`invalidToken` and deactivates the device registration.
4. Capture the device screenshot/notification, the send-log document, and the app log in the task evidence folder.

Until that is done, physical delivery, token lifecycle, and provider acceptance remain **Not Verified**.

## Files added/changed in this follow-up

- `backend/tests/test_notifications_emulator.py` (new) — real Emulator coverage for the Notifications stores.
- `docs/evidence/notifications/BE-NOTIF-01-followup-2026-12-15.md` (this file).
- `docs/database/SH-DB-01-field-catalogue.md` — added the BE-NOTIF-01 implemented-fields section required by the task DoD.
- `docs/agent/TASK_REGISTER.md` — status/evidence update.

## Limitations / open items

- Physical FCM delivery and credential-backed live sends remain Not Verified (Owner/device action).
- The physical `notificationSendLogs` collection name is still a working name pending Architecture §18.2 confirmation.
- 30-day retention is recorded as `retentionExpiresAt`; no Firestore TTL policy or cleanup worker is configured, and a worker would conflict with the no-worker constraint.
- The Booking emulator clarification test is order/state dependent (pre-existing, BE-BOOK-03 scope).
- Domain modules do not yet call `notify_business_event`; per-domain post-commit wiring belongs to the respective integration tasks.

## Acceptance

This record is Agent-executable evidence for the emulator and non-emulator suites, plus a documented Owner procedure for physical delivery. Ramez remains the task Owner and retains final handoff/acceptance authority.
