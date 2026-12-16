# Backend Module Context — Notifications

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation guidance — event/delivery behavior approved; FCM physical delivery and complete API contract remain unverified/open.  
**Canonical sources:** Architecture v1.0.1 EN; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1.

> Notifications is a delivery capability only. It does not own Booking business events, reminder scheduling, an in-app notification center, or a durable user-facing notification history.

## 1. Purpose and ownership boundary

The Notifications Backend module registers device installations and attempts FCM delivery for approved business events after their owning business transaction has committed.

### Owns

- DeviceRegistration records, one per app installation/device.
- Registration-token association with the authenticated account.
- Direct post-commit Firebase Cloud Messaging send attempts.
- Technical attempt outcomes (Attempted, Sent, Failed).
- Invalid/unregistered token deactivation.

### Does not own

- Booking, offer, appointment, clarification, cancellation, or execution-status business rules.
- The decision to commit or roll back a business operation.
- A NotificationEvent Domain entity or notification-event business history.
- In-app notification center/history/preferences.
- Deadline, periodic, or follow-up reminder scheduling.
- Chat-message notifications.
- Client-side FCM server credentials or privileged Firebase Admin operations.

The originating Domain remains responsible for its business mutation and for invoking the approved notification integration after commit.

## 2. Approved MVP delivery scope

### 2.1 Push only

MVP delivery is Push Notifications only. The application does not include:

- In-app notification center or notification history.
- In-app notification preferences.
- Deadline reminders or periodic reminders.
- Regular Booking Chat message notifications.
- Reminder behavior for other requests after one Booking has been accepted.

Android system settings control notification permission/enablement. The Flutter app registers/updates the device token and receives pushes; it does not initiate business-event sends.

### 2.2 Approved business-event categories

The SRS identifies important business events for which the Backend sends push notifications:

- New Booking requests.
- Price offers and offer responses.
- Clarification requests and responses.
- Appointment proposals and responses.
- Booking acceptance, rejection, and cancellation.
- Booking execution-status changes.

The exact event-to-recipient matrix and event-type enum must follow the canonical SRS and the finalized API/event contract. Do not invent additional event categories or send notifications for regular Chat messages.

### 2.3 Recipient devices

- Each app installation/device has its own `DeviceRegistration` record.
- One account may have multiple registered devices.
- Send an event to all active registrations for the intended recipient account.
- Logout deactivates the current device registration.
- Login reactivates/updates the current device registration.

Do not collapse multiple devices into one token field on UserAccount or assume that one account has only one active device.

## 3. Approved post-commit delivery model

The transaction and external-send ordering is mandatory:

1. The owning business Domain validates and commits its business mutation and required atomic database changes.
2. Only after the business commit succeeds, the Backend directly attempts FCM delivery to all active recipient devices.
3. The Backend records technical send outcomes separately.
4. If FCM delivery fails, the already committed business operation remains successful; push failure must never roll back or undo business state.

### Explicit MVP infrastructure exclusions

Do **not** introduce any of the following for Notifications:

- Queue.
- Outbox.
- Worker.
- Scheduled retry.
- A durable notification-dispatch subsystem.

FCM delivery is a direct, best-effort, post-commit attempt. Do not confuse this explicit FCM exception with retry policies for other external integrations.

Push sending and send-log persistence must not be performed as irreversible work inside the originating Firestore transaction.

## 4. Technical records and payload

### 4.1 DeviceRegistration

Architecture v1.0.1 defines a DeviceRegistration per app installation with account association and active/inactive lifecycle behavior. `deviceId` is a random UUID v4 generated once and persisted locally by Flutter, independently of account identity. The same ID is used in the existing `PUT`/`DELETE /api/v1/devices/{deviceId}` contract and remains stable across token refresh and logout/login; logout deactivates the registration.

The random UUID v4 installation identity and existing endpoint paths are approved. Remaining field-catalogue and token-update details must follow the finalized database/API contract. Do not invent unapproved field names or a schema in this context document.

