# SH-DB-01 Firestore Field Catalogue

**Status:** Partial implementation inventory; not the final approved Firestore schema.
**Authoritative design:** System Architecture v1.0.1, Sections 18.2–18.8.
**Purpose:** Record fields currently written by repository code or present in the Firestore query fixtures, and make remaining schema work visible without inventing fields.

## Implemented document fields

Types below describe values written by the current Backend implementation or seed fixture. Firestore `datetime` values are stored as UTC Timestamps. Optional fields are omitted unless the source explicitly writes them.

| Document path | Fields evidenced in code/fixture | Evidence and limits |
|---|---|---|
| `userAccounts/{accountId}` | `accountId` string; `firebaseUid` string; `email` string; `fullName` string; `role` string; `status` string; `createdAt` Timestamp; `updatedAt` Timestamp; optional `phoneNumber` string | Written by `FirestoreRegistrationStore`. The role/status allowed values and the full field constraints still need the capability-owner contract review. |
| `firebaseUidMappings/{firebaseUid}` | `accountId` string; `createdAt` Timestamp | Written atomically with account and role-profile creation. |
| `customerProfiles/{accountId}` | `defaultAddress` map | Written for Customer registration. The accepted API/SRS address fields are `governorateId`, `cityArea`, `street`, `buildingNumber`, optional `floorApartment`, and optional `landmark`; the exact persisted map/null behavior needs final field-catalogue review. |
| `providerProfiles/{accountId}` | No profile fields are currently written by the registration store | The currently empty map is not evidence of a complete ProviderProfile schema. |
| `otpChallenges/{opaqueKey}` | `challengeId` string; `purpose` string; `codeDigest` string; `issuedAt` Timestamp; `expiresAt` Timestamp; `attempts` integer; `state` string; optional `consumedAt` Timestamp, `actionId` string, `actionPayloadHash` string, `processingAt` Timestamp | Written by `FirestoreOtpChallengeStore`. The implementation also changes `state` to `invalidated` or `expired`; collection lifecycle/retention remains technical authentication design. No raw email or OTP is stored. |
| `otpSendLimits/{opaqueKey}` | `sentAt` array of Timestamps; `updatedAt` Timestamp | Written by `FirestoreOtpChallengeStore`; values are rolling send-limit timestamps. |
| `idempotencyRecords/{opaqueKey}` | `scope` string; `payloadHash` string; `state` string; `createdAt` Timestamp; `expiresAt` Timestamp; optional `response` map; optional `completedAt` Timestamp | Written by `FirestoreIdempotencyStore`. The opaque ID is HMAC-derived; record field-level size/validation constraints remain to be reviewed against the API baseline. |
| `providerDiscoveryEntries/{providerId}_{governorateId}` | Fixture fields: `providerId`, `governorateId`, `serviceCategoryId`, `providerName`, `nameSearchPrefixes`, `startingPricePiastres`, `averageRating`, `reviewCount`, `hasReviews` | These are synthetic query-fixture values, not a complete persisted projection. Architecture §18.4 also lists `profilePictureMediaAssetId` and `updatedAt`; the projection writer/schema is not implemented in this repository snapshot. |
| `providerServices/{providerId}` | `providerServiceId` string; `providerAccountId` string; `serviceCategoryId` string; `startingPricePiastres` integer; `createdAt` Timestamp; `updatedAt` Timestamp | Written by `FirestoreProviderManagementStore`; document ID and both identity fields use the Provider account ID. The `serviceCategoryId` and starting price are validated against the current API implementation. This row inventories current writes, not every future Provider Management field constraint. |
| `providerCoverages/{providerId}_{governorateId}` | `providerAccountId` string; `governorateId` string; `createdAt` Timestamp; `updatedAt` Timestamp | Written by `FirestoreProviderManagementStore`; the document ID is the deterministic Provider/Governorate pair. |
| `providerWorkingSchedules/{providerId}` | `providerAccountId` string; `workingDays` array of ISO weekday integers 1–7; `workingPeriods` array of maps containing `startTime` and `endTime` strings; `createdAt` Timestamp; `updatedAt` Timestamp | Written by `FirestoreProviderManagementStore`. The same periods array applies to each selected weekday. The API representation expands the stored shape to per-day `weekday`/`periods` objects. |
| `bookings/{bookingId}` | `bookingId` string; `customerAccountId` string; `providerAccountId` string; `participantAccountIds` array of strings; `providerServiceId` string; `problemDescription` string; `mediaAssetIds` array of strings; `serviceAddress` map; `providerServiceSnapshot` map; `status` string; `version` integer; `startingPricePiastres` integer; `requestedAppointmentAt` Timestamp; `serviceAppointmentAt` Timestamp; `createdAt`, `updatedAt`, and `latestActivityAt` Timestamps | Written by Booking creation. Initial status is `Pending`, version is `1`, and `providerServiceId` equals `providerId` under the one-service-per-Provider contract. `mediaAssetIds` is empty for current media-less requests; non-empty attachments are blocked while the Media validator is unavailable. The address map stores `governorateId`, `cityArea`, `street`, `buildingNumber`, and optional `floorApartment`/`landmark`. The service snapshot stores `providerServiceId`, `providerAccountId`, `serviceCategoryId`, `startingPriceSnapshot`, and `serviceCategoryDisplayName`. This records the creation write only; later Booking tasks may add lifecycle fields. |
| `bookings/{bookingId}/priceOffers/{offerId}` | `senderAccountId` string; `amountPiastres` integer; `status` string; `createdAt` Timestamp; optional `note` string | Booking creation writes the initial Pending offer. Later negotiation behavior belongs to BE-BOOK-02 and may extend the current implementation inventory. |
| `bookings/{bookingId}/appointmentProposals/{proposalId}` | `proposedByAccountId` string; `requestedAppointmentAt` Timestamp; `status` string; `createdAt` Timestamp | Booking creation writes the initial Pending proposal. Later proposal actions belong to BE-BOOK-02 and may extend the current implementation inventory. |

