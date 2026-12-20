# Flutter Feature Context — Booking & Negotiation

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation context; Booking rules and Aggregate ownership are approved. Capability-level API/DTO contracts and executable implementation/tests remain pending.  
**Canonical sources:** SRS v2.1 Sections 6–8, 12 and Appendix E; Architecture v1.0.1 EN Sections 5, 7–12, 18–21; Task Board v1.2; Backend Booking, Provider Management, Shared Media, Chat and Reviews & Ratings contexts; cross-cutting API, Firebase/Security, Offline, Media and Design System contexts.

> Booking is the sole owner of the Booking lifecycle. Price Negotiation, Appointment Proposals and Clarification are capabilities within Booking, not independent lifecycle-owning modules.

## 1. Purpose and ownership

This feature implements Customer and Provider Booking screens and state:

- Customer Booking request form and initial price offer.
- Customer Active Bookings list and Booking details.
- Provider Booking Requests list, request details and authorized responses.
- Price-offer/counteroffer history and actions.
- Appointment proposals and acceptance/decline.
- Clarification request and Customer response.
- Cancellation and reason entry.
- Provider execution status actions.
- Provider schedule view and Booking History for both roles.

Backend Booking owns the Aggregate Root, lifecycle state transitions, request/offer/appointment/clarification rules, cancellation permissions, Booking version and transaction consistency.

The Flutter feature displays and invokes approved operations; it does not decide whether a command is valid or persist a business status transition locally.

## 2. Core Booking concepts and invariants

### 2.1 One Booking, one Provider

- A Customer creates one independent Booking for one selected Provider and that Provider's one service.
- No bulk request exists.
- A Customer may submit multiple separate Bookings to different Providers.
- The initial request stores the relevant ProviderService and Starting Price snapshot.
- The selected Provider's current data must be revalidated by Backend at submission; UI data may have changed since Discovery.

### 2.2 Required Booking request fields

The Customer request form includes:

- Selected Provider and its single service.
- Required problem description, maximum 1,000 characters.
- Maximum one optional image in MVP.
- Mandatory initial price offer amount and optional short note.
- One Requested Appointment date/time, selected to minute precision.
- Requested Appointment must be in the future and within the Provider's current working periods; same-day future appointment is permitted.
- Service address: use the Customer Default Address automatically where applicable, or allow a different Booking-specific address.

The requested appointment is not a guaranteed slot. Provider availability is not reserved or guaranteed by merely displaying the schedule.

### 2.3 Booking address and immutable snapshots

- Customer may use a Booking-specific Service Address different from the Default Address.
- The service address for the request is stored in the Booking context/snapshot and is visible to the Provider associated with that Booking under the SRS privacy rule.
- The Customer who owns the Booking can read that same full address in their Booking details and history.
- A Booking-specific address does not replace the Customer Default Address.
- Changing/deleting a Customer Default Address later does not rewrite previous Booking address snapshots.
- Booking retains the request, ProviderService, Starting Price and service-address snapshots necessary to preserve booking-time context.
- Names/photos are not snapshotted as Booking state; counterpart display data is resolved under the approved privacy rules.

### 2.4 Starting Price and offer floor

- Provider Starting Price must be at least EGP 300.
- No offer or final agreed price may be below the Starting Price snapshot stored when the Booking is created.
- A later Provider Starting Price change does not change the minimum offer/final-price floor for an existing Booking.
- Price values use integer piastres in the technical data/API boundary, not floating-point currency values.
- Every offer has a mandatory amount and optional short note. No structured cost-breakdown form.

The UI may give immediate validation feedback but Backend revalidates all values.

## 3. Editing before the Provider's first response

Before the Provider's first response, the Customer may edit:

- Problem description.
- Request images.
- Initial price offer.
- Booking service address.
- Requested appointment.

A first response includes accepting the offer, counteroffering, requesting clarification, proposing an appointment change or rejecting the request.

After the first response, these initial request fields are locked. Subsequent changes must use the dedicated negotiation/appointment/clarification operations. Do not let the Flutter form silently PATCH the original request after the lock condition.

## 4. Price Negotiation

