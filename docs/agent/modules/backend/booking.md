# Backend Module Context — Booking

**Status:** Available — derived implementation guidance  
**Baseline date:** 08 December 2026  
**Canonical sources:** Architecture v1.0.1 EN; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1

> Booking is the single Aggregate Root and sole owner of Booking lifecycle rules. Negotiation and Clarification are capabilities inside Booking, not independent lifecycle-owning modules.

## 1. Purpose and ownership

Booking owns:

- Booking creation, read/list projections, and participant-specific lifecycle access.
- The Booking Aggregate Root, request details, address/service/price snapshots, and lifecycle version.
- PriceOffer negotiation history and price agreement.
- AppointmentProposal history for requested appointment, pre-acceptance agreement, and post-acceptance rescheduling.
- ClarificationRequest lifecycle and Customer response.
- Rejection, cancellation, execution status changes, and BookingStatusHistory.
- Booking-owned eligibility contracts consumed by Chat and Reviews.

Booking is the **only** module that changes Booking lifecycle status and enforces Booking transitions.

Booking does **not** own:

- Provider service/category/Starting Price, coverage, or working schedule. Provider Management is authoritative; Booking revalidates these sources.
- UserAccount or role-profile data. Accounts & Profiles owns them.
- Physical image/file storage lifecycle. Shared Media owns MediaAsset and signed access; Booking owns attachment eligibility/count/edit-lock rules for Booking/Clarification contexts.
- BookingChat or ChatMessage persistence lifecycle. Chat owns those records and uses Booking eligibility.
- Review or RatingSummary. Reviews & Ratings owns those records and uses Booking completion eligibility.
- Payments, payment state, receipts, settlement, or financial transaction tracking. No such feature exists in MVP.

## 2. Aggregate model

### 2.1 Booking Aggregate Root

Booking holds current lifecycle state and the stable references/snapshots needed for the transaction. The approved conceptual components include:

| Element | Model / responsibility |
|---|---|
| Booking | Aggregate Root and sole lifecycle authority |
| CustomerRequestDetails | Value Object containing problem description and initial image references |
| ProviderServiceSnapshot | Value Object preserving Provider/service/category identity and booking-time Starting Price |
| BookingAddressSnapshot | Value Object preserving service address independently of CustomerDefaultAddress |
| PriceOffer | Entity representing historical initial/counter offers and their outcomes |
| AppointmentProposal | Entity representing initial requested appointment and later proposals/reschedules |
| ClarificationRequest | Entity representing one clarification request and its Customer response |
| CancellationDetails | Value Object embedded in Booking, recording actor, required reason, optional details, and cancellation time |
| BookingStatusHistory | Child history of lifecycle status transitions only |

Entities have identity/lifecycle. Value Objects are owned by their containing aggregate and do not have independent lifecycle. Do not split Negotiation or Clarification into a separate module that can change Booking state.

### 2.2 Approved logical Firestore mapping

Architecture v1.0.1 Section 18 records:

- bookings/{bookingId} — Booking Aggregate Root, random Booking ID.
- bookings/{bookingId}/priceOffers/{offerId} — one document per historical offer, random child ID.
- bookings/{bookingId}/appointmentProposals/{proposalId} — one document per initial/reschedule proposal, random child ID.
- bookings/{bookingId}/clarificationRequests/{requestId} — one document per clarification request, random child ID; Customer response is embedded as a Value Object.
- bookings/{bookingId}/statusHistory/{historyId} — lifecycle transition history.

Child documents do not repeat bookingId by default. Booking stores participant Account IDs, current price/appointment, stable request/service/address snapshots, current lifecycle data, and latestActivityAt. The exact field catalogue, optional/null representation, indexes, and Rules still require the approved database work; do not add guessed fields.

## 3. Booking creation

### 3.1 Preconditions and revalidation

A Customer creates one Booking for one Provider and that Provider's single service. There is no bulk-request operation.

Before creating the Booking, Backend must revalidate current authoritative source data rather than trusting a potentially stale Discovery card:

- Customer is authenticated, verified, and has the Customer role.
- Target Provider account is valid and eligible for discovery/use.
- The selected ProviderService exists, belongs to the selected Provider, and is the Provider's single valid active service.
- The Provider currently covers the Customer's selected service Governorate.
- The Provider has a valid working day/period and the requested appointment falls within the current schedule.
- Current Starting Price is at least EGP 300; the Customer's initial offer cannot be below the Starting Price to be snapshotted.
- The supplied service address is complete and authorized for this Booking.

If any source data is stale or invalid, stop the command and require the Customer to refresh/review. Do not silently use stale Discovery data.

### 3.2 Required request content

