Warning: truncated output (original token count: 27176)
Total output lines: 832

# Home Services Marketplace

## Software Requirements Specification (SRS)

**UPDATED ISSUE \| VERSION 2.1**

|     |
|-----|

| **Document ID** | HSM-SRS-2.1                                                                      |
|-----------------|----------------------------------------------------------------------------------|
| **Version**     | 2.1                                                                              |
| **Date**        | 1 December 2026                                                                  |
| **Status**      | Updated issue incorporating approved MVP changes; final document review pending. |

This updated issue specifies the Home Services Marketplace requirements within the MVP scope and incorporates the latest Project Owner-approved changes through 1 December 2026. The Project Owner decision addendum approved on 16 December 2026, recorded in `docs/agent/OPEN_DECISIONS.md` (TECH-03), clarifies the Firebase sign-in abuse-protection requirement in §3.2 and FR-AUTH-009; final document review remains pending.

## Document Control

| **Field**               | **Value**                                                                                           |
|-------------------------|-----------------------------------------------------------------------------------------------------|
| **Project**             | Home Services Marketplace                                                                           |
| **Document**            | Software Requirements Specification (SRS)                                                           |
| **Document ID**         | HSM-SRS-2.1                                                                                         |
| **Version**             | 2.1                                                                                                 |
| **Date**                | 1 December 2026                                                                                     |
| **Status**              | Updated issue incorporating the latest approved MVP scope decisions; final document review pending. |
| **Previous references** | SRS v2.0 and MVP Scope Baseline v1.1                                                                |
| **Platform scope**      | Android smartphone application – Customer and Service Provider                                      |

## Document Status

| **Classification**       | **Meaning**                                                                               |
|--------------------------|-------------------------------------------------------------------------------------------|
| **Included**             | Approved functionality to be delivered in the MVP.                                        |
| **Deferred**             | Intended for a later release; excluded from current MVP estimates and acceptance.         |
| **Excluded**             | Outside the current release unless a formal scope change is approved.                     |
| **Technical design TBD** | Engineering detail still to be selected; it does not change approved functional behavior. |

## Contents

01. Executive Summary and Document Use

02. Product Scope and Roles

03. Accounts, Authentication and Profiles

04. Provider Services, Coverage and Working Hours

05. Provider Discovery and Search

06. Booking Creation and Lifecycle

07. Clarification, Price Negotiation and Appointment Negotiation

08. Cancellation and Status Tracking

09. Booking Pages, Provider Calendar and History

10. Chat and Notifications

11. Reviews and Ratings

12. Payments

13. Non-Functional Requirements

14. Deferred and Excluded Scope

14. Consolidated Business Rules

15. Technical Design Decisions Not Yet Settled

16. Revision History and Traceability

18. Appendices: Service Categories, Governorates and Booking Statuses

19. Appendix D: Data Requirements

20. Appendix E: Functional and Non-Functional Requirements Catalogue

# 1. Executive Summary

The MVP delivers an end-to-end journey connecting a customer with a home-service provider: discover a provider, submit a booking request with an initial price offer and requested appointment, clarify and negotiate, agree on price and appointment, track service execution, and review the completed service.

| **Area**                  | **MVP decision**                                                                                                                                                                                                            |
|---------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Roles**                 | Customer and Service Provider only; one fixed role per account.                                                                                                                                                             |
| **Booking**               | One independent booking per provider; concurrent requests are allowed.                                                                                                                                                      |
| **Agreement**             | A booking becomes Accepted only after both parties agree on price and appointment.                                                                                                                                          |
| **Execution**             | Simple provider-driven status tracking.                                                                                                                                                                                     |
| **Communication**         | Dedicated Clarification before acceptance and regular text chat only after acceptance. Business-event Push Notifications are initiated by the Backend; the mobile client only registers its device token and receives them. |
| **Notifications**         | Push notifications only, excluding regular chat-message notifications.                                                                                                                                                      |
| **Payments**              | No in-app payment or financial transaction tracking.                                                                                                                                                                        |
| **Language and platform** | Arabic only; Android only in the current release.                                                                                                                                                                           |

| Requirements precedence: This SRS v2.1 is the authoritative MVP requirements reference where earlier Requirements Baseline, SRS v1.2 or SRS v2.0 wording conflicts. Unsettled technical design choices are listed in Section 15 and are not treated as approved functional behavior. |
|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|

# 2. Product Scope and Roles

## 2.1 Included in the MVP