## Schema still requiring owner-level closure

Architecture §18.8 requires exact field definitions, types, required/optional/null behavior, validation limits, allowed enum values, and timestamps for every document. The rows above are implementation-backed field inventories and still need the registered SH-DB-01 Owner's review; they do not represent approval of all constraints or lifecycle fields. The following logical paths do not have an implemented, complete field catalogue in this repository snapshot:

- Booking children: `clarificationRequests` and `statusHistory`.
- Chat: `bookingChats` and `bookingChats/{bookingId}/messages`.
- Reviews: `reviews` and `providerRatingSummaries`.
- Media and device registration: `mediaAssets` and `deviceRegistrations`.
- Notification send-log storage: the physical collection path is explicitly still to be confirmed.

Do not treat this inventory as approval to add undocumented fields or expand a writer. For paths without an implemented shape, the owning Backend capability must agree on its document schema and API contract before a writer is added. The registered `SH-DB-01` Owner must review and accept the completed catalogue.

## Canonical static reference data

`shared/reference_data/catalogue.v1.json` is the single versioned source for the ten SRS service categories and 27 governorates. Flutter includes this file as an asset and loads it through `ReferenceCatalogue`; Flask validates and loads the same file during app creation into `app.extensions["reference_catalogue"]`. Neither consumer maintains a duplicate list. The existing Firestore query fixture uses IDs from this source.

## Remaining SH-DB-01 evidence

- Repeat-seed evidence is recorded in the [14 Dec follow-up](../evidence/database/SH-DB-01-followup-2026-12-14.md); deployed-index comparison evidence remains in the [13 Dec verification](../evidence/database/SH-DB-01-verification-2026-12-13.md).
- The field catalogue remains partial for the logical document paths listed above. Complete those rows only after the owning capability contracts close; do not invent fields or constraints.
- Obtain the registered `SH-DB-01` Owner's review and acceptance after the remaining schema decisions are resolved.