- Customer submits the initial price offer with the Booking request.
- Provider may accept the Customer offer, counteroffer, request clarification, propose another appointment or reject.
- Customer may accept a counteroffer or submit another counteroffer.
- Negotiation has no maximum number of rounds and no time limit.
- Previous offers remain visible with sender, amount, timestamp and optional note.
- Accepting a price alone does not set Booking to Accepted; appointment agreement is also required.
- Do not impose a 4-hour, 24-hour or other response deadline.
- Do not display offer/final price as a payment or transaction. MVP has no in-app payments, receipts or payment tracking.

The screen should make proposed vs agreed amounts clear and preserve the history in the order/format returned by the authoritative contract. Do not discard earlier offers on a new counteroffer.

## 5. Clarification

- Provider may request clarification before acceptance and may repeat a new request after the Customer has responded.
- Only one clarification request may be open at a time.
- Each clarification request and Customer response requires at least one text item or image; text, images or both are allowed.
- Provider clarification request: up to three images.
- Customer clarification response: up to one optional image in MVP.
- Same image formats and 5 MB per-image source limit apply; images are automatically compressed before upload.
- Customer submits one response per open clarification request.
- After the Customer responds, that clarification closes and Booking returns to Pending.
- Clarification does not change the price offer; a price change is a separate offer operation.
- No response deadline, reminder or automatic Expired result applies.

Keep Clarification separate from regular Chat. Booking owns Clarification; Chat only becomes available after Accepted.

## 6. Appointment negotiation and rescheduling

### 6.1 Before Accepted

- Customer's selected time is a Requested Appointment.
- Provider may accept it or propose an alternative.
- Customer may respond or propose another time.
- Appointment proposals must be in the future and within current Provider working days/hours.
- Booking remains Pending until both final price and appointment have been agreed.
- Price acceptance alone must not mark the Booking Accepted.

### 6.2 After Accepted

- Either party may propose an alternative appointment until the Provider reaches On The Way.
- Proposals may repeat, but only one proposal may await a response at a time.
- New proposal must be in the future and within Provider working days/hours.
- The currently confirmed appointment remains in force until an alternative is accepted.
- Rejection or an unresolved proposal does not replace the confirmed appointment.
- When accepted, confirmed appointment changes and Booking remains Accepted; retain proposal/change history.
- Alternative may be proposed even after original appointment time passes, provided the Booking remains Accepted and the Provider has not started travelling.
- No proposal expiry or response deadline exists.

### 6.3 Provider schedule is not a reservation system

The Customer requests a time inside recurring working periods. The working schedule does not guarantee actual availability, define service duration, or automatically prevent overlapping Bookings. Do not implement slot reservation, duration estimation or automatic overlap prevention in this Flutter feature.

## 7. Booking statuses and allowed actions

MVP statuses:

| Status | Meaning / Flutter behavior |
|---|---|
| Pending | Submitted request awaiting Provider review or ongoing pre-acceptance negotiation. |
| Clarification | One open clarification request is awaiting Customer response. After response, returns to Pending. |
| Accepted | Both parties agreed on final price and confirmed appointment. |
| On The Way | Provider actually started travelling; optional Provider action. |
| In Progress | Provider started performing the service; can follow Accepted directly or On The Way. |
| Completed | Provider declared service finished; no second Customer confirmation. |
| Rejected | Provider finally rejected during review/negotiation. |
| Cancelled | Authorized party cancelled according to current cancellation rules. |

Do not display/use Expired. Repriced and Rescheduled are events/operations/history, not main statuses.

### 7.1 Cancellation

| Current state | Customer | Provider |
|---|---|---|
| Pending / Clarification | May cancel. | Does not cancel; Provider may Reject the request. |
| Accepted | May cancel before On The Way. | May cancel before On The Way. |
| On The Way / In Progress | Cannot cancel in app. | Cannot cancel in app. |
| Completed / Rejected / Cancelled | Cannot cancel. | Cannot cancel. |

Every cancellation requires one reason from the same approved list for both roles:

1. No longer need the service.
2. Found another Provider.
3. Price is not suitable.
4. Appointment is not suitable.
5. Customer is unable to receive the Provider.
6. Provider is unable to attend or has a scheduling conflict.
7. Service is outside the offered scope.
8. Unable to complete the service.
9. Emergency or personal circumstances.
10. Other.

Additional free-text details are optional. Backend records who cancelled, reason and cancellation time; the other party cannot edit the reason.

Do not provide a Provider Cancel action for Pending/Clarification; Provider rejection is Rejected, not Cancelled. Do not allow cancellation after On The Way or after In Progress begins.