### 4.2 Send outcome logging

- Record technical attempt status as `Attempted`, `Sent`, or `Failed`.
- This is a technical send-attempt log, not a NotificationEvent Domain entity or an in-app notification history.
- Store send logs in Firestore at `notificationSendLogs/{sendLogId}`. No automatic expiry, 30-day deletion, TTL policy, or fixed retention duration is defined.
- General Backend operational logs have a separate 7-day retention rule; it does not impose a retention period on Notification Send Logs.
- Keep logged fields minimal and monitor Firestore usage within the Firebase Spark constraint.
- Record enough safe diagnostics to distinguish provider rejection, invalid/unregistered token, and other send failures without logging credentials or unnecessary personal data.

If FCM identifies an invalid/unregistered token, deactivate that DeviceRegistration immediately. Do not keep sending repeatedly to a known invalid token.

### 4.3 Minimal push payload

The approved payload contains only:

- Event type.
- BookingId.
- Notification ID.

The app must fetch relevant details after authorization. Do not put private Booking descriptions, addresses, phone numbers, email addresses, Chat message text, or other sensitive details in the push payload.

A received push is a navigation hint, not proof of authorization. The destination screen/API/read path must re-authorize the account and Booking participant.

## 5. Security and trust boundaries

- Firebase ID Token validation and application identity resolution occur on the Backend for protected registration operations.
- The caller can register/update only their own installation/token and deactivate only their own current device registration.
- Do not accept an arbitrary account ID as the target owner of a device token.
- Only trusted Backend code may initiate business-event sends using server-side FCM credentials.
- FCM Admin/service-account credentials must never be bundled in Flutter, committed to Git, or exposed in client API responses.
- Keep the FCM SDK behind a Backend adapter; business modules should depend on an application-level notification capability, not on provider-specific SDK objects.
- Push payloads remain minimal; all business detail access goes through normal authorized APIs/Firestore reads.
- Notification send outcomes cannot override the business operation's authoritative result.

## 6. Integration with other Domains

Notifications is downstream of the Domain that owns the business event. Examples:

| Originating business change | Notification responsibility |
|---|---|
| New Booking request | Attempt the approved push to the other Booking participant. |
| Price offer / response | Deliver the approved business-event push after the corresponding Booking commit. |
| Clarification request / response | Deliver the approved business-event push after the corresponding Booking commit. |
| Appointment proposal / response | Deliver the approved business-event push after the corresponding Booking commit. |
| Acceptance / rejection / cancellation | Deliver the approved business-event push after the corresponding Booking commit. |
| Execution-status change | Deliver the approved business-event push after the corresponding Booking commit. |
| Regular Chat message | **No push.** |

The example table identifies event families, not an exhaustive recipient matrix or final event-name catalogue. Booking and any other source Domain retain ownership of event facts and authorization.

A failed FCM call or send-log write must not roll back a committed Booking or other business state. The originating operation's idempotency result remains authoritative.

## 7. Client responsibility boundary

Flutter's Notifications feature owns client-side concerns, including:

- Contextual explanation of Android notification permission after login.
- Requesting permission at the approved point in the user journey.
- Respecting denial; do not automatically repeat the permission prompt after denial.
- Obtaining and registering/updating the installation's FCM token.
- Receiving push and routing the user to the relevant authorized screen.

This does not move send authority to Flutter. Client token registration and receipt are distinct from trusted Backend business-event sends.

## 8. API and persistence contract status

The Task Board requires device-registration endpoints and a direct post-commit FCM adapter, but the complete endpoint inventory and request/response DTOs must be closed through `SH-API-01`.

Do not invent:

- Device registration endpoint paths or HTTP methods.
- Request/response DTO or token-field names.
- The exact event enum or event-to-recipient mapping.
- Retry/backoff behavior beyond the explicit no-queue/no-scheduled-retry rule.
- Token expiry/rotation policy beyond the approved Login/Logout behavior and immediate invalid-token deactivation.
- A notification document collection that implies a user-facing NotificationEvent history.

