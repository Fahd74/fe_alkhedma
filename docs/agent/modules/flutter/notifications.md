# Flutter Feature Context — Notifications

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation context; client/backend responsibility split and approved event scope are established. FCM physical delivery, exact device-registration API contract and Android permission behavior require PoC/integration evidence.  
**Canonical sources:** SRS v2.1 Section 9.2, Section 12 and Appendix E FR-NOTIF-001–FR-NOTIF-007; Architecture v1.0.1 EN Sections 5, 7–12, 14–15, 17–21; Task Board v1.2; Backend Notifications context; cross-cutting API, Firebase/Security, Design System and Testing contexts.

> Flutter registers/updates the device token and receives notifications. Only trusted Backend code initiates business-event FCM sends with server-side credentials. Client token handling is not permission to send business notifications.

## 1. Purpose and ownership boundary

This feature implements the mobile client's notification responsibilities:

- Contextual explanation of Android notification permission after login.
- Requesting permission at the approved point in the journey.
- Respecting a denied permission without automatically prompting again on every launch.
- Obtaining and registering/updating the installation's FCM token with the Backend.
- Receiving approved push notifications.
- Routing a notification tap to the relevant authorized Booking screen and fetching current details after authorization.
- Updating/deactivating the current device registration in accordance with Login/Logout behavior.

Backend Notifications owns DeviceRegistration, FCM provider integration, event-recipient resolution, send attempts, technical outcome logging and invalid-token deactivation.

Flutter does **not** own:

- Choosing which business event requires a push.
- Sending business-event notifications with privileged credentials.
- Notification history, an in-app notification center, preferences, scheduled reminders or retry queues.
- Chat-message notifications.

## 2. MVP notification scope

The MVP provides Android Push Notifications only.

Approved business-event families include:

- New Booking request.
- Price offers and responses.
- Clarification requests and responses.
- Appointment proposals and responses.
- Booking acceptance and rejection.
- Booking cancellation.
- Booking execution-status changes.

The originating Backend Domain owns the business event and determines when it is committed. Notifications sends the approved push after the business commit.

The following are expressly excluded:

- Push for a regular Booking Chat message.
- Deadline, periodic or reminder notifications.
- In-app notification center/history.
- In-app notification preferences.
- A notification inbox/read-state feature.
- Notification scheduling, Queue, Outbox, Worker or scheduled retry.

Android system settings control notification permission and enablement. Do not add app-level preference toggles.

## 3. Permission experience

- Show a short contextual explanation of the value of notifications **after login**.
- Request Android notification permission at the approved post-login point, rather than prompting before the user understands the feature.
- If the user denies permission, do not automatically repeat the system permission prompt on every launch.
- Respect the permission state reported by Android.
- Keep the explanation/permission UI separate from business notification sending; a permission grant does not cause a test or business push to be sent by Flutter.
- Do not add a repeated nag screen, custom notification preferences page, or alternate in-app notification history.

The exact visual copy, timing within post-login onboarding and platform-specific implementation details must follow the supplied Figma/Design System and be validated on supported Android versions. Do not assume a permission prompt is available or behaves identically on every Android version.

## 4. Device token lifecycle

### 4.1 Registration and update

- Generate a random UUID v4 once per app installation and persist it in local app storage independently of the signed-in account. Reuse it as `deviceId` in the existing `PUT /api/v1/devices/{deviceId}` and `DELETE /api/v1/devices/{deviceId}` contract.
- Keep the installation ID across logout/login and FCM token refresh. Do not generate a new ID for each account session or token rotation.
- Flutter obtains the FCM token through the client SDK.
- Register/update the token for the currently authenticated installation/account through the Backend device-registration contract.
- Keep token operations tied to the authenticated user's own device registration; never submit an arbitrary account ID as the token owner.
- Support token refresh/update for the same installation according to the SDK lifecycle.
- An account may have multiple registered devices.
- Backend targets all active DeviceRegistrations for the intended recipient account.
- Do not expose or log raw FCM tokens unnecessarily.

### 4.2 Login and Logout

Architecture v1.0.1 defines:

- Login reactivates/updates the current device registration.
- Logout deactivates the current device registration.

Flutter invokes `DELETE /api/v1/devices/{deviceId}` to deactivate the current registration on logout and uses the same persisted installation ID for the next authenticated registration. The device ID is not an authentication credential; Backend authorization still binds registration operations to the verified caller.

Do not allow a token registered under one account to remain usable as an active registration for another account without the Backend's ownership/session checks.

### 4.3 Client/backend separation

- Flutter may register/update its own token and receive push.
- Only the Backend may initiate business-event delivery.
- Firebase Admin/service-account/FCM server credentials must never be embedded in Flutter code, assets, build configuration or client API responses.
- Do not add a client-callable "send notification" endpoint or a Flutter service that chooses recipients/events and sends FCM directly.

## 5. Push payload and notification tap routing

The approved minimal payload contains only:

- Event type.
- BookingId.
- Notification ID.

Do not put private Booking descriptions, full addresses, Customer/Provider phone or email, Chat message text, images or other sensitive data in a push payload.

On receipt/tap:

1. Read the minimal routing identifiers from the push.
2. Restore/resolve the current authenticated session.
3. Navigate to the appropriate Booking destination using the approved route contract.
4. Fetch current Booking/event details through the normal authorized API/read path.
5. Let Backend/Firestore authorization verify the caller is still a participant and allowed to read the resource.
6. Display the current authoritative state, not stale text embedded in the push.

A push is a navigation hint, not proof of authorization or proof that a Booking action is still available. A stale notification may refer to a Booking whose status has since changed; show the latest server state and do not revive an expired/unsupported UI action.

Exact event enum, destination route mapping and route argument schema remain subject to the completed API/notification contract and the supplied Figma navigation.

## 6. Failure behavior and what the client must not do

- FCM send is a Backend post-commit best-effort attempt.
- Delivery failure does not roll back the committed Booking/business operation.
- The Backend records Attempted/Sent/Failed outcomes separately.
- Invalid/unregistered FCM tokens are deactivated by Backend immediately.
- The MVP does not automatically or periodically retry failed FCM sends.
- Do not implement a Queue, Outbox, Worker, scheduled retry or client-side retry scheduler to compensate.
- Do not interpret missing notification receipt as proof that the business event failed.
- Do not ask Flutter to call FCM send after a Booking API response; the Backend handles dispatch.

These are Backend responsibilities. Flutter should handle OS permission/token state and safe notification navigation only.

## 7. Offline, session and privacy behavior

- Notification delivery requires the platform/network state; no offline notification history/cache is introduced.
- Do not persist a local notification center or notification-event inbox.
- Device token registration requires the authenticated account/device boundary defined by Backend.
- On logout, deactivate the current device registration through the approved Backend flow and immediately isolate the previous session.
- Retain the locally persisted installation UUID across logout; it contains no account identity or authentication secret.
- Do not store server credentials in local storage, Drift or the app package.
- Keep raw token values out of analytics, logs, screenshots and diagnostic messages where not required.
- Do not put private Booking data into local notification payload caches.
- Push tap routing must re-authorize after session restoration; a previously received push must not expose another account's Booking after account switch.

## 8. Flutter architecture and UI state guidance

Use the approved Flutter foundation, Bloc/Cubit and Design System:

- A notification permission state abstraction for current platform permission state and whether the contextual explanation/request has been presented.
- A device-token registration adapter/repository for obtaining and submitting token updates to the Backend.
- A notification receipt/tap handler that parses only the approved minimal payload and delegates navigation.
- Typed handling for permission granted, denied, unsupported/blocked state, token retrieval/update failure and registration failure.
- The handler should not depend directly on Backend FCM server SDKs or private credentials.
- Avoid duplicate token update requests for the same current registration event where the implementation can safely detect unchanged values, while still handling genuine token refresh.
- Keep destination screens responsible for loading current authorized data.

Do not hard-code speculative device-registration API routes in the Flutter layer. Use the finalized SH-API-01 contract.

## 9. Testing requirements

### Permission and Android platform