- Problem description is required and has a maximum of 1,000 characters.
- The Customer supplies an initial PriceOffer with a mandatory amount and optional short note.
- No offer or final agreed price may be below the Starting Price snapshot for the Booking.
- One Requested Appointment is selected to minute precision; it must be in the future and within Provider working periods. Same-day future appointments are allowed.
- Use CustomerDefaultAddress automatically unless the Customer selects a different Booking-specific Service Address.
- The Booking-specific address is separate from CustomerDefaultAddress; later account-address changes must not rewrite the Booking snapshot.
- The full service address is visible to the Provider participating in that Booking as soon as the request arrives.
- The Customer who owns the Booking may also read the complete Booking document and its address snapshot; other accounts cannot read it.

### 3.3 Image rules

- Initial Booking request: at most **one optional image** in MVP.
- Formats: JPG/JPEG/PNG/WEBP.
- Maximum 5 MB per image before automatic compression.
- Images are compressed before upload.
- Shared Media owns physical upload/storage/access; Booking validates context, ownership, count, and edit eligibility.
- Production retains the separately documented higher image allowance; do not apply the Production limit to MVP.

### 3.4 Creation consistency

Task Board BE-BOOK-01 requires atomic Booking creation with request details, BookingAddressSnapshot, ProviderServiceSnapshot, initial offer, and Requested Appointment. The persisted result must never expose a Booking without its required initial offer and requested appointment. Implement the required consistency boundary and verify transaction/rollback/idempotency behavior; do not interpret external side effects (email, storage uploads, FCM) as part of an irreversible Firestore transaction.

A Customer may create multiple independent Bookings at the same time for different Providers. Each Booking is its own Aggregate and lifecycle.

## 4. Editing before first Provider response

The Customer may edit the following only before the Provider's first response:

- Problem description.
- Initial request images.
- Initial PriceOffer.
- Booking-specific service address.
- Requested Appointment.

A first Provider response includes accepting the Customer's offer, counteroffering, requesting clarification, proposing an appointment change, or rejecting the request.

Record the first Provider response point (firstProviderResponseAt in the approved model description) and lock those original request fields afterward. Subsequent price/time changes must use the dedicated negotiation operations; they must not silently rewrite the initial snapshots/history.

## 5. Price negotiation

- The Customer's initial offer is the first PriceOffer.
- Each offer has a mandatory amount and optional short note; no structured cost-breakdown form.
- The Provider may accept the Customer offer, submit a counteroffer, request clarification, propose another appointment, or reject the Booking.
- The Customer may accept a counteroffer or submit another counteroffer.
- Negotiation has no maximum number of rounds and no time limit.
- Historical offers are retained with sender, amount, timestamp, and optional note.
- PriceOffer outcomes include Pending, Accepted, Rejected, Cancelled, and Superseded.
- Rejecting an individual offer rejects that offer only; Booking remains Pending and negotiation may continue.
- A Booking reaches Accepted only after both final price and appointment are agreed. Price agreement alone must not set Booking to Accepted.
- Record the agreed price and accepted PriceOffer reference under the approved model.
- Starting Price changes after Booking creation do not alter the Booking's Starting Price snapshot or minimum for that existing Booking.
- Clarification does not change the original PriceOffer; price changes use PriceOffer negotiation.

Do not confuse an individual offer's Rejected outcome with the Provider's final rejection of the Booking.

## 6. Appointment negotiation and rescheduling

### 6.1 Before acceptance

- The Customer submits a Requested Appointment with the Booking.
- The Provider may accept it or propose an alternative.
- The Customer may respond or propose another time.
- Only one appointment proposal may be pending at a time.
- The Booking remains Pending until both final price and appointment are agreed.
- A requested time within working periods is not a guaranteed available slot.

### 6.2 After acceptance

- Either party may propose an alternative appointment while the Booking has not reached On The Way.
- Proposals may repeat; only one proposal may await response at a time.
- A proposed appointment must be future-dated and within the Provider's **current** working schedule at proposal creation.
- Current confirmed appointment remains in force until an alternative is accepted.
- A declined or unresolved proposal does not replace the confirmed appointment.
- On acceptance, update the confirmed appointment, retain proposal/change history, and keep Booking status Accepted.
- An alternative may still be proposed after the original appointment time has passed, provided the Booking remains Accepted and the Provider has not started travelling.
- No proposal expiry or response deadline applies.

The proposal model uses Pending, Accepted, Declined, and Superseded outcomes. Schedule edits do not auto-change existing proposals or confirmed appointments.

## 7. Clarification

Clarification is a Booking capability, not a separate lifecycle owner.

