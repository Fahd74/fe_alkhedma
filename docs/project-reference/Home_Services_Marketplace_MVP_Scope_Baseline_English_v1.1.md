# Home Services Marketplace

## MVP Scope Baseline

### PROJECT SCOPE REFERENCE

|     |
|-----|

| **Document ID** | HSM-MVP-SB-1.1                                                                                              |
|-----------------|-------------------------------------------------------------------------------------------------------------|
| **Version**     | 1.1                                                                                                         |
| **Date**        | 1 December 2026                                                                                             |
| **Status**      | Updated issue incorporating the latest Project Owner-approved scope changes; final document review pending. |

This updated baseline consolidates the Project Owner decisions through 1 December 2026, including the latest MVP image limits, Production-only backup/recovery targets, and fixed no-billing and server-side credential constraints. The Project Owner decision addendum approved on 16 December 2026, recorded in `docs/agent/OPEN_DECISIONS.md` (TECH-03), clarifies the Firebase sign-in abuse-protection scope in §3.2; final document review remains pending.

## Document Control

| **Field**              | **Value**                                                                                                   |
|------------------------|-------------------------------------------------------------------------------------------------------------|
| **Project**            | Home Services Marketplace                                                                                   |
| **Document**           | MVP Scope Baseline                                                                                          |
| **Document ID**        | HSM-MVP-SB-1.1                                                                                              |
| **Version**            | 1.1                                                                                                         |
| **Date**               | 1 December 2026                                                                                             |
| **Status**             | Updated issue incorporating the latest Project Owner-approved scope changes; final document review pending. |
| **Previous reference** | SRS v1.2 – 28 November 2026                                                                                 |
| **Platform scope**     | Android smartphone application – Customer and Service Provider                                              |

## Scope Status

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

15. Consolidated Business Rules

16. Technical Design Decisions Not Yet Settled

17. Baseline Change and Traceability

18. Appendices: Service Categories, Governorates and Booking Statuses

# 1. Executive Summary

The MVP delivers an end-to-end journey connecting a customer with a home-service provider: discover a provider, submit a booking request with an initial price offer and requested appointment, clarify and negotiate, agree on price and appointment, track service execution, and review the completed service.

| **Area**                  | **MVP decision**                                                                       |
|---------------------------|----------------------------------------------------------------------------------------|
| **Roles**                 | Customer and Service Provider only; one fixed role per account.                        |
| **Booking**               | One independent booking per provider; concurrent requests are allowed.                 |
| **Agreement**             | A booking becomes Accepted only after both parties agree on price and appointment.     |
| **Execution**             | Simple provider-driven status tracking.                                                |
| **Communication**         | Dedicated Clarification before acceptance and regular text chat only after acceptance. |
| **Notifications**         | Push notifications only, excluding regular chat-message notifications.                 |
| **Payments**              | No in-app payment or financial transaction tracking.                                   |
| **Language and platform** | Arabic only; Android only in the current release.                                      |

> **Decision precedence**
>
> This baseline consolidates Project Owner decisions through 1 December 2026 and is aligned with SRS v2.1. Where it conflicts with earlier Requirements Baseline or SRS v1.2 wording, this baseline is the controlling MVP scope reference. Unsettled technical design choices remain technical design items and are not treated as approved functional requirements.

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