- Android smartphone application connecting customers with home-service providers.
- Registration, sign-in, profile management and a customer default address.
- Provider profile, one service, coverage governorates and working hours.
- Provider discovery, search, governorate filtering and sorting.
- Booking requests, price and appointment negotiation, and clarification requests.
- Booking status tracking, active booking lists, provider schedule view and booking history.
- Booking-specific chat after acceptance and push notifications.
- Service reviews after completion and a provider reply.

## 2.2 User Roles

| **Role**             | **Core permissions**                                                                                                                                                                                                                                                                                               |
|----------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Customer**         | Register; browse service categories and providers; search and sort; create and edit a request before the provider’s first response; negotiate; answer clarifications; propose/accept appointment changes; track and cancel bookings as permitted; chat after acceptance; review completed bookings.                |
| **Service Provider** | Register and maintain a profile; manage one service; set governorates and working hours; receive and review requests; inspect descriptions, images and address; submit counteroffers, clarification and appointment proposals; accept/reject requests; update execution status; manage schedule; reply to reviews. |

There is no Admin role or administration dashboard in the MVP. Each account has exactly one role, selected at sign-up and fixed thereafter. Providers do not undergo a verification or approval process before appearing.

# 3. Accounts, Authentication and Profiles

## 3.1 Registration, Sign-in and Password Recovery

| **Item**               | **Approved requirement**                                                                            |
|------------------------|-----------------------------------------------------------------------------------------------------|
| **Registration data**  | Full name, email, password and password confirmation, and role selection. Phone number is optional. |
| **Sign-in**            | Email address and password only; phone-number sign-in is not included in the MVP.                   |
| **Email verification** | Mandatory email OTP. The user cannot access the application before verification.                    |
| **Password recovery**  | Numeric OTP sent to the registered email address.                                                   |
| **Phone number**       | Optional, no phone OTP, and private from other users.                                               |
| **Email address**      | Fixed after registration; cannot be changed in the application.                                     |
| **Account role**       | Customer or Service Provider only; fixed after account creation.                                    |
| **Password**           | Minimum 8 characters; supports at least 64 characters; no mandatory composition rules.              |

## 3.2 Sign-in Abuse Protection

Email/password sign-in is performed directly through the Firebase Authentication client SDK. Firebase-managed protections govern abuse throttling and any temporary rejection or retry guidance returned by the service. The MVP does not guarantee a fixed failed-attempt threshold, time window, progressive-delay sequence, or permanent-lockout policy. The client shall display the Firebase Auth result and shall not substitute a UI-only timer for service-side protection. App Check is not an MVP sign-in requirement.

## 3.3 Profile Picture and Account Details

- Basic profile-picture upload and update; no advanced editing tools.
- Profile picture and name are visible to relevant Customer and Provider users according to access permissions.
- Editable profile details may be updated at any time, except that the registered email address is fixed.

## 3.4 Customer Default Address

| **Field**             | **Rule**                                                                                                                                    |
|-----------------------|---------------------------------------------------------------------------------------------------------------------------------------------|
| **Timing**            | A default address is mandatory during Customer registration.                                                                                |
| **Required fields**   | Governorate, manually entered City / Area, Street and Building Number.                                                                      |
| **Optional fields**   | Floor / Apartment and Landmark.                                                                                                             |
| **Edit and delete**   | The default address may be edited or deleted later.                                                                                         |
| **Search behavior**   | Governorate is preselected from the default address. If no default address remains, the Customer is asked to select a governorate manually. |
| **Location services** | No maps, GPS or automatic precise-location detection.                                                                                       |

The Customer may select a different service address for an individual booking. That address is stored only with the booking and does not replace the account default address.

# 4. Provider Services, Coverage and Working Hours

## 4.1 One Service per Provider

- Each Service Provider may list exactly one service in the MVP, selected from the fixed ten categories.
- At least one valid service must always remain on the Provider profile.
- Starting Price is mandatory, must be at least EGP 300, and is the minimum acceptable price for the booking negotiation.
- The sole service cannot be deleted if that would leave the Provider without a service.

> **Atomic edit / replacement rule**
>
> Changing the service category is treated as an atomic Edit / Replace Service operation. The system must not allow the Provider to delete the sole service first and leave the profile without a valid service, and must not allow two active services in parallel during replacement.

## 4.2 Coverage Areas

- A Provider selects one or more governorates from the fixed list of 27 Egyptian governorates (Appendix B).
- At least one governorate must always remain selected.
- Governorates may be added or removed at any time.
- No city/area-level coverage selection or GPS coverage is included.

## 4.3 Working Days and Hours

- A recurring weekly schedule lets the Provider choose working days.
- The same selected working periods apply to all selected working days.
- Multiple work periods may be defined per day, for example 09:00–13:00 and 17:00–21:00.
- The schedule may be edited at any time.
- No vacation exceptions, special-day exceptions or temporary booking pause are included.
- Customers choose a requested time within working periods, but this does not guarantee actual availability or automatically prevent overlapping bookings.