- Provider may request clarification before acceptance and may repeat it after the Customer has answered the previous request.
- Only one clarification request may be open at a time.
- Provider request and Customer response may each contain text, images, or both; at least one text item or image is required.
- Provider clarification request: up to **three images**.
- Customer clarification response: up to **one image in MVP** (Production retains up to three).
- Same allowed formats and 5 MB per-image pre-compression limit apply; images are automatically compressed before upload.
- Customer submits one response per request.
- After the response, the request closes and Booking status returns to Pending.
- Provider may then raise another clarification request.
- Clarification does not change the original price offer.
- No response deadline, reminder, automatic timeout, or Expired outcome applies.

Booking owns the number/content eligibility rules for these attachments. Shared Media owns physical file handling.

## 8. Booking status and transition ownership

The complete MVP main statuses are:

- Pending
- Clarification
- Accepted
- On The Way
- In Progress
- Completed
- Rejected
- Cancelled

Expired is not an MVP status. Repriced and Rescheduled are not main statuses; they are operations/events represented through offer/proposal history.

### 8.1 Pre-acceptance rejection

- Provider may finally reject during review/negotiation.
- The operation sets Booking to Rejected and requires a reason from the fixed SRS rejection-reason catalogue; optional details are allowed where the selected reason is Other.
- Do not use Cancelled to represent a Provider's pre-acceptance rejection.

### 8.2 Cancellation

| Current status | Customer | Provider |
|---|---|---|
| Pending / Clarification | May cancel | Does not cancel; may reject before acceptance |
| Accepted | May cancel before On The Way | May cancel before On The Way |
| On The Way / In Progress | Cannot cancel in app | Cannot cancel in app |
| Completed / Rejected / Cancelled | Cannot cancel | Cannot cancel |

Every cancellation requires one reason from the unified SRS list for both roles; optional explanatory text may be included. Record who cancelled, reason, optional details, and timestamp. The other party cannot edit the reason.

### 8.3 Execution status

- Only Provider updates execution statuses after acceptance.
- On The Way is optional and is set manually only when travel actually begins.
- Provider may move directly from Accepted to In Progress.
- Only Provider declares Completed; there is no second Customer confirmation.
- Neither party may bypass allowed transitions or permissions.
- No service duration/end-time model or automatic overlap prevention exists in MVP.

BookingStatusHistory records lifecycle status transitions only; it is not a duplicate event log for every negotiation action or chat message.

## 9. Reads, lists, history, and privacy

Approved query patterns from Architecture Section 18.4:

- Customer Active Bookings: query Booking records by customerAccountId, active statuses, ordered by latestActivityAt descending then Document ID.
- Provider Booking Requests: query by providerAccountId, Pending/Clarification, ordered by latestActivityAt descending then Document ID.
- Provider Schedule: query by providerAccountId and Accepted/On The Way/In Progress; sort by confirmed appointment for the selected day/month view.
- Booking History: query by participant Account ID and terminal statuses Completed/Cancelled/Rejected; order by most recent service appointment; optional status filter.

SRS page behavior:

- Customer active list includes Pending, Clarification, Accepted, On The Way, and In Progress; sort latest activity first, no status filter.
- Provider request list includes Pending and Clarification only.
- Accepted active Provider Bookings appear in the Provider schedule view, not the request inbox.
- Both roles' history lists terminal statuses only: Completed, Cancelled, Rejected; most recent service appointment first; optional status filter.
- Closed-booking Chat remains read-only from history for Completed/Cancelled/Rejected, following SRS FR-CHAT-005. Rejection itself does not create a Chat root.

Flutter direct Booking reads require the approved Security Rules path and participant constraints. For counterpart display data, Architecture Section 18.4 specifies a Flask Batch API: Flutter submits Booking IDs, not arbitrary Account IDs; Backend authenticates the caller, verifies participation in each Booking, and returns only the counterpart's current display-safe name and profile-picture MediaAsset reference/appropriate short-lived access URL. Do not return counterpart private email or phone.

Booking addresses, problem details, images, and other private Booking content remain accessible only to authorized Booking participants. Historical records retain Account IDs and display current name/profile picture; they do not snapshot historical names/photos.

## 10. Concurrency, idempotency, and stale state

- All business-changing Booking commands go through Flask; Flutter must not write Booking business state directly to Firestore.
- Each command validates authenticated role, participant/ownership, current Booking status, relevant Provider source data, and Domain invariants.
- Use the approved expectedVersion and Idempotency-Key behavior for mutations.
- A stale version returns the agreed conflict behavior (409 under the API contract); the client must show current server state and require explicit user review.
- Replaying the same idempotency key with the same payload returns the original result; reusing it with a different payload is a Conflict. Concurrent duplicate commands must not apply the same mutation twice.
- Central idempotency retention is 24 hours under the Architecture decision.
- Do not silently merge, overwrite, or auto-retry an uncertain business mutation with a new key. Follow the Offline & Sync policy for explicit retry and draft review.