### 7.2 Execution status

Only Provider updates execution status after acceptance:

- On The Way is optional and is set only when travel actually starts; no two-hour activation window.
- Provider may move directly from Accepted to In Progress.
- Only Provider declares Completed.
- UI must not expose arbitrary status selection or allow either party to bypass Backend lifecycle validation.

## 8. Customer and Provider Booking views

### 8.1 Customer Active Bookings

- One My Active Bookings page lists Pending, Clarification, Accepted, On The Way and In Progress.
- Sort by latest activity first.
- No status filter is provided on this page.
- Each card shows Provider, service category, status, appointment, current price clearly identified as proposed or agreed, and short problem summary.
- Card opens Booking details.

### 8.2 Provider Booking Requests

- Separate Provider Booking Requests page lists Pending and Clarification only.
- Sort by latest activity first; no filter is provided.
- Card shows Customer name, service category, status, request received date, problem summary, initial Customer offer and Requested Appointment.
- All actions are performed from Booking request details, not from the list card.
- When Accepted, the Booking leaves this request list and appears in Provider schedule view.

### 8.3 Provider Schedule

- Monthly view made from day widgets, not a traditional calendar.
- Show days in selected month; current day selected by default when page first opens.
- Selecting a day displays its bookings.
- Provider can navigate previous and future months.
- Only Accepted, On The Way and In Progress bookings appear.
- Opening a Booking navigates to its details; actions remain on details page.
- Pending/Clarification remain in Provider Booking Requests.

### 8.4 Booking History

- Both Customer and Provider have a Booking History page.
- Only terminal statuses appear: Completed, Cancelled and Rejected.
- Sort by most recent service appointment first.
- Allow filtering by status.
- Previous Booking details remain accessible; existing Chat, if present (Completed/Cancelled only — a Rejected Booking never had a Chat), is read-only from history.
- Pending or Accepted open Bookings do not belong in History.

## 9. API command, concurrency and server authority

### 9.1 Initial endpoint inventory

Architecture v1.0.1 Section 19.3 lists the following initial /api/v1 routes (this is an initial inventory, not a complete frozen contract):

- POST /bookings — create Booking.
- GET /bookings/{bookingId} — participant Booking details.
- PATCH /bookings/{bookingId}/request — Customer edits before first Provider response.
- GET /bookings/me/active — active Bookings.
- GET /bookings/me/history — terminal history.
- GET /bookings/me/schedule — Provider schedule.
- POST /bookings/{bookingId}/reject — Provider rejection.
- POST /bookings/{bookingId}/cancel — permitted cancellation.
- POST /bookings/{bookingId}/status-transitions — Provider execution state.
- GET/POST /bookings/{bookingId}/offers plus offer accept/reject subroutes.
- GET/POST /bookings/{bookingId}/clarifications plus Customer response route.
- GET/POST /bookings/{bookingId}/appointment-proposals plus accept/decline subroutes.

Exact method/path/DTO for every nested action, validation and errors must be frozen through SH-API-01 and the relevant Backend Booking context before implementation. Do not construct alternative endpoints or bypass the contract.

### 9.2 Booking version and idempotency

- Every Booking Aggregate mutation in the approved design carries expectedVersion, except initial Booking creation.
- New Booking starts with version 1.
- Each successful Booking Aggregate mutation increments version exactly once.
- Backend validates and persists the mutation in the same Firestore transaction.
- Version mismatch returns HTTP 409 with error.code VERSION_CONFLICT.
- Client must refresh authoritative Booking state, display the difference and require explicit user review before a new user action/retry.
- Same idempotency key and same canonical payload returns the original outcome.
- Same key with different canonical payload returns 409.
- Idempotency replay is checked before re-evaluating a now-stale expectedVersion.
- Ambiguous mutation timeout must not trigger automatic background retry. Preserve the draft/key; explicit retry follows the shared API and Offline contract.

Do not assume a failed network response means the server did not commit. Do not show a mutation as successful without authoritative acknowledgement.

### 9.3 Write boundary

- All Booking-changing requests pass through Flask.
- Flutter direct Firestore access is limited to approved reads/listeners with Security Rules and participant constraints.
- Backend checks Firebase ID Token, trusted role, participant/ownership, current Booking state, current Provider rules and referential integrity.
- Flutter may hide controls for obviously unavailable actions, but Backend remains authoritative against modified clients.