# 5. Provider Discovery and Search

## 5.1 Categories and Search

- A fixed list of ten service categories is used (Appendix A).
- Search by Provider name or service type; category browsing is supported.
- The Customer’s governorate is preselected from the default address and may be changed manually.
- Search and filtering operate at governorate level only. Manually entered City / Area is not a search/filter criterion.
- Sorting is available by average rating or Starting Price.

## 5.2 Provider Listing Card

- Profile picture, name, service category, Starting Price, average rating and review count.
- Bio, years of experience, and working days/hours appear on the Provider Details page only.

## 5.3 Provider Details Page

- Shows core Provider information, optional bio, self-declared (unverified) years of experience, the single service and price, covered governorates, working days/hours.
- Shows average rating, review count, all published reviews and Provider replies.
- Includes a Request Service action that starts a booking for the displayed Provider and service.
- No phone number, personal address, maps, portfolio or verification badge is shown.

# 6. Booking Creation and Lifecycle

## 6.1 Booking Request Creation

| **Item**                      | **Approved requirement**                                                                                                                                         |
|-------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Provider selection**        | One booking is associated with one Provider and that Provider’s single service. No bulk request action.                                                          |
| **Concurrent requests**       | A Customer may submit multiple independent bookings at the same time to different Providers.                                                                     |
| **Problem description**       | Required; maximum 1,000 characters.                                                                                                                              |
| **Problem images**            | Up to 1 optional image per booking request in the MVP. Production retains the prior limit of up to 3 images.                                                     |
| **Formats**                   | JPG / JPEG / PNG / WEBP.                                                                                                                                         |
| **Image size**                | Maximum 5 MB per image.                                                                                                                                          |
| **Compression**               | All images are automatically compressed before upload.                                                                                                           |
| **Initial price offer**       | Customer submits the initial offer with the request: mandatory amount and optional short note.                                                                   |
| **Requested appointment**     | One date and time selected to the minute; it must be in the future and within Provider working periods. Same-day future appointments are allowed.                |
| **Service address**           | Default address is used automatically; a different booking-specific address may be selected.                                                                     |
| **Address visibility in MVP** | The full service address is visible to the Provider associated with the request as soon as the request arrives, including street, building and optional details. |

## 6.2 Editing Before the Provider’s First Response

The Customer may edit the problem description, images, initial price offer, service address and requested appointment only before the Provider’s first response. A first response includes accepting the offer, submitting a counteroffer, requesting clarification, proposing an appointment change or rejecting the request. After the first response, these request fields are locked; subsequent changes use the dedicated negotiation operations.

## 6.3 Price Offers and Negotiation

- The Customer submits the first price offer with the booking request.
- Every offer has a mandatory amount and an optional short note; no structured cost-breakdown form is used.
- No offer or final agreed price may be below the Starting Price snapshot stored when the booking is created. Starting Price itself must be at least EGP 300.
- The Provider may accept the Customer offer, submit a counteroffer, request clarification, propose a different appointment or reject the request.
- The Customer may accept a counteroffer or submit another counteroffer. Negotiation may continue without a maximum number of rounds or a time limit.
- Previous offers are retained with sender, amount, timestamp and optional note.
- Later changes to the Provider Starting Price do not change the minimum snapshot for an existing booking.
- Accepting a price alone does not set the booking to Accepted; the appointment must also be agreed.

## 6.4 Clarification Requests

- The Provider may request clarification before acceptance and may repeat clarification requests during the pre-acceptance review and negotiation stage.
- Only one clarification request may be open at a time.
- Each clarification request and Customer response may contain text, images or both; at least one text item or image is required.
> A Provider clarification request may include up to 3 images. A Customer clarification response may include up to 1 image in the MVP; the Production limit for a Customer response remains up to 3 images. The same formats and 5 MB per-image limit apply, and all images are automatically compressed before upload.
>
- The Customer sends one response per clarification request. After that response, the current clarification closes and booking status returns to Pending.
- The Provider may submit another clarification request after the Customer responds.
- Clarification does not change the original price offer; any price change occurs through price negotiation.
- No response deadline, reminder or automatic Expired outcome applies.

## 6.5 Appointment Negotiation Before Acceptance

The time selected by the Customer is a Requested Appointment, not a guaranteed slot. The Provider may accept it or propose an alternative. The Customer may respond or propose another time. The booking remains Pending until both the final price and appointment are agreed.

## 6.6 Rescheduling After Acceptance