The exact API envelopes, request DTOs, key derivation, and all endpoint coverage remain under SH-API-01; this context does not invent them.

## 11. Cross-domain transactions and events

- Booking acceptance and BookingChat/{bookingId} creation occur in the same transaction; both succeed or fail together. No Accepted Booking without its Chat.
- Chat uses Booking-owned eligibility; Chat must not directly change Booking status.
- Reviews use Booking's completion-eligibility contract; Reviews must not mutate Booking state.
- After any business mutation commits, approved business-event FCM delivery is a direct best-effort Backend attempt. FCM failure does not roll back Booking state. There is no Queue, Outbox, Worker, or scheduled retry.
- External effects such as email, storage upload, signed-URL interactions, and FCM delivery must not be run as irreversible work inside a Firestore transaction. Transaction callbacks must be safe to retry.
- Booking's source-of-truth state remains in its Aggregate; projections and notification sends are not alternative lifecycle owners.

## 12. Payments and explicit MVP exclusions

The MVP contains no in-app payment or financial tracking:

- No payment screen, payment method, Paid/Unpaid state, receipt confirmation, transaction ledger, wallet, collection, commission, or settlement workflow.
- Agreed price is retained only as part of the Booking agreement record.
- Any actual payment/settlement occurs outside the system; the application does not execute, record, or verify it.
- No Expired status, four-hour response deadline, proposal/clarification deadline, automatic expiry, or time-based reminder.
- No automatic overlap prevention or service duration model.
- No regular Chat attachments or Chat-message Push notifications.
- No unsupported Admin, provider approval, map/GPS, or billing feature should be added to Booking.

## 13. Open implementation details and gate status

**Approved:** Booking Aggregate ownership; main status set and business rules; conceptual child models; logical collection paths; Booking query patterns; snapshot behavior; acceptance + Chat atomicity; idempotency baseline.

**Open / pending detailed implementation or validation:**

- Complete field-by-field Firestore schema and remaining ERD edge cases.
- Full composite query/index matrix and Firestore Rules compatibility.
- Exact endpoint/method/DTO/error catalogue, request validation, and API versioning.
- Booking transaction/concurrency implementation, rollback behavior, and duplicate command coverage.
- Final Booking-specific attachment metadata lifecycle with Shared Media.
- Full authorization matrix and Security Rules Emulator evidence.
- Transaction limit/performance proof for high-contention workflows and Booking acceptance + Chat creation.

Check OPEN_DECISIONS.md and QUALITY_GATES.md. Design decisions are not evidence that implementation, integration, or tests have passed.

## 14. WBS and integration map

Relevant Task Board items:

- BE-BOOK-01 — Booking creation, initial offer, snapshots, and participant reads/lists.
- BE-BOOK-02 — PriceOffer/AppointmentProposal negotiation and acceptance.
- BE-BOOK-03 — Clarification, cancellation, rejection, rescheduling, and execution transitions.
- BE-PROV-01 — upstream Provider service/coverage/schedule data.
- BE-CHAT-01 — BookingChat and message path using Booking eligibility.
- BE-REV-01 — Reviews after Booking completion.
- SH-DB-01 / SH-API-01 / SH-SEC-01 — data, API, and security foundations.
- INT-BOOK-01 — end-to-end Booking/negotiation/clarification integration.
- TEST-UNIT-01 / TEST-SEC-01 / TEST-E2E-01 — critical rule, security, and user-journey evidence.

Use the current Task Board for the single human Owner, dependencies, deliverables, acceptance criteria, start gates, and status. Do not infer task completion from target dates or this context file.

## 15. Source traceability

- Architecture v1.0.1 EN: Sections 7–10; Sections 18.1–18.8, especially 18.2–18.7.
- SRS v2.1: Sections 2, 6–9, 11–12, and the Booking data/requirements catalogues in Appendices D/E.
- MVP Scope Baseline v1.1: Booking, Negotiation, Clarification, Cancellation, Chat and Payments boundaries.
- Task Board v1.2: BE-BOOK-01, BE-BOOK-02, BE-BOOK-03, BE-PROV-01, BE-CHAT-01, BE-REV-01, SH-DB-01, SH-API-01, SH-SEC-01, INT-BOOK-01, TEST-UNIT-01, TEST-SEC-01, TEST-E2E-01.
- Handoff v1.0.1: API, Security, Offline/conflict, integration, and system-test gate requirements.