## 10. Media limits and Shared Media boundary

Booking feature owns *which actor/scenario may attach how many images*; Shared Media owns physical asset lifecycle and storage access.

| Scenario | MVP limit |
|---|---:|
| Customer initial Booking request | Maximum one optional image. |
| Provider clarification request | Up to three images. |
| Customer clarification response | Maximum one optional image. |
| Regular Chat | No attachments. |
| Review | No images/files. |

Image source constraints:

- JPG/JPEG/PNG/WEBP.
- Maximum 5 MB per source image before compression.
- Automatic compression before upload.

Use the Shared Media upload-session / signed upload / completion flow. Backend validates the stored object and attachment eligibility. Do not treat a selected local image or successful signed upload alone as a committed Booking attachment; await the appropriate authoritative response.

## 11. Chat, Notifications and Reviews boundaries

- Booking acceptance may make BookingChat available as specified by the Chat contract; Chat owns its message UI and rules.
- Regular Chat is not used for negotiation or clarification.
- No regular Chat message push is sent.
- Business-event push is Backend-initiated after commit and belongs to Notifications; the Booking UI must not send FCM itself.
- Review eligibility is based on Booking Completed, but Reviews & Ratings owns review publication and Provider reply.
- No payment or money-transfer action belongs in Booking. The agreed price is retained only as part of the Booking agreement record; actual settlement is outside the app.

## 12. Offline and Draft behavior

Follow the shared Offline & Sync context:

- Cached Booking data is read-only; no local status, offer, appointment or cancellation mutation can be treated as committed.
- Active Booking cache TTL: five minutes.
- Closed Booking history TTL: 24 hours.
- An unsent Booking/negotiation/clarification form may be retained as a local Draft with owner_uid and relevant base Booking version/snapshot.
- Draft has no TTL, but it is not a Booking/Offer/Clarification response on the server.
- New Booking submission requires connectivity, refresh of Provider service/price/schedule, user review of changed assumptions and explicit submit.
- Existing Booking mutation requires latest Booking fetch and version check before explicit submission.
- HTTP 409 keeps the draft, refreshes Booking and requires user review; no silent merge/Last Write Wins.
- Timeout keeps draft and same idempotency key; no automatic retry or draft submission on reconnect.
- Delete a draft only after positive server acknowledgement or explicit user deletion, subject to shared media draft cleanup.
- Account-scoped local data must never cross owner_uid boundaries. Logout retain-vs-clear disk policy remains open; do not choose a destructive behavior.

## 13. Flutter architecture and UI state guidance

Use Bloc/Cubit for the request form, detail view, offer/appointment/clarification state, cancellation flow, lists, schedule and history.

- Separate Customer and Provider actions by the authoritative account role.
- Centralize API calls in repositories/Use Cases through SH-API-02.
- Model explicit Loading, Loaded, Empty, Submitting, ValidationError, NetworkError, Conflict, DraftSaved, OutcomeUnknown and ServerConfirmed states as relevant.
- Display offer/appointment history from Backend state; do not synthesize an agreement from one side's action.
- Make proposed price vs final agreed price visually distinct.
- Show requested appointment vs confirmed appointment distinctly.
- Render each status/action based on current server state and actor permissions.
- Use approved Arabic RTL Figma screens and Design System components; do not redesign screens or add unsupported workflows.

## 14. Testing requirements

### Booking request

- Required description and 1,000-character limit.
- Initial offer amount required; optional note.
- Price floor based on Booking's Starting Price snapshot; integer-piastres mapping.
- Future requested appointment, minute precision and Provider working-period validation.
- Same-day future appointment allowed.
- Default address vs Booking-specific address behavior and snapshot isolation.
- One optional image maximum, accepted formats and source-size limit.
- Request edits accepted before first Provider response and locked after any qualifying first response.

### Negotiation and clarification

- Multiple counteroffers, offer history, minimum price floor and no round/deadline cap.
- Price accepted without appointment agreement does not become Accepted.
- Both final price and appointment agreement required.
- Only one open Clarification at a time; one Customer response; returns to Pending.
- Provider may create a subsequent Clarification after the previous one closes.
- Provider up to three images vs Customer maximum one image.
- No expiry/deadline/reminder behavior.

