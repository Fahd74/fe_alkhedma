# Backend Module Context — Chat

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation guidance — approved behavior baseline; API/schema validation remains pending.  
**Canonical sources:** Architecture v1.0.1 EN; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1.

> This file narrows the approved Chat decisions for agents working on Chat-related WBS items. It does not freeze undocumented DTOs, Firestore fields, indexes, or Security Rules.

## 1. Purpose and ownership boundary

The Chat module owns the booking-specific conversation aggregate and its immutable text messages.

It is a separate Domain capability from Booking, but it does **not** own Booking lifecycle state or decide when a conversation becomes eligible. Booking remains the sole owner of Booking state and exposes the eligibility/lifecycle contract that Chat must consult.

Chat is not the price-negotiation or clarification channel. Those interactions remain inside the Booking Domain and their dedicated UI/operations.

### Owns

- One `BookingChat` Aggregate Root per eligible Booking.
- Immutable text-only chat messages.
- Chat message creation and participant-authorized real-time reads.
- Chat-specific ordering/activity integration required by the architecture.

### Does not own

- Booking creation, acceptance, completion, cancellation, rejection, or any Booking status transition.
- PriceOffer, AppointmentProposal, ClarificationRequest, or their deadlines (the MVP has no negotiation/clarification deadlines).
- Account identity/profile data or unrestricted account lookup.
- Physical media storage or any message attachment.
- Push notifications for chat messages.
- Offline chat history or automatic offline message submission.

## 2. Approved domain model and invariants

### 2.1 BookingChat

- Conceptually a separate Aggregate Root, unique by `BookingId`: one chat per Booking.
- It is created in the **same transaction** that changes the Booking to `Accepted`. The Booking acceptance and Chat creation must both commit or both fail.
- Its availability is governed by the Booking lifecycle contract; do not invent a separate Chat lifecycle that can disagree with Booking.

### 2.2 Messages

- Text-only, with a maximum length of **1,000 characters**.
- Immutable after sending. MVP has no edit or delete operation.
- No images, files, or other attachments.
- No message push notifications.

### 2.3 Availability and writability

- No Chat is available before the Booking reaches `Accepted`.
- Chat remains writable while the Booking is active after acceptance.
- When the Booking reaches `Completed` or `Cancelled`, its Chat becomes read-only and existing messages remain accessible to the authorized participants through Booking History. After `Rejected` there is **no Chat at all** (decision 20 Dec 2026): rejection is pre-acceptance and the chat root is created on acceptance, so reads return `STATE_CONFLICT` exactly like Pending/Clarification. This conflicts with SRS v2.1 FR-CHAT-005 wording (read-only after Rejected); the SRS text is not edited here and needs a separate Project Owner amendment — see `docs/security/SH-SEC-01-authorization-matrix.md`.
- A closed Booking must never accept a new message, even if a stale client screen still displays an enabled composer.

Booking is authoritative for status and eligibility. Chat must revalidate current server state when accepting a message command; UI visibility alone is not authorization.

## 3. Commands, reads, and integration contracts

### 3.1 Message send

The Architecture v1.0.1 API inventory records this representative command:

`POST /bookings/{id}/chat/messages`

The request contains text only, with the 1,000-character maximum. The Backend validates the authenticated caller, Booking participation, current Booking eligibility/status, and message constraints before persistence.

The route is an approved design direction, not proof that the complete OpenAPI request/response DTO, error catalogue, rate limits, or implementation contract has been frozen. Do not invent those details. Align the final contract with `SH-API-01` and the API Capability Gate.

### 3.2 Real-time reads

- The approved architecture allows a participant-only Firestore real-time read path for Chat.
- Flutter direct access is read-only and must use only the explicitly approved path after the Firestore Security Rules / Emulator Gate.
- Every Chat root and nested message path needs explicit Security Rules coverage. Access to a parent document must not be assumed to protect its children.
- Only the Booking's Customer and Provider participants may read the conversation. Cross-booking and non-participant reads must be denied.
- Flutter must not write messages directly to Firestore. All message creation goes through Flask.

Exact collection/subcollection field definitions, indexes, query ordering, and executable rules remain subject to the database/security work. Use the Architecture's approved mapping; do not create a competing schema in this context file.

### 3.3 Activity ordering

Architecture v1.0.1 Section 18.6 requires message creation and the update of `Booking.latestActivityAt` to occur in one transaction so Booking activity ordering stays consistent.

This is an integration consistency requirement, not permission for Chat to change Booking lifecycle state. Coordinate the write through the approved domain/application boundary and preserve Booking ownership.

### 3.4 Authorization and privacy

- Verify Firebase ID Token at the Backend for protected commands.
- Resolve the caller's application account and fixed role; do not trust a client-supplied sender ID.
- Verify the caller is one of the two participants in the target Booking.
- Enforce Booking status eligibility at command time.
- Return only display-safe participant information permitted by the Architecture. Do not expose private email/phone data.
- Booking content and Chat history remain private to the authorized Booking participants.
- Never let arbitrary Booking IDs or user IDs bypass participant checks.