- After Accepted, either party may propose an alternative appointment while the booking has not reached On The Way.
- Proposals may repeat; only one proposal may await a response at a time.
- A proposed appointment must be in the future and within the Provider working days/hours.
- The currently confirmed appointment remains in force until an alternative is accepted. Rejection or an unresolved proposal does not replace the confirmed appointment.
- When accepted, the confirmed appointment is updated and the booking remains Accepted; proposal/change history is retained.
- An alternative may still be proposed after the original appointment time has passed, provided status remains Accepted and the Provider has not started travelling.
- No proposal-expiry or response deadline applies.

## 6.7 Booking Statuses

| **Status**        | **Definition / rule**                                                                                      |
|-------------------|------------------------------------------------------------------------------------------------------------|
| **Pending**       | Submitted request awaiting Provider review or negotiation on price/appointment.                            |
| **Clarification** | An open clarification is waiting for the Customer response; after response the booking returns to Pending. |
| **Accepted**      | Both parties agreed on the final price and confirmed appointment.                                          |
| **On The Way**    | Provider has actually started travelling to the Customer; optional status manually set by Provider.        |
| **In Progress**   | Provider has started performing the service; may follow Accepted directly or follow On The Way.            |
| **Completed**     | Provider declared the service finished; no second Customer confirmation.                                   |
| **Rejected**      | Provider finally rejected the request during review or negotiation.                                        |
| **Cancelled**     | Booking cancelled by an authorized party under the cancellation rules.                                     |

Expired is not used in the MVP. Repriced and Rescheduled are not main statuses; they are events/operations with quote or appointment history. No service duration is defined: the booking stores a start appointment only, with no calculated end time and no automatic overlap prevention.

# 7. Cancellation and Status Tracking

## 7.1 Cancellation Permissions

| **Booking status**                   | **Customer**                          | **Service Provider**                                            |
|--------------------------------------|---------------------------------------|-----------------------------------------------------------------|
| **Pending / Clarification**          | May cancel; status becomes Cancelled. | Does not cancel; may reject the request, resulting in Rejected. |
| **Accepted**                         | May cancel.                           | May cancel.                                                     |
| **On The Way**                       | Cannot cancel in the app.             | Cannot cancel in the app.                                       |
| **In Progress**                      | Cannot cancel in the app.             | Cannot cancel in the app.                                       |
| **Completed / Rejected / Cancelled** | Cannot cancel.                        | Cannot cancel.                                                  |

Cancellation after acceptance is permitted only before On The Way. If the Provider moves directly from Accepted to In Progress, cancellation is no longer available once execution starts. A Provider declining a pre-acceptance request uses Rejected, not Cancelled.

## 7.2 Cancellation Reasons

Every Cancelled operation requires one reason from the same unified list for both roles. Additional free-text details are optional.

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

The system records who cancelled, the selected reason and the cancellation time. The other party cannot edit the reason.

## 7.3 Status Tracking

- Only the Provider updates execution statuses after acceptance.
- On The Way is optional and may be set only when travel actually begins, at any time after Accepted; there is no two-hour window.
- The Provider may move directly from Accepted to In Progress.
- Only the Provider declares Completed.
- Neither party may manually bypass status transitions or permissions.

# 8. Booking Pages, Provider Calendar and History

## 8.1 Customer Active Bookings

- One My Active Bookings page lists Pending, Clarification, Accepted, On The Way and In Progress.
- Bookings are sorted by latest activity first; no status filter is provided.
- Each card shows Provider, service category, booking status, appointment, current price clearly identified as proposed or agreed, and a short problem-description summary.
- Selecting a card opens booking details.

## 8.2 Provider Booking Requests

- A separate Provider Booking Requests page lists Pending and Clarification only.
- Requests are sorted by latest activity first; no filter is provided.
- Each card shows Customer name, service category, status, request received date, problem summary, Customer initial offer and requested appointment.
- All actions are performed from the booking request details page, not from the list card.
- When a booking becomes Accepted, it leaves the request list and moves to the Provider schedule view.

## 8.3 Provider Schedule View

- A monthly view built from day widgets, not a traditional calendar.
- Days in the selected month are shown; the current day is selected by default when the page first opens.
- Selecting a day displays that day’s bookings.
- The Provider may navigate to previous and future months.
- Only accepted active bookings are shown: Accepted, On The Way and In Progress.
- Opening a booking navigates to its details page; actions remain on the details page.
- Pending and Clarification requests remain in the separate Provider Booking Requests page.

## 8.4 Booking History for Both Roles

- Both Customer and Provider have a Booking History page.
- History lists terminal statuses only: Completed, Cancelled and Rejected.
- Bookings are sorted by most recent service appointment first and may be filtered by status.
- Previous booking details can be opened; where a chat exists, it remains read-only from history.
- Pending or Accepted bookings that have not closed remain in active booking pages, not History.