- Contextual permission explanation appears after login.
- Permission is requested at the approved post-login point.
- Granted state is reflected correctly.
- Denied state does not cause automatic repeated prompting after subsequent app launches.
- Android settings remain the user's permission control; no in-app preference feature appears.
- Validate the real OS flow on supported Android versions/devices, not only a mocked permission plugin.

### Device token lifecycle

- Obtain and register a token for the authenticated current account.
- Update a changed/refreshed token for the same installation.
- Login reactivates/updates the current device registration.
- Logout deactivates the current device registration.
- Multiple devices for one account are supported by Backend; do not overwrite unrelated installations from the Flutter client.
- Account switch cannot leak/reuse the prior user's registration incorrectly.
- Registration failure is safely surfaced/recoverable; no privileged secret is exposed.

### Receipt and navigation

- Receive an approved business-event push on a supported Android test device.
- Payload carries only event type, BookingId and notification ID.
- Tap opens the relevant authorized Booking destination.
- App fetches current details after authorization.
- Unauthenticated, non-participant, removed-session or now-unauthorized access is denied safely.
- A stale notification does not enable an invalid action.
- No regular Chat-message push path is registered or handled as an MVP business event.

### Backend integration and failure isolation

- Real FCM physical receipt is required for POC-FCM-01/INT-CHAT-01 evidence; mocked adapter success is not physical-device delivery evidence.
- Failed FCM send and invalid-token outcomes are logged/deactivated by Backend without rolling back the committed business state.
- No Queue/Outbox/Worker/scheduled retry is present.
- No server FCM credential is present in Flutter sources or build artifacts.
- Send-outcome logs are Backend technical logs, not an in-app notification history.

## 10. Related WBS and gates

Relevant Task Board v1.2 IDs — check current Owner, status, dependencies, acceptance criteria and evidence:

- SH-FL-01 — Flutter application foundation.
- SH-API-02 — Shared API client and authenticated request integration.
- POC-FCM-01 — Android test app, device token and physical push receipt/permission PoC.
- BE-NOTIF-01 — Backend device registration and direct post-commit FCM send adapter.
- FL-NOTIF-01 — Flutter permission UX, token registration and notification tap routing.
- INT-CHAT-01 — Chat and business-event push integration; verifies no Chat push and failure isolation.
- TEST-REG-01 — Android/device regression evidence.
- TEST-E2E-01 — Core journey test context where notification navigation participates in the workflow.
- SH-API-01 — Device-registration endpoint/DTO contract gate.
- SH-SEC-01 — Security boundary for protected data and device-registration ownership.

Do not add a new WBS item or duplicate Owners/status in this document.

## 11. Open and unverified items

- Physical FCM delivery and Android permission behavior require POC-FCM-01 evidence.
- Device registration endpoint paths, methods, request/response DTOs and device identifier details remain open until SH-API-01/BE-NOTIF-01 closes the contract.
- Final event enum and exhaustive event-to-recipient matrix must align with SRS and Backend Notifications; do not infer a new event catalogue from screens.
- Token rotation/staleness details beyond Login reactivation/update, Logout deactivation and invalid-token deactivation remain implementation decisions.
- Exact Android permission timing/copy must match the supplied Figma and be checked on supported device/API levels.
- There is no approved notification center/history/preferences or chat push scope.
- Sentry/logging must not capture raw FCM tokens, private push payload data or personal Booking content.

This document does not prove physical FCM delivery, token lifecycle or permission integration is complete.

## 12. Change traceability

- **SRS v2.1:** Section 9.2, Section 12 and Appendix E FR-NOTIF-001 through FR-NOTIF-007.
- **Architecture v1.0.1 EN:** Sections 5, 7–12, 14–15, 17, 18.6, 19, 20 and 21.
- **Task Board v1.2:** POC-FCM-01, BE-NOTIF-01, FL-NOTIF-01, INT-CHAT-01, TEST-REG-01, TEST-E2E-01 and SH-API-01/SH-SEC-01 gates.
- **Related contexts:** Backend Notifications; Backend Booking; Backend Chat; Backend Identity & Access; cross-cutting API Client & Contracts; Firebase & Security; Testing & Observability; Design System & Localization.