## 4. MVP behavior and exclusions

The following are locked MVP behavior, not implementation options:

| Area | MVP rule |
|---|---|
| Start | Chat is created atomically with Booking acceptance. |
| Access | Only the Customer and Provider participating in that Booking. |
| Send | Text only; maximum 1,000 characters. |
| Mutation | Sent messages are immutable; no edit/delete. |
| Closure | Read-only after Completed or Cancelled; no Chat at all after Rejected (pre-acceptance). |
| Attachments | No images or files. |
| Push | No push for regular Chat messages. |
| Offline | No offline Chat history cache; only an unsent text draft may be retained locally. |
| Replay | No automatic submission when connectivity returns. |

The local unsent text draft is a Flutter/Offline concern. It is not a server message and does not appear in the conversation until the user explicitly submits it online. Failed sends retain the draft for user review/retry.

## 5. Persistence and consistency guidance

- Firestore is the primary cloud database; Backend owns business-changing writes.
- Store a BookingChat once per BookingId and keep message reads scoped to the relevant Booking participant boundary.
- Preserve immutable message content after send.
- Keep the Chat + Booking activity update atomic as required by Architecture Section 18.6.
- The booking acceptance + chat creation is one atomic unit.
- Do not perform push delivery or external storage interactions inside a Firestore transaction.
- Do not assume a final message collection path, field catalogue, index, timestamp convention, or query cursor unless it is present in the accepted Architecture database mapping / finalized schema.

## 6. Dependencies and WBS map

Relevant WBS IDs (look up current Owner, dependencies, deliverables, and acceptance criteria in Task Board v1.2 each time):

- `BE-CHAT-01` — Backend text-message command and authorized real-time read path.
- `FL-CHAT-01` — Accepted-only Chat UI and local unsent text draft.
- `INT-CHAT-01` — Participant-only real-time Chat plus approved business-event push integration.
- `INT-OFF-01` — Cross-feature Offline/Draft behavior, including Chat form drafts.
- `TEST-PERF-01` — Chat and listener workload as part of the 25-concurrent-user test.

Key prerequisites include Booking acceptance contracts, the Security Rules gate, API contract baseline, Authentication, and the local Draft store for Flutter. Do not integrate protected direct Firestore reads before `SH-SEC-01) passes.

## 7. Required verification scenarios

### Positive

- Booking acceptance and BookingChat creation commit atomically.
- Each participant can read the Chat for their Booking.
- Each participant can send a valid text message while the Booking is in an eligible active state.
- A message is persisted once and Booking activity ordering is updated atomically.
- A message at the allowed length boundary is accepted.

### Negative and boundary

- Non-participant cannot read the BookingChat or nested messages.
- Participant cannot send before Accepted.
- No message can be sent after Completed, Cancelled, or Rejected, and no message can be read after Rejected.
- Text exceeding 1,000 characters is rejected by server validation.
- Empty/invalid text follows the approved validation contract; do not invent a new normalization rule.
- Client-side direct Firestore message writes are denied.
- A user cannot read another Booking's messages by changing a document/Booking ID.
- No Chat attachment endpoint or message-push path is exposed.

### Failure and Offline

- Failed send leaves the unsent text draft available for explicit retry.
- Offline mode does not cache Chat history.
- Reconnection does not auto-send the draft.
- Ambiguous mutation outcomes follow the shared API idempotency contract; do not silently create a new key or duplicate the message.
- A stale screen cannot bypass a Booking status change that closes Chat.

## 8. Open implementation details

The following are **not** finalized merely by this context file:

- Complete OpenAPI DTOs, validation/error catalogue, and idempotency coverage for the send command.
- Exact Firestore message subcollection path, per-field schema, composite indexes, read limits, and query ordering where not already explicit in the approved database mapping.
- Executable Security Rules and positive/negative Emulator coverage for every nested path.
- Listener lifecycle, pagination/history loading strategy, read-cost bounds, and practical performance evidence.
- Exact message text normalization/empty-message validation rules if not settled in the canonical contract.

Track API/schema/security work through the existing WBS and gates; do not record a guessed design here as an approved decision.

## 9. Change traceability

- **Architecture v1.0.1 EN:** Sections 7–10 (module responsibility, Chat model, ownership and consistency); Sections 11–12 (persistence/security); Section 18.6–18.7 (transaction and privacy boundaries); Section 19.5–19.7 (API inventory and status); Sections 20–21 (testing/readiness).
- **SRS v2.1:** Section 9.1 (Booking Chat), Section 9.2 (Notifications distinction), Offline requirements in Section 12 and BR references.
- **MVP Scope Baseline v1.1:** Section 13.2 (regular chat attachments and chat push excluded); Section 14 (BR-14 and BR-18).
- **Task Board v1.2:** `BE-CHAT-01`, `FL-CHAT-01`, `INT-CHAT-01`, `INT-OFF-01`, `TEST-PERF-01`.
- **Handoff v1.0.1:** Security, Chat, Offline and integration gates.