### Lifecycle, cancellation and schedule

- Every allowed/denied state transition and role combination.
- Both parties may cancel Accepted only before On The Way.
- Provider cannot cancel Pending/Clarification; reject instead.
- No cancellation after On The Way/In Progress or after terminal state.
- Cancellation reason required, optional note, actor/time recorded and reason immutable to other party.
- Provider-only execution actions; optional On The Way and direct Accepted → In Progress.
- Customer/Provider active lists, schedule day/month behavior and terminal history filters/sorts.

### API, concurrency and integration

- expectedVersion required for each Booking mutation except initial creation.
- 409 stale state refreshes and retains user draft for explicit review.
- Idempotency duplicate/replay, key/payload mismatch and concurrent request behavior.
- Invalid actions produce no partial mutations.
- Backend revalidates current Provider data and Booking snapshots remain immutable.
- Security negatives for wrong role, non-participant and resource ownership.
- Media failures and post-commit notification failures follow their own contexts and do not create incorrect Booking rollback.

## 15. Related WBS and gates

Relevant Task Board v1.2 items — always inspect current Owner, dependencies, acceptance criteria and status:

- SH-FL-01 — Flutter application foundation.
- SH-API-02 — Flutter API client and integration layer.
- SH-DS-01 — Design System.
- SH-API-01 — API Capability contract freeze.
- BE-BOOK-01 — Booking creation, initial offer and Booking read APIs.
- BE-BOOK-02 / BE-BOOK-03 — Booking/negotiation/Clarification and lifecycle Backend capabilities; confirm precise current task scope in Task Board.
- FL-BOOK-01 — Customer Booking request and initial offer UI.
- FL-BOOK-02 — Provider response, negotiation and Booking lifecycle UI.
- INT-BOOK-01 — Booking, negotiation and Clarification integration.
- Relevant Provider dependencies: BE-PROV-01, BE-BOOK-01, INT-PROV-01.
- Relevant Media dependencies: BE-MEDIA-01, FL-MEDIA-01, INT-MEDIA-01.
- Relevant Offline tasks: FL-OFF-01, FL-OFF-02, INT-OFF-01, TEST-OFF-01.
- Relevant system testing: TEST-E2E-01, TEST-REG-01 and TEST-PERF-01.
- Security prerequisites: SH-SEC-01 and TEST-SEC-01; protected direct Firestore reads wait for the Security Gate.

## 16. Explicit MVP exclusions and open items

Do not implement:

- Four-hour, 24-hour or other negotiation/response deadlines.
- Booking Expired status or automatic expiry.
- Deadline/time-based reminders.
- Repriced/Rescheduled as main statuses.
- Automatic slot reservations, service duration or overlap prevention.
- Bulk Provider requests.
- Payment screen, payment tracking, wallet, receipt or settlement state.
- Chat attachments or Chat-based negotiation/clarification.
- Local business mutation queue, background retry or automatic Draft replay.

Open implementation work includes:

- Final endpoint DTOs, nested route contracts, validation/error catalogue and OpenAPI.
- Exact field-level persistence schema, indexes and Rules.
- Query/page ordering and list projection details.
- Concurrency tests for every Booking Aggregate mutation.
- Exact UI details only as represented in Figma and the approved Design System.
- Integration with Shared Media, Provider data, Chat, Notifications and Reviews.

Do not claim Booking feature complete from a form UI or mocked happy path. Require Backend, Flutter, API, Security, Media, Offline and integration evidence assigned in the current Task Board.

## 17. Change traceability

- **SRS v2.1:** Sections 6–8, 9–12; Appendix E Booking, negotiation, appointment, clarification and cancellation requirements.
- **Architecture v1.0.1 EN:** Sections 5, 7–10, 12, 18.2–18.8, 19.3–19.6, 20–21.
- **Task Board v1.2:** SH-FL-01, SH-API-01, SH-API-02, SH-DS-01, BE-BOOK-01/02/03, FL-BOOK-01/02, INT-BOOK-01, relevant Media/Offline/Security/E2E/Regression/Performance tasks.
- **Related contexts:** Backend Booking; Provider Management; Shared Media; Chat; Reviews & Ratings; Notifications; cross-cutting API Client & Contracts; Firebase & Security; Offline & Sync; Media & Storage; Testing & Observability; Design System & Localization.