# 9. Chat and Notifications

## 9.1 Booking Chat

- A separate chat is associated with each booking and becomes available only after the booking reaches Accepted.
- Regular chat is not used for price negotiation or clarification; each has its own dedicated operation/interface.
- Chat messages are text-only; no images or attachments.
- Messages cannot be edited or deleted after sending.
- After Completed, Cancelled or Rejected, chat becomes read-only from Booking History. No new messages may be sent after closure.

## 9.2 Notifications

- Push Notifications only; no in-app notification center or in-app notification history.
- Push notifications are sent for important business events: new booking requests, price offers and responses, clarification requests and responses, appointment proposals and responses, acceptance/rejection/cancellation, and execution status changes. The Backend decides when to send and initiates delivery; the Flutter app only registers/updates its device token and receives notifications. FCM Admin/service-account credentials shall remain server-side and shall never be embedded in the app.
- No notification is sent for a new regular Booking Chat message.
- No deadline reminders or periodic reminders for other requests after one booking is accepted.
- No notification preferences inside the application; Android system settings control notification permission and enablement.

# 10. Reviews and Ratings

- A Customer may review a Provider only after Completed; one review per completed booking.
- The review form is shown after completion; the Customer may close it and return later from Booking History. There is no deadline for the first review submission.
- A review contains a 1-to-5-star rating and an optional text comment. No images or files.
- The Customer cannot edit or delete a review after publication.
- The Provider may add one text reply per review. The Provider cannot edit or delete the reply after publication.
- Provider cards show average rating and review count; Provider Details shows all published reviews and replies.
- No fraudulent-review reporting feature is included in the MVP.

# 11. Payments

The MVP contains no in-app payment or financial tracking functionality. There is no payment screen, no payment method specified in the application, no Paid/Unpaid state, no receipt confirmation and no transaction ledger. The final agreed price is retained only as part of the booking agreement record.

> **Scope boundary**
>
> Any actual payment or settlement between Customer and Provider takes place outside the system. The application does not execute, record or verify it.

# 12. Non-Functional Requirements

| **Area**                       | **MVP scope / Production target note**                                                                                                                         |
|--------------------------------|----------------------------…11176 tokens truncated….                                             | In Scope       |
| FR-PRICE-006       | The system shall retain price-offer history including sender, amount, timestamp and optional note.                                                                        | In Scope       |
| FR-PRICE-007       | Clarification shall not modify the Customer original price offer; any price change shall occur through a new negotiated offer.                                            | In Scope       |
| FR-PRICE-008       | The booking shall become Accepted only when both parties have agreed on the final price and the confirmed appointment.                                                    | In Scope       |

### Clarification Requests

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                                                                 | **MVP Status** |
|--------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-CLAR-001        | The Provider shall be able to request additional information from the Customer before the booking is Accepted; clarification requests may repeat during the pre-acceptance stage.                                                                                               | In Scope       |
| FR-CLAR-002        | Only one clarification request may be open for a booking at a time.                                                                                                                                                                                                             | In Scope       |
| FR-CLAR-003        | A clarification request and its Customer response shall contain text, images or both; at least one text item or one image is required.                                                                                                                                          | In Scope       |
| FR-CLAR-004        | Each Provider clarification request may contain up to 3 images. Each Customer response may contain up to 1 image in the MVP; Production retains the prior limit of up to 3 Customer-response images. Use JPG/JPEG/PNG/WEBP, a 5 MB per-image maximum and automatic compression. | In Scope       |
| FR-CLAR-005        | The Customer shall submit one response per clarification request. After the response, the current clarification closes and the booking status returns to Pending.                                                                                                               | In Scope       |
| FR-CLAR-006        | The Provider may submit another clarification request after the Customer responds. The regular Booking Chat shall not be used for clarification.                                                                                                                                | In Scope       |
| FR-CLAR-007        | No clarification response deadline, reminder or automatic Expired outcome shall apply.                                                                                                                                                                                          | In Scope       |