Email/password sign-in is performed directly through the Firebase Authentication client SDK. Firebase-managed protections govern abuse throttling and any temporary rejection or retry guidance returned by the service. The MVP does not guarantee a fixed failed-attempt threshold, time window, progressive-delay sequence, or permanent-lockout policy. The client displays the Firebase Auth result and does not substitute a UI-only timer for service-side protection. App Check is not an MVP sign-in requirement.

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
- A Provider clarification request may contain up to 3 images. A Customer clarification response may contain up to 1 image in the MVP; Production retains the prior limit of up to 3 Customer-response images. The same formats and 5 MB per-image limit apply, and all images are automatically compressed before upload.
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
|--------------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Language and direction**     | Arabic only, with RTL support. English is deferred.                                                                                                            |
| **Platform**                   | Android 10 (API 29) or later; smartphones only; no iOS or tablets.                                                                                             |
| **Reference device baseline**  | At least 3 GB RAM for the guaranteed test/support baseline; not necessarily a technical installation block on lower-memory devices.                            |
| **Performance – display**      | 95% of page/data display operations within 3 seconds under normal connectivity and an agreed test workload.                                                    |
| **Performance – operations**   | 95% of booking, negotiation and chat operations within 2 seconds; image-upload time and external-service latency are excluded.                                 |
| **Availability**               | No mandatory monthly availability percentage for the MVP.                                                                                                      |
| **Reliability**                | Reliable recording of bookings, price/appointment changes, negotiation history and messages.                                                                   |
| **Backup**                     | Not required for MVP. Production target: at least one scheduled backup every 24 hours.                                                                         |
| **Recovery**                   | No MVP RPO/RTO target. Production targets: RPO no greater than 24 hours and RTO no greater than 24 hours.                                                      |
| **Security and authorization** | Validate permissions in both Backend and Frontend; expose only role-appropriate screens/actions.                                                               |
| **Booking privacy**            | Booking, address, image and chat data are accessible only to the Customer and Provider associated with that booking.                                           |
| **Data protection**            | HTTPS/TLS in transit; rely on at-rest encryption provided by the selected database/storage service. Passwords use secure password hashing.                     |
| **Offline**                    | Previously cached browsing data and previously downloaded user bookings may be viewed read-only; drafts may be saved locally.                                  |
| **Offline synchronization**    | When connectivity returns, cached data is refreshed automatically from the server. Drafts remain local and are not auto-sent; the user opens and submits them. |
| **Offline indicator**          | Show an Offline indicator and last successful synchronization time; cached data may be stale.                                                                  |
| **Validation errors**          | Clear field-level messages show what is invalid and how to correct it.                                                                                         |
| **Retries**                    | Automatic retry for read operations; manual retry for booking, negotiation, cancellation and status-change operations.                                         |
| **Data consistency**           | Server state is authoritative. Reject operations based on stale/invalid state and display the latest booking data.                                             |
| **Usability**                  | Clear and simple flows for request creation, negotiation, tracking and service management.                                                                     |
| **Maintainability**            | Organize the solution to support maintenance, updates and future feature additions.                                                                            |

Note: Local storage selection and encryption, email delivery, push delivery and performance testing are decided during technical design. Scheduled backup and RPO/RTO targets are not MVP requirements; the Production targets are retained separately and are not part of MVP delivery or acceptance. Data protection during normal account use remains mandatory even though account deletion is deferred.

# 13. Deferred and Excluded Scope

## 13.1 Deferred to a Future Release

| **Feature**                                        | **Future-release treatment**                                                                                                                                                                     |
|----------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Account deletion and data retention**            | Entirely deferred; no self-service deletion or manual deletion workflow is in project scope.                                                                                                     |
| **Rebooking**                                      | No shortcut to repeat the same service from a previous booking; Customer creates a new booking through the normal flow.                                                                          |
| **English language**                               | Arabic only in the MVP.                                                                                                                                                                          |
| **Progressive address disclosure**                 | Future version only: show governorate and city/area before acceptance, and reveal the full address after Accepted. In the MVP, full address is visible to the Provider when the request arrives. |
| **Multiple Provider services**                     | One service per Provider in the MVP; future expansion may be evaluated.                                                                                                                          |
| **Vacation exceptions and temporary intake pause** | No schedule exceptions or pause-booking feature; may be considered later.                                                                                                                        |

## 13.2 Excluded from the Current Release

- Admin role and dashboard for users, providers, categories and reports.
- Provider verification or approval before listing.
- Online payment gateways, wallets, payment collection or commissions.
- Maps, GPS, navigation and automatic precise-location detection.
- Favorites, coupons, advanced analytics and AI assistant.
- City/area, distance or precise-location provider filtering; governorate only.
- iOS and tablet applications.
- In-app notification center and regular chat-message push notifications.
- Editing/deleting reviews or Provider replies after publication; fraudulent-review reporting.
- Service-duration management and automatic booking-overlap prevention.
- Image/file attachments in regular chat.
- Automatic sending of drafts or execution of booking transactions while offline.

# 14. Consolidated Business Rules

