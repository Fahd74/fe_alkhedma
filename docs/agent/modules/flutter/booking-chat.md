# Flutter Feature Context — Booking Chat

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation context; Chat behavior and Backend ownership are approved. Final API/schema contracts, executable Rules and platform verification remain implementation work.  
**Canonical sources:** SRS v2.1 Section 9.1, Sections 8–9 and Appendix E; Architecture v1.0.1 EN Sections 5, 7–12, 18–21; Task Board v1.2; Backend Chat and Booking contexts; cross-cutting API, Firebase/Security, Offline, Design System and Testing contexts.

> Chat is a Booking-specific capability. Its eligibility comes from Booking; Flutter displays the conversation but does not create Chat independently, change Booking state, or bypass participant authorization.

## 1. Purpose and ownership boundary

This feature implements the regular text conversation associated with an accepted Booking:

- Open the Booking conversation for authorized participants.
- Display messages in real time.
- Compose and explicitly send a text message.
- Retain an unsent local text draft if sending fails or the user goes offline.
- Display the conversation as read-only after the Booking closes.

Backend Chat owns BookingChat and immutable message creation. Booking remains the sole owner of the Booking lifecycle and the decision that a Booking is eligible for Chat. The Flutter feature does not own price negotiation, appointment proposals or Clarification; those remain Booking capabilities and their dedicated UI.

Chat does not own push notifications. Notifications handles approved business-event push only; there is no regular Chat-message push.

## 2. Availability and lifecycle behavior

### 2.1 Before acceptance

- Chat is unavailable before the Booking reaches `Accepted`.
- Do not expose a regular Chat composer on Pending/Clarification requests.
- Do not route price offers, appointment proposals or Clarification through the Chat interface.

### 2.2 After acceptance

- A separate BookingChat exists for the accepted Booking.
- Customer and Provider participants can read it.
- The conversation is writable while the Booking remains active after acceptance, subject to current Backend eligibility.
- Each Booking has its own conversation; do not merge messages across Bookings or create a general account-to-account chat.

Architecture defines BookingChat creation in the **same transaction** that changes Booking to Accepted. Both must commit or both fail. Flutter does not create a chat document or infer that acceptance succeeded from a local button state.

### 2.3 After closure

When Booking reaches `Completed` or `Cancelled`:

- Chat becomes read-only.
- Existing messages remain accessible to both authorized participants from Booking History.
- No new message may be sent.

After `Rejected` there is **no Chat at all** (decision 20 Dec 2026): rejection is pre-acceptance and the chat root is created on acceptance, so the UI must not offer a Chat entry for a Rejected Booking and `ChatCubit` reports it unavailable, exactly like Pending/Clarification. This conflicts with SRS v2.1 FR-CHAT-005 wording; the SRS text is not edited here — see `docs/security/SH-SEC-01-authorization-matrix.md`.
- The UI must disable/hide the composer based on current server state, but a stale screen must still be rejected by Backend.

Do not make Chat independently decide its lifecycle or invent a separate status that can disagree with Booking.

## 3. Message behavior

- Text only.
- Maximum 1,000 characters per message.
- No image, file, media, voice note or attachment support.
- Sent messages are immutable. No edit/delete feature.
- Preserve message sender and timestamp as returned by the authoritative read model.
- Do not add delivery/read receipts, typing indicators, reactions, message search, moderation/reporting or message push unless an explicit approved scope change adds them.

Do not put an unsent local draft in the server conversation or display it as a sent/persisted message.

## 4. Read and write architecture

### 4.1 Real-time read

Architecture allows the Flutter client to read the approved participant-only Firestore Chat path as a real-time read/listener.

- Use a feature repository/data source to encapsulate the listener; do not place raw Firestore queries in widgets.
- Only use the exact approved Chat root/message paths and query shape.
- Access is restricted to the Customer and Provider participating in the target Booking.
- Every root and nested message path requires explicit Security Rules coverage.
- Direct reads/listeners must wait for the Firestore Security Rules / Emulator Gate (SH-SEC-01 and TEST-SEC-01).
- Parent-document permission must not be assumed to secure nested message documents automatically.
- A push payload or a locally stored Booking ID does not grant access.