### Appointment Negotiation and Rescheduling

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                       | **MVP Status** |
|--------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-SCHED-001       | Before acceptance, the Customer Requested Appointment is not a guaranteed available slot. The Provider may accept it or propose an alternative; the Customer may respond or propose another time.                                     | In Scope       |
| FR-SCHED-002       | The booking shall remain Pending until both the final price and appointment are agreed.                                                                                                                                               | In Scope       |
| FR-SCHED-003       | After acceptance, either party may propose an alternative appointment while the booking has not reached On The Way.                                                                                                                   | In Scope       |
| FR-SCHED-004       | Post-acceptance rescheduling may repeat, but only one appointment proposal may await a response at a time.                                                                                                                            | In Scope       |
| FR-SCHED-005       | An alternative appointment shall be in the future and within the Provider’s defined working days/hours.                                                                                                                               | In Scope       |
| FR-SCHED-006       | The currently confirmed appointment shall remain valid while a proposal is pending or rejected. It shall change only when the other party accepts a proposal.                                                                         | In Scope       |
| FR-SCHED-007       | When a post-acceptance proposal is accepted, the confirmed appointment shall be updated, the booking shall remain Accepted and the proposal/change history shall be retained.                                                         | In Scope       |
| FR-SCHED-008       | A new appointment may be proposed even after the previous confirmed appointment time has passed, provided the booking remains Accepted and the Provider has not started travelling. No proposal deadline or automatic expiry applies. | In Scope       |

### Cancellation and Booking Status

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                                                                                                                                 | **MVP Status** |
|--------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-CAN-001         | The Customer may cancel a booking in Pending or Clarification, and either party may cancel an Accepted booking only before On The Way.                                                                                                                                                                                                          | In Scope       |
| FR-CAN-002         | Neither party may cancel a booking after On The Way or after service execution has started in In Progress. Completed, Rejected and Cancelled bookings cannot be cancelled again.                                                                                                                                                                | In Scope       |
| FR-CAN-003         | A Provider declining a pre-acceptance request shall use Rejected, not Cancelled.                                                                                                                                                                                                                                                                | In Scope       |
| FR-CAN-004         | Every cancellation shall require one reason from the unified list shared by both roles; additional free-text details are optional.                                                                                                                                                                                                              | In Scope       |
| FR-CAN-005         | The unified cancellation reasons are: No longer need the service; Found another Provider; Price is not suitable; Appointment is not suitable; Customer unable to receive Provider; Provider unable to attend or scheduling conflict; Service outside offered scope; Unable to complete the service; Emergency or personal circumstances; Other. | In Scope       |
| FR-CAN-006         | The system shall record cancellation actor, selected reason and timestamp. The other party shall not edit the recorded reason.                                                                                                                                                                                                                  | In Scope       |
| FR-CAN-007         | The supported main statuses are Pending, Clarification, Accepted, On The Way, In Progress, Completed, Rejected and Cancelled. Expired is not supported.                                                                                                                                                                                         | In Scope       |
| FR-CAN-008         | Clarification is a temporary status while waiting for the Customer response; after the response the booking returns to Pending. Repriced and Rescheduled are events/operations, not main statuses.                                                                                                                                              | In Scope       |
| FR-STATUS-001      | Only the Provider shall update execution statuses after acceptance. On The Way is optional and may be set whenever the Provider actually starts travelling, with no two-hour window.                                                                                                                                                            | In Scope       |
| FR-STATUS-002      | The Provider may move directly from Accepted to In Progress without using On The Way.                                                                                                                                                                                                                                                           | In Scope       |
| FR-STATUS-003      | Only the Provider shall declare Completed. A second Customer completion approval is not required.                                                                                                                                                                                                                                               | In Scope       |

### Booking Lists, Schedule and History

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                           | **MVP Status** |
|--------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-VIEW-001        | The Customer shall have one My Active Bookings page showing Pending, Clarification, Accepted, On The Way and In Progress bookings.                                                                                                        | In Scope       |
| FR-VIEW-002        | Customer active bookings shall be sorted by latest activity first, without status filtering. Cards shall show Provider, service category, status, appointment, current price labelled as proposed or agreed, and a short problem summary. | In Scope       |
| FR-VIEW-003        | The Provider shall have a separate Booking Requests page showing Pending and Clarification requests only.                                                                                                                                 | In Scope       |
| FR-VIEW-004        | Provider requests shall be sorted by latest activity first without filtering. Cards shall show Customer name, category, status, received date, problem summary, Customer initial offer and requested appointment.                         | In Scope       |
| FR-VIEW-005        | All Provider request actions shall be performed from the request details page. Upon acceptance, the booking shall leave Booking Requests and appear in the Provider schedule.                                                             | In Scope       |
| FR-VIEW-006        | The Provider schedule shall use monthly day widgets, not a traditional calendar. The current day shall be selected by default when the page first opens.                                                                                  | In Scope       |
| FR-VIEW-007        | The Provider shall be able to select a day to view that day’s Accepted, On The Way and In Progress bookings, and navigate to previous and future months.                                                                                  | In Scope       |
| FR-VIEW-008        | Opening a booking from the Provider schedule shall navigate to booking details; booking actions shall remain on the details page.                                                                                                         | In Scope       |
| FR-VIEW-009        | Both Customer and Provider shall have Booking History pages showing Completed, Cancelled and Rejected bookings only.                                                                                                                      | In Scope       |
| FR-VIEW-010        | Booking History shall sort by most recent service appointment first and support filtering by booking status.                                                                                                                              | In Scope       |
| FR-VIEW-011        | Both parties shall be able to open prior booking details from History; the associated chat, if present, shall be read-only.                                                                                                               | In Scope       |
| FR-VIEW-012        | Rebooking directly from a previous booking is not included; the Customer shall create a new booking through normal provider discovery.                                                                                                    | In Scope       |