The database/API design must preserve DeviceRegistration and technical send outcomes while keeping them distinct from business Domain state.

## 9. Dependencies and WBS map

Relevant WBS IDs (look up current Owner, dependencies, deliverables, acceptance criteria, and status in Task Board v1.2):

- `POC-FCM-01` — Android test app, device registration/token and real push receipt; includes denied-permission behavior.
- `BE-NOTIF-01` — Device registration endpoints and backend direct post-commit send adapter, outcome logging and invalid-token deactivation.
- `FL-NOTIF-01` — Contextual permission UX, token registration and push routing.
- `INT-CHAT-01` — Chat + business-event push integration; proves no Chat push and failure isolation.
- `SH-API-01` — Capability API contract baseline.
- `SH-SEC-01` — Firestore read security/authorization gate where applicable.

The Task Board assigns `POC-FCM-01` as an independent technical spike and `BE-NOTIF-01` after Authentication, the FCM PoC, and API contract baseline. Verify the current dependency gate before implementation.

## 10. Required verification scenarios

### Device lifecycle

- Register a device token for the authenticated current account.
- Update a token for the same installation/device without attaching it to another user's account.
- Support multiple devices for one account.
- Logout deactivates the current device registration.
- Login reactivates/updates the current device registration.
- Invalid/unregistered FCM token is immediately deactivated.

### Event delivery

- Each approved business-event family triggers the intended recipient delivery only after its business commit.
- All active devices for the recipient are targeted.
- Regular Chat message produces no push.
- No deadline or periodic reminder is emitted.
- Push payload contains only the approved minimal identifiers/type.
- App fetches details only through authorized access.

### Failure isolation

- FCM send failure is recorded as Failed and does not roll back the business operation.
- An invalid token is deactivated and failure is logged safely.
- A successful business mutation remains committed even if all recipient devices fail delivery.
- There is no Queue, Outbox, Worker, or scheduled retry code/path.
- No external FCM send is executed inside the business Firestore transaction.

### Security and platform

- A caller cannot register a token for another account.
- A client cannot invoke a business send operation or access server credentials.
- Notification permission explanation/request follows the post-login flow.
- Denial does not cause an automatic repeated permission prompt.
- Real notification receipt is checked on a supported Android device; mocked adapter success is not physical delivery evidence.

## 11. Open and unverified implementation details

- FCM physical delivery, token receipt and invalid-token handling: **Not Verified** until `POC-FCM-01` and `BE-NOTIF-01` evidence is reviewed.
- Exact device registration API paths and DTOs: **Open** under `SH-API-01`.
- Final DeviceRegistration fields, token update/rotation details, and query/index design: **Open** where not settled by the accepted database mapping. Installation identity and send-log path are approved.
- Final event enum and exhaustive event-to-recipient matrix: align with SRS and complete contract; do not infer from UI navigation.
- FCM provider-specific error classification and safe diagnostic fields: implementation/testing detail.
- The send-log path and absence of automatic deletion are approved; the BE-NOTIF-01 follow-up removes the legacy `retentionExpiresAt` field. Keep a regression assertion against the obsolete field, minimize diagnostic fields, and monitor Spark usage.
- No queue/outbox/worker/scheduled retry is a locked MVP constraint, not an open design option.

## 12. Change traceability

- **Architecture v1.0.1 EN:** Sections 7, 9.7, 10, 11, 12, 14–16, 18.6, 19, 20 and 21.
- **SRS v2.1:** Section 9.2 (event scope, client/backend boundary, no Chat push/reminders/preferences) and requirements FR-NOTIF-006/007.
- **MVP Scope Baseline v1.1:** Sections 13–15 (no in-app center, chat push, or reminder scope).
- **Task Board v1.2:** `POC-FCM-01`, `BE-NOTIF-01`, `FL-NOTIF-01`, `INT-CHAT-01`.
- **Handoff v1.0.1:** FCM delivery/token lifecycle, send-failure, invalid-token and physical-device verification requirements.