Exact collection/subcollection field definitions, indexes, ordering and read limits must follow the approved database mapping and final implementation contract. Do not invent a parallel schema.

### 4.2 Send command

Architecture v1.0.1 records this representative command:

`POST /bookings/{id}/chat/messages`

The request contains text only. Flutter sends through the shared API client to Flask.

Backend validates:

- Firebase ID Token and trusted application identity.
- That the caller is one of the two Booking participants.
- Current Booking state and Chat write eligibility.
- Message text constraints.
- Any finalized API idempotency/error rules.

Flutter must not write Chat messages directly to Firestore. Do not trust a client-supplied sender ID, role, Booking participant claim or current status.

The route is an initial API inventory entry, not a complete frozen DTO/error/idempotency contract. Finalize details under SH-API-01 and the Backend Chat module before implementation.

### 4.3 Booking activity ordering

Architecture requires Chat message creation and the update of `Booking.latestActivityAt` to occur in one transaction so active Booking lists remain correctly ordered.

This is a Backend consistency invariant. Flutter should refresh/listen to the authoritative Booking read model; it must not write Booking activity timestamps itself.

## 5. Flutter screen and state guidance

Use the completed Figma and shared Design System; no redesign or extra Chat functionality is implied.

The conversation screen should clearly distinguish:

- Loading the authorized conversation.
- Populated message timeline.
- Empty conversation (if the accepted Booking has no messages yet).
- Message composition and character-limit feedback.
- Sending in progress.
- Send failure with the unsent text preserved.
- Offline state with no Chat history presented as an offline cache.
- Closed/read-only conversation from Booking History.
- Authorization/not-found/session failure without leaking whether another user's Booking exists.

Use Bloc/Cubit for message stream and composer state, plus feature Repository/Use Case boundaries. Keep listener lifecycle scoped to the screen/session and release subscriptions when no longer needed. Avoid duplicate listeners or duplicate send operations from repeated taps.

Render Arabic-only RTL content. Keep sender/time alignment consistent with Figma and accessible semantics.

## 6. Offline and local draft behavior

Follow the shared Offline & Sync context and Task Board Offline & Sync sheet:

- **Do not cache Chat history offline.**
- Only the unsent typed text draft may be stored locally.
- A local message draft has no TTL under the general Draft policy; it remains local until explicit submit or user deletion.
- Scope the draft to the authenticated `owner_uid` and its target Booking.
- Never persist passwords, OTPs, tokens or service credentials in the draft.
- Reconnection does not automatically send the draft.
- Failed/uncertain send retains the text draft. Do not display it as a successful server message.
- When the user explicitly retries, follow the finalized API/idempotency contract. An uncertain outcome is not proof that the message was not committed.
- Account switch must immediately isolate the previous user's draft. Logout retain-vs-clear of encrypted on-disk data remains an open Project Owner decision; do not implement destructive cleanup or assume indefinite retention.

If Booking is now closed or the user's access is no longer valid, a stale local draft must not bypass Backend validation. Present the current read-only state and preserve or make the draft manageable only within the shared Draft policy.

## 7. Notifications boundary

- There is **no push notification for a regular Chat message**.
- The Chat screen must not obtain server credentials or call FCM send methods.
- Approved business-event pushes such as a new Booking, offer, Clarification, appointment proposal, acceptance/rejection/cancellation or execution-status change belong to the Notifications capability.
- Push payloads are minimal identifiers/type; the app fetches Booking details only after authorization.

Do not introduce Chat push, notification history, notification preferences or unread notification center as part of this feature.

## 8. Security and privacy

- Only the Customer and Provider participants of the target Booking may read the conversation.
- Backend checks the current participant and Booking lifecycle state at send time.
- Firestore Rules independently protect allowed real-time reads and nested message paths.
- Flutter business writes are denied by Rules; message creation uses Flask.
- Do not expose Customer email, phone number, address or other private profile fields in Chat participant labels.
- Use only approved display-safe names/profile pictures for the Booking counterpart.
- Do not treat a notification tap, push payload, route parameter or local draft as authorization.
- Do not log message text, full Booking details, tokens or private personal data.