### Booking Chat

| **Requirement ID** | **Requirement**                                                                                                                                              | **MVP Status** |
|--------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-CHAT-001        | The system shall create a separate chat associated with each booking and make it available only after Accepted.                                              | In Scope       |
| FR-CHAT-002        | Regular chat shall not be used for price negotiation or clarification, which use their dedicated booking operations.                                         | In Scope       |
| FR-CHAT-003        | Regular chat shall support text messages only; image and file attachments are not included.                                                                  | In Scope       |
| FR-CHAT-004        | Sent messages shall not be editable or deletable.                                                                                                            | In Scope       |
| FR-CHAT-005        | After Completed, Cancelled or Rejected, chat shall become read-only and remain accessible to both parties from Booking History; no new messages may be sent. | In Scope       |

### Notifications

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                                                                            | **MVP Status** |
|--------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-NOTIF-001       | The MVP shall provide Android Push Notifications only; no in-app notification center or notification history is provided.                                                                                                                                                                  | In Scope       |
| FR-NOTIF-002       | Push notifications shall cover new booking requests, price offers/counteroffers and their responses, clarification requests/responses, appointment proposals/responses, acceptance, rejection and cancellation.                                                                            | In Scope       |
| FR-NOTIF-003       | Push notifications shall be sent for relevant execution status changes.                                                                                                                                                                                                                    | In Scope       |
| FR-NOTIF-004       | The system shall not send Push Notifications for regular Booking Chat messages.                                                                                                                                                                                                            | In Scope       |
| FR-NOTIF-005       | No time-based deadline reminders or periodic reminders for other concurrent requests shall be sent.                                                                                                                                                                                        | In Scope       |
| FR-NOTIF-006       | The MVP shall not provide in-app notification preferences; users control notification permission through Android settings.                                                                                                                                                                 | In Scope       |
| FR-NOTIF-007       | The Flutter app shall register/update its device token and receive Push Notifications. The Backend shall decide when to send and initiate all business-event notifications using server-side credentials. FCM Admin/service-account credentials shall never be embedded in the mobile app. | In Scope       |

### Reviews and Ratings

| **Requirement ID** | **Requirement**                                                                                                                                                    | **MVP Status** |
|--------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-REV-001         | The Customer shall be eligible to review a Provider only after the booking reaches Completed.                                                                      | In Scope       |
| FR-REV-002         | Only one review shall be allowed per completed booking. The review form shall be presented after completion and may be reopened from Booking History if dismissed. | In Scope       |
| FR-REV-003         | The first review may be submitted at any time after completion; no review-submission deadline applies.                                                             | In Scope       |
| FR-REV-004         | A review shall contain a 1-to-5-star rating and an optional text comment; images and files are not supported.                                                      | In Scope       |
| FR-REV-005         | A published Customer review shall not be editable or deletable.                                                                                                    | In Scope       |
| FR-REV-006         | The Provider may publish one text reply per review; a published reply shall not be editable or deletable.                                                          | In Scope       |
| FR-REV-007         | Provider cards shall display average rating and review count; Provider Details shall display all published reviews and replies.                                    | In Scope       |
| FR-REV-008         | Fraudulent-review reporting is not included in the MVP.                                                                                                            | In Scope       |

### Payments and Offline Drafts

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                                                      | **MVP Status** |
|--------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------|
| FR-PAY-001         | The MVP shall not provide payment screens, payment-method selection, Paid/Unpaid status, payment confirmation, receipts, transaction records, payment processing or commission collection. The final agreed price is retained only as part of the booking agreement. | In Scope       |
| FR-OFF-001         | When offline, the application shall allow read-only viewing of previously cached browsing information and previously downloaded Customer/Provider bookings.                                                                                                          | In Scope       |
| FR-OFF-002         | The application may save unsent user input as local drafts. Offline drafts are not submitted bookings, quotes, replies or messages.                                                                                                                                  | In Scope       |
| FR-OFF-003         | When connectivity returns, cached data shall refresh automatically from the server.                                                                                                                                                                                  | In Scope       |
| FR-OFF-004         | Local drafts shall remain on the device until the user opens and submits them. The system shall not automatically send drafts or perform booking transactions when connectivity returns.                                                                             | In Scope       |
| FR-OFF-005         | The application shall show an Offline indicator and the time of the last successful synchronization; cached information may be stale.                                                                                                                                | In Scope       |