| **ID**    | **Rule**                                                                                                                        |
|-----------|---------------------------------------------------------------------------------------------------------------------------------|
| **BR-01** | Each account has one fixed role: Customer or Service Provider.                                                                  |
| **BR-02** | Each Provider has exactly one active service in the MVP; service changes use an atomic replacement.                             |
| **BR-03** | Starting Price is mandatory, at least EGP 300, and is the floor for any offer/agreement on that booking.                        |
| **BR-04** | One booking per Provider; concurrent bookings are allowed and other requests are not auto-cancelled when one is accepted.       |
| **BR-05** | Customer sends the initial price offer with the booking; Accepted requires both price and appointment agreement.                |
| **BR-06** | Customer request fields are editable only before the Provider’s first response.                                                 |
| **BR-07** | Only one clarification may be open; one Customer response per clarification; status then returns to Pending.                    |
| **BR-08** | No time limits for booking response, clarification, negotiation or rescheduling; no Expired or time-based reminders.            |
| **BR-09** | Working hours do not guarantee availability; no service duration or automatic overlap prevention.                               |
| **BR-10** | Post-acceptance rescheduling is permitted until On The Way; current appointment remains in force until the new one is accepted. |
| **BR-11** | On The Way is optional and set by Provider only when travel actually starts, with no time window.                               |
| **BR-12** | No cancellation after On The Way; pre-acceptance Provider rejection uses Rejected.                                              |
| **BR-13** | Only Provider declares service completion.                                                                                      |
| **BR-14** | Regular chat is available after Accepted, text-only, immutable; read-only after closure.                                        |
| **BR-15** | Review is allowed only after Completed; one per booking; optional comment.                                                      |
| **BR-16** | No in-app payment processing or tracking; only the agreed price is stored.                                                      |
| **BR-17** | Booking data is accessible only to its authorized parties.                                                                      |
| **BR-18** | Offline browsing/cache is read-only; drafts stay local and require user confirmation to send.                                   |

# 15. Technical Design Decisions Not Yet Settled

These items do not change the approved functional scope, but require engineering decisions before or during implementation. Fixed constraints: the project must not require or enable a Firebase Blaze plan or attach a Firebase billing account; privileged Firebase Admin/service-account credentials must remain on the Backend and must never be bundled with the Flutter app.

1. Select the final Backend, Database and File Storage stack; Firebase was an initial direction and has not been approved as the final architecture.
2. Select an email/OTP delivery provider; define OTP length, expiry, resend limits and verification-attempt handling.
3. Select a Push Notification provider and define Android permission, failure and retry behavior.
4. Select secure local persistence for cached data and drafts; define cache freshness and refresh policy.
5. Define synchronization and stale-state handling, conflict resolution and operation validation before submission.
6. Define image compression algorithm, quality, dimensions, output format and storage behavior.
7. Define Production backup tooling, restoration tests and monitoring against the Production targets (at least one scheduled backup every 24 hours; RPO and RTO no greater than 24 hours). These are not MVP delivery or acceptance requirements.
8. Define the detailed authorization matrix and database/storage security rules, including server-side checks.
9. Define test workloads, devices and network conditions for performance verification.
10. Define ordinary operational data retention while accounts remain active; account-deletion and post-deletion retention policy are fully deferred.

11. Do not require Firebase Blaze or any Firebase billing account. If a selected Firebase service or feature requires Blaze, select an alternative or redesign within the no-billing constraint.

12. When Firebase Authentication is used, the Flutter client may authenticate through the Firebase client SDK and send its ID token with protected API requests; the Backend must independently validate the token and authorize the operation.

13. When Firebase Cloud Messaging is used, the Flutter client registers/updates its device token and receives notifications; only the Backend may initiate business-event Push Notifications using server-side credentials.

> **Functional decision status**
>
> The functional decisions identified during the MVP and behavior review have been settled. No feature-level decision from the final review list remains open. The items above are engineering/design decisions and do not reopen approved functional scope.

# 16. Key Changes from SRS v2.0

This updated baseline is aligned with SRS v2.1. The following changes summarize the latest Project Owner decisions incorporated into this issue:

| **Topic**                | **Current MVP scope**                                                                                                                                |
|--------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Sign-in**              | Email only; phone optional and not used for sign-in.                                                                                                 |
| **Default address**      | Mandatory during Customer registration.                                                                                                              |
| **Provider services**    | One service only per Provider.                                                                                                                       |
| **Booking images**       | Maximum 1 image for a booking request in the MVP; Production retains the prior maximum of 3 images. 5 MB per image and automatic compression remain. |
| **Initial price offer**  | Submitted by the Customer when creating the booking.                                                                                                 |
| **Deadlines**            | Remove 4-hour, 24-hour and 12-hour deadlines, automatic expiry and time-based reminders.                                                             |
| **Statuses**             | Remove Expired; Clarification is temporary; no main Repriced/Rescheduled statuses.                                                                   |
| **Cancellation**         | Permitted only under the revised rules and before On The Way.                                                                                        |
| **On The Way**           | Optional, with no two-hour activation window.                                                                                                        |
| **Chat**                 | After Accepted only; text only; no chat-message push.                                                                                                |
| **Notifications**        | Push only; no in-app center or reminders.                                                                                                            |
| **Reviews**              | No edit/delete after publication; one Provider reply, immutable.                                                                                     |
| **Account deletion**     | Entirely deferred.                                                                                                                                   |
| **Payments**             | No payment information or tracking in the application.                                                                                               |
| **Languages**            | Arabic only.                                                                                                                                         |
| **Offline**              | Cached data and local drafts; no automatic operation sending.                                                                                        |
| **Backup / Recovery**    | Not required for MVP. Production targets retained: daily backup, RPO 24h and RTO 24h.                                                                |
| **Rebooking**            | Deferred.                                                                                                                                            |
| **Provider schedule**    | Day widgets with month navigation, not a traditional calendar.                                                                                       |
| **Clarification images** | Provider request: up to 3 images. Customer response: up to 1 image in MVP; Production retains the prior limit of up to 3 images.                     |

# 17. Approval and Change Control

This document is the consolidated MVP scope baseline reflecting Project Owner decisions through 1 December 2026. Final document approval remains subject to Project Owner review. Any later scope change shall be logged with its reason and impact on schedule, team capacity, implementation and testing.

| **Field**                | **Value**                                                                                     |
|--------------------------|-----------------------------------------------------------------------------------------------|
| **Document preparation** | Update of MVP Scope Baseline v1.0 to incorporate the latest approved Project Owner decisions. |
| **Functional reference** | Project Owner decisions recorded through 1 December 2026.                                     |
| **Previous document**    | Home Services Marketplace SRS v2.0.                                                           |
| **Proposed status**      | Updated issue; final Project Owner document review pending.                                   |

# Appendix A: Fixed Service Categories

| **\#** | **Category**     |
|--------|------------------|
| **1**  | Plumbing         |
| **2**  | Electrical       |
| **3**  | Carpentry        |
| **4**  | Painting         |
| **5**  | Air Conditioning |
| **6**  | Appliance Repair |
| **7**  | Cleaning         |
| **8**  | Pest Control     |
| **9**  | Furniture Moving |
| **10** | Landscaping      |

# Appendix B: Fixed Governorate List

| **\#** | **Governorate** | **\#** | **Governorate** |
|--------|-----------------|--------|-----------------|
| **1**  | Cairo           | 15     | Beni Suef       |
| **2**  | Alexandria      | 16     | Fayoum          |
| **3**  | Port Said       | 17     | Minya           |
| **4**  | Suez            | 18     | Assiut          |
| **5**  | Damietta        | 19     | Sohag           |
| **6**  | Dakahlia        | 20     | Qena            |
| **7**  | Sharqia         | 21     | Luxor           |
| **8**  | Qalyubia        | 22     | Aswan           |
| **9**  | Kafr El-Sheikh  | 23     | Red Sea         |
| **10** | Gharbia         | 24     | New Valley      |
| **11** | Menoufia        | 25     | Matrouh         |
| **12** | Beheira         | 26     | North Sinai     |
| **13** | Ismailia        | 27     | South Sinai     |
| **14** | Giza            |        |                 |

# Appendix C: Booking Status Summary

| **Status**        | **Short meaning**                                       |
|-------------------|---------------------------------------------------------|
| **Pending**       | Request under review or negotiation.                    |
| **Clarification** | Waiting for Customer response; then returns to Pending. |
| **Accepted**      | Final agreement on price and appointment.               |
| **On The Way**    | Provider has started travelling; optional.              |
| **In Progress**   | Service execution has started.                          |
| **Completed**     | Provider declared service completion.                   |
| **Rejected**      | Final request rejection.                                |
| **Cancelled**     | Cancellation by an authorized party before On The Way.  |

> **Unused status**
>
> Expired is not part of the MVP and there are no automatic expiry transitions.

---

## Source Word Header and Footer (Layout Metadata)

The original DOCX repeats the following header and footer on its pages. They are recorded once here because Markdown has no page layout or repeating page furniture.

- **Running header:** `HOME SERVICES MARKETPLACE | MVP SCOPE BASELINE`
- **Running footer:** `Home Services Marketplace | MVP Scope Baseline | {PAGE}`

`{PAGE}` represents Word's dynamic PAGE field; its displayed value depends on pagination and is not fixed document content.