## 9. Testing requirements

### Widget and state tests

- Chat is not offered before Accepted.
- Eligible participants see the message stream after acceptance.
- Composer accepts text up to 1,000 characters and rejects over-limit input.
- Sending/loading/success/failure states render correctly.
- Failed send preserves the unsent text.
- Closed Booking displays read-only history and hides/disables the composer.
- Arabic RTL layout, accessibility labels, empty/loading/error states and retry behavior.

### Repository/API tests

- The message command uses the shared API client and current token.
- Server success is reflected only after authoritative acknowledgement.
- Validation, 401/403/404/409 and network/uncertain outcome map safely to UI states.
- Repeated tap or explicit retry cannot silently create duplicate sends or new idempotency keys contrary to the API contract.
- No image/file attachment or message push field/path is exposed.

### Security and integration tests

- Customer and Provider participants may read only their Booking's Chat.
- A non-participant, wrong account or modified Booking ID cannot read nested messages.
- Direct Flutter Firestore message writes are denied.
- Message send before Accepted and after closure is rejected.
- Booking acceptance and BookingChat creation are atomic on the Backend.
- Message creation and Booking.latestActivityAt update are consistent.
- A real-time listener cannot continue exposing data after session/account teardown.
- INT-CHAT-01 verifies participant-only Chat together with business-event push integration, including the absence of Chat push.
- Offline tests verify there is no Chat history cache and no automatic draft submission.

## 10. Related WBS and gates

Relevant Task Board v1.2 IDs — check current Owner, dependencies, status and acceptance criteria before work:

- SH-FL-01 — Flutter foundation.
- SH-API-02 — Flutter API client and token/error integration.
- SH-DS-01 — Design System.
- BE-CHAT-01 — Backend Chat message command and authorized real-time read path.
- FL-CHAT-01 — Flutter Accepted-only Chat UI and local unsent text draft.
- SH-SEC-01 / TEST-SEC-01 — Firestore Security Rules and positive/negative authorization Emulator gate.
- INT-CHAT-01 — Participant-only Chat and business-event notification integration.
- INT-OFF-01 — Cross-feature Offline/Draft integration, including Chat draft behavior.
- TEST-PERF-01 — Chat and listener workload within the 25-user performance profile.
- TEST-REG-01 / TEST-E2E-01 — Android/regression and end-to-end journey evidence.

Do not duplicate WBS Owners or status in this document.

## 11. Open implementation items and status caveats

- Full OpenAPI DTO, validation, error and idempotency contract for message send.
- Exact Chat/message persistence field catalogue, indexes and listener query ordering.
- Executable Security Rules and nested-path Emulator evidence.
- Listener lifecycle, pagination/history loading strategy and read-cost/performance evidence.
- Detailed draft state/retry behavior consistent with shared Offline/API contracts.
- Do not claim Chat complete from a static screen, mocked send alone or a direct Firestore prototype before the Security Gate.

## 12. Change traceability

- **SRS v2.1:** Section 9.1, Section 8.4 and Offline rules in Section 12; Appendix E FR-CHAT-001 through FR-CHAT-005.
- **Architecture v1.0.1 EN:** Sections 5, 7–12, 18.6–18.7, 19.3–19.6 and 20–21.
- **Task Board v1.2:** SH-FL-01, SH-API-02, SH-DS-01, BE-CHAT-01, FL-CHAT-01, SH-SEC-01, TEST-SEC-01, INT-CHAT-01, INT-OFF-01, TEST-PERF-01, TEST-REG-01 and TEST-E2E-01.
- **Related contexts:** Backend Chat; Backend Booking; Backend Identity & Access; Backend Notifications; cross-cutting API Client & Contracts; Firebase & Security; Offline & Sync; Design System & Localization; Testing & Observability.