### Non-Functional Requirements

| **Requirement ID** | **Requirement**                                                                                                                                                                                                                                                                                             | **MVP Status**                             |
|--------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|--------------------------------------------|
| NFR-LOC-001        | The MVP interface shall support Arabic only and right-to-left (RTL) layout. English-language support is deferred.                                                                                                                                                                                           | In Scope                                   |
| NFR-COMP-001       | The application shall support Android smartphones running Android 10 (API Level 29) or later. iOS and tablets are outside scope.                                                                                                                                                                            | In Scope                                   |
| NFR-COMP-002       | The minimum guaranteed and performance-tested device baseline shall be smartphones with at least 3 GB RAM; this does not necessarily require blocking installation on lower-memory devices.                                                                                                                 | In Scope                                   |
| NFR-PERF-001       | Under normal connectivity and an agreed test workload, 95% of page/data display operations shall complete within 3 seconds.                                                                                                                                                                                 | In Scope                                   |
| NFR-PERF-002       | Under normal connectivity and an agreed test workload, 95% of booking, negotiation and chat operations shall complete within 2 seconds. Image-upload time and external-service latency are excluded.                                                                                                        | In Scope                                   |
| NFR-AVAIL-001      | No mandatory monthly availability percentage is imposed for the MVP. Core booking and transaction data shall nevertheless be recorded reliably.                                                                                                                                                             | In Scope                                   |
| NFR-REL-001        | The system shall reliably record bookings, offers, negotiation history, appointment changes, cancellation details, status changes and messages.                                                                                                                                                             | In Scope                                   |
| NFR-BAK-001        | For Production releases, at least one scheduled backup shall be created every 24 hours. This is not an MVP delivery or acceptance requirement.                                                                                                                                                              | Production target only (Deferred from MVP) |
| NFR-REC-001        | For Production releases, recovery targets shall be RPO no greater than 24 hours and RTO no greater than 24 hours. These targets are not MVP delivery or acceptance requirements.                                                                                                                            | Production target only (Deferred from MVP) |
| NFR-SEC-001        | The system shall protect account, booking, address, image and chat data. Data shall be transmitted over HTTPS/TLS, and passwords shall use secure password hashing.                                                                                                                                         | In Scope                                   |
| NFR-AUTHZ-001      | Role permissions shall be enforced in both Frontend and Backend. The Backend shall authorize every operation; the Frontend shall show only permitted screens and actions.                                                                                                                                   | In Scope                                   |
| NFR-PRIV-001       | Booking details, full service addresses, problem descriptions, images and booking chat shall be accessible only to the Customer and the Provider associated with that booking. Phone numbers shall remain private.                                                                                          | In Scope                                   |
| NFR-OFF-001        | Cached data shall be read-only offline. Drafts shall be stored locally and shall not be automatically submitted. Local storage protection and cache expiry shall be specified in Technical Design.                                                                                                          | In Scope                                   |
| NFR-ERR-001        | Validation errors shall be shown near the affected field with corrective guidance. Read operations shall retry automatically where appropriate; booking, negotiation, cancellation and status-change operations shall require manual retry.                                                                 | In Scope                                   |
| NFR-CONS-001       | The server shall be the authoritative source of booking state. Operations based on stale or invalid state shall be rejected and the latest booking data shall be shown to the user.                                                                                                                         | In Scope                                   |
| NFR-USE-001        | The application shall provide clear, simple flows for registration, discovery, booking, negotiation, tracking and provider management.                                                                                                                                                                      | In Scope                                   |
| NFR-MAINT-001      | The software shall be organized to support maintenance, updates, testing and future feature additions.                                                                                                                                                                                                      | In Scope                                   |
| NFR-SEC-002        | Privileged Firebase Admin/service-account credentials shall be stored only on the Backend and shall never be embedded in or distributed with the Flutter app. When Firebase Authentication is used, the Backend shall independently validate ID tokens on protected API requests and enforce authorization. | In Scope                                   |

---

## Source Word Header and Footer (Layout Metadata)

The original DOCX repeats the following header and footer on its pages. They are recorded once here because Markdown has no page layout or repeating page furniture.

- **Running header:** `HOME SERVICES MARKETPLACE | SRS v2.1`
- **Running footer:** `Home Services Marketplace | SRS v2.1 |`

