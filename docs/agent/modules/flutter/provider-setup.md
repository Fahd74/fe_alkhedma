# Flutter Feature Context — Provider Setup

**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Status:** Derived implementation context; core Provider rules are approved. Exact DTOs, some profile API allocation, field-level persistence and live media/storage verification remain open.  
**Canonical sources:** SRS v2.1 Sections 2–5 and Appendix E; Architecture v1.0.1 EN Sections 5, 8–12, 18–19 and 21; Task Board v1.2; Backend Provider Management and Accounts & Profiles contexts; cross-cutting API, Firebase/Security, Media, Design System and Offline contexts.

> Provider Setup is a Flutter feature spanning more than one Backend owner. It must not create a competing Provider Domain or move ProviderProfile ownership away from Accounts & Profiles.

## 1. Purpose and ownership boundary

This feature implements the Service Provider's profile/setup and management screens for the MVP:

- Shared account identity/profile information displayed and edited within the approved account rules.
- Provider Bio and Years of Experience fields.
- Exactly one active Provider service and its Starting Price.
- Governorate coverage.
- Recurring weekly working schedule.
- Setup completion and subsequent edits.

The relevant Backend ownership remains split:

| Data / capability | Authoritative owner |
|---|---|
| Shared name, profile picture and basic account data | UserAccount / Accounts & Profiles |
| Optional Bio and Years of Experience | ProviderProfile / Accounts & Profiles |
| One active ProviderService, service category and Starting Price | Provider Management |
| ProviderCoverage and Governorate relations | Provider Management |
| ProviderWorkingSchedule and WorkingPeriod | Provider Management |
| Physical profile-image lifecycle | Shared Media |
| Provider listing/search projection | Discovery, read-only |
| Booking-time service/price/schedule snapshots and appointment validation | Booking |

The Flutter feature may coordinate these screens but must not treat them as a single Backend Domain or implement business rules locally as authoritative.

## 2. Approved Provider profile and setup behavior

### 2.1 Account and profile

- A Provider account has exactly one fixed Service Provider role and one matching ProviderProfile.
- Shared identity/basic data, including name and profile picture, belongs to UserAccount.
- Optional Bio and Years of Experience belong to ProviderProfile.
- Years of Experience is self-declared and is not verified.
- Editable profile details may be changed at any time, except the registered email, which is fixed.
- A profile picture supports basic upload/replacement only; no advanced editing tools.
- No Provider verification/approval workflow or verification badge exists in MVP.

The distinction between Accounts & Profiles and Provider Management is a Domain boundary, not a reason to duplicate profile state.

### 2.2 One service only

- Each Provider has exactly one active service listing in MVP.
- The service category is selected from the fixed ten-category catalogue.
- Starting Price is required and must be at least **EGP 300**.
- Starting Price is the minimum permitted initial/follow-up offer and final agreement for Bookings using the captured service snapshot.
- The Provider cannot delete the sole service and leave their profile without a valid service.
- A category/service change is one atomic Edit/Replace operation. The UI must not expose a delete-then-create path that permits zero or two active services.
- Service/price edits affect future Discovery and new Booking requests only. They must not rewrite existing Booking snapshots.

Do not introduce multiple services, service add-ons, structured price breakdowns, discounts, dynamic service price packages or service deletion that leaves an empty Provider profile.

### 2.3 Coverage

- Provider selects one or more Governorates from the fixed list of 27 Egyptian Governorates.
- At least one Governorate must always remain selected.
- Coverage may be edited at any time.
- No city/area-level coverage, distance coverage, GPS coverage or service radius is included.
- Coverage changes apply prospectively to Discovery/new Booking eligibility. They do not rewrite existing Booking snapshots.

### 2.4 Weekly working schedule

- The schedule is recurring weekly.
- Provider selects one or more working days.
- The same selected working-period collection applies to every selected working day.
- Multiple periods are allowed, for example a morning and evening period.
- Each period has minute precision, starts before it ends, does not overlap another period, and does not cross midnight.
- Schedule can be edited at any time.
- No vacation exceptions, date-specific holidays, special-day schedules or temporary booking pause exists in MVP.
- Customer-selected times are requests within working periods, not guaranteed availability. The schedule does not automatically prevent overlapping bookings.

A Provider requires a valid service, at least one Governorate and at least one valid working day/period before becoming discoverable.

## 3. Setup and edit experience

Follow the approved Figma screens and Design System. Do not add a redesign or extra setup feature.

The UI should make the following setup progress understandable:

1. Shared identity/profile information.
2. Provider profile details (optional Bio and Years of Experience).
3. One active service and required Starting Price.
4. One or more covered Governorates.
5. At least one working day and one valid working period.

The UI may guide the Provider through these sections, but the authoritative completeness/discoverability decision belongs to the Backend. Do not show a Provider as discoverable based only on local form completion.

For existing Providers, support edits to service, coverage, schedule and permitted profile details. Make it clear that changes apply prospectively and do not silently alter existing Bookings, service snapshots, agreed prices or confirmed appointments.

### Validation feedback

Show field-level or section-level feedback for, at minimum:

- Missing service category or invalid category reference.
- Missing Starting Price or value below EGP 300.
- Attempt to remove the only active service.
- No Governorate selected or attempt to remove the final one.
- No working day or no valid working period.
- Invalid time format, start not before end, overlapping periods or period crossing midnight.
- Backend/API validation, authorization and network errors.
- Save in progress, server-confirmed success and recoverable failure.

Client validation improves usability. Flask remains authoritative and repeats all business validation.

## 4. API and data boundaries

### 4.1 Initial endpoint inventory

Architecture v1.0.1 Section 19.3 records these initial Provider Management paths under /api/v1:

| Method | Path | Purpose |
|---|---|---|
| GET | /provider-services/me | Read current Provider service. |
| PUT | /provider-services/me | Create/replace the Provider service representation. |
| GET | /provider-coverage/me | Read covered Governorates. |
| PUT | /provider-coverage/me | Replace covered Governorates. |
| GET | /provider-schedule/me | Read the recurring schedule. |
| PUT | /provider-schedule/me | Create/replace the recurring schedule. |

Accounts & Profiles also has the initial shared profile routes:

- GET/PATCH /accounts/me for shared account fields.
- GET/PATCH /accounts/me/profile for role-specific profile data.

These are initial inventory routes, not final frozen request/response DTOs. Field names, exact update semantics, validation error mapping, null/omission behavior and concurrency details must follow SH-API-01 and the Backend module contracts.

### 4.2 Shared reference data

- Use the single canonical, versioned JSON source for the fixed ten Service Categories and 27 Governorates.
- Flutter and Flask must not maintain divergent independently edited lists.
- Do not build user/admin CRUD for the static catalogue.
- Display Arabic labels using the approved localization/reference-data mapping; preserve canonical IDs in requests.

### 4.3 Write path

- All business-changing writes go through Flask.
- Flutter must not directly write ProviderService, ProviderCoverage, ProviderWorkingSchedule or ProviderProfile business fields to Firestore.
- Backend authenticates the Firebase ID Token, resolves the trusted UserAccount role and checks that the caller owns the Provider record.
- Direct Flutter Firestore access is limited to the approved read/listener allowlist and only after the Security Rules Emulator Gate.
- Do not trust Provider IDs, roles, reference IDs, price floors or schedule validity merely because they came from a client form.

### 4.4 ProviderProfile API allocation caveat

Architecture assigns ProviderProfile (Bio and Years of Experience) to Accounts & Profiles. Task Board v1.2 lists ProviderProfile update API work under BE-PROV-01 while BE-ACCOUNT-01 also covers permitted role-profile updates. The Backend Provider Management context explicitly records this coordination issue.

Keep the Domain ownership with Accounts & Profiles. Before implementing overlapping write paths, reconcile endpoint/use-case allocation and acceptance evidence between BE-PROV-01 and BE-ACCOUNT-01 with the Technical Lead/Project Owner. Do not create two sources of truth or duplicated ProviderProfile records.

## 5. Media and privacy

- Profile name and picture are exposed only to relevant users according to the approved role/Booking access rules.
- Do not display Provider phone number or personal address in Provider Details or Discovery.
- Profile picture uses Shared Media; do not create a separate public-storage shortcut.
- Source image constraints: JPG/JPEG/PNG/WEBP, maximum 5 MB before compression; automatic compression is required.
- Flutter performs the approved compression handoff; Backend validates stored object metadata and controls authorized signed access.
- Supabase Storage Free is the selected direction/candidate, but live free-tier, privacy, bucket/path and signed URL behavior remain subject to PoC.
- Do not hard-code compression dimensions/quality, storage path, URL TTL or cleanup schedule when those details are not frozen by the Shared Media contract.
- Do not place media provider secrets or service-account credentials in Flutter.

## 6. Discovery and Booking integration

### Discovery

Provider service, price, identity display fields, coverage and valid setup readiness feed the read-only Discovery projection. Provider Management owns its source data; Discovery owns projection/query behavior. Changes to source records must not be implemented as Flutter-side direct projection writes.

A Provider with missing required setup data must remain undiscoverable until valid service, coverage and schedule prerequisites are met. See the Discovery context for the card fields and search behavior.

### Booking

Booking revalidates current Provider service, coverage, Starting Price, and schedule when a new Booking or appointment proposal is created. The Booking Domain captures the relevant immutable service/price/schedule context.

- Changing Provider service/price later does not change an existing Booking's captured Starting Price floor.
- Changing schedule later does not rewrite an already confirmed appointment.
- Provider Setup must not attempt to update or repair existing Booking snapshots.

## 7. Flutter architecture and Offline behavior

Use the conventions from SH-FL-01:

- Bloc/Cubit for setup and edit state.
- Feature repositories/Use Cases for API calls.
- Shared API client, token interceptor, typed errors and request mapping.
- Shared Design System and Arabic RTL components.
- Separate local form state from server-confirmed Provider data.

The general Offline contract applies:

- Provider data cached as a read model remains read-only and account-scoped.
- Provider details/cache TTL is 30 minutes.
- An unsent profile/service/coverage/schedule form may be stored as a local Draft only under the shared Draft policy; it is not a completed server update.
- Mutations require connectivity and explicit user submission to Flask.
- Do not auto-submit drafts on reconnection or use Last Write Wins.
- Failed/uncertain submissions retain the draft until explicit reconciliation.
- Enforce owner_uid isolation. Logout retain-vs-clear of encrypted disk cache/drafts remains an open Project Owner decision; do not choose destructive cleanup or assume indefinite retention.

## 8. Testing requirements

### Unit/repository tests

- Static category and Governorate mapping uses canonical IDs and expected labels.
- Request/response mapping for profile, service, coverage and schedule.
- Validation boundaries, including EGP 300 minimum, at-least-one coverage, one service and WorkingPeriod constraints.
- API success, validation error, authorization denial, network failure and uncertain save outcome.

### Bloc/Cubit/widget tests

- First-time setup and existing-profile edit states.
- Required setup completeness and server-confirmed discoverability status.
- Atomic service replacement interaction; no delete-only intermediate success.
- Coverage add/remove with final-selection protection.
- Weekly days and shared periods, including multiple periods and invalid overlap/overnight times.
- Loading, populated, empty, validation, API failure, retry and success states.
- Arabic RTL, text wrapping, accessible labels and Figma visual review.

### Integration tests

- Provider setup succeeds only when service, one or more Governorates and a valid weekly schedule exist.
- Incomplete/invalid setup remains undiscoverable.
- Profile picture handoff follows the Shared Media flow and private authorization.
- Editing Provider service/Starting Price, coverage or working schedule does not rewrite existing Booking snapshots or confirmed appointments.
- Customer role and other Provider cannot mutate the signed-in Provider's resources.
- Rules/Emulator tests and protected-read gate are satisfied before direct Firestore read integration.

## 9. Related WBS and gates

Relevant existing Task Board v1.2 items — re-check current Owner, dependencies, acceptance criteria and status before work:

- SH-FL-01 — Flutter application foundation.
- SH-API-02 — Flutter API client and integration layer.
- SH-DS-01 — Design System implementation from completed Figma.
- SH-API-01 — API contract freeze.
- SH-DB-01 / SH-SEC-01 — database fixtures and Firestore security gate.
- BE-ACCOUNT-01 — UserAccount and role-specific profile APIs.
- BE-PROV-01 — Provider service, coverage, schedule and listed ProviderProfile API work.
- FL-PROV-01 — Flutter Provider setup/profile/service/coverage/schedule screens.
- BE-MEDIA-01 / FL-MEDIA-01 — shared media backend and Flutter integration.
- BE-DISC-01 — Discovery API/read model consuming Provider Management data.
- INT-PROV-01 — Provider setup and listing integration.
- TEST-SEC-01 / TEST-REG-01 — security and Android regression evidence.

Do not duplicate WBS Owners or status here. Coordinate the ProviderProfile task-boundary issue rather than inventing a new WBS.

## 10. Open items and status caveats

- Final endpoint DTOs, validation and error contracts must be frozen per capability.
- ProviderProfile write allocation between BE-ACCOUNT-01 and BE-PROV-01 must be reconciled without changing Domain ownership.
- Exact Firestore field definitions, indexes and query/rules compatibility require SH-DB-01/SH-SEC-01 evidence.
- Shared Media defaults are recorded in `OPEN_DECISIONS.md` EXT-01: 1600 px / quality 80 compression and a 600-second download URL. Flutter compression behavior and live bucket/free-tier/privacy verification remain Not Verified.
- Any visual behavior beyond supplied Figma and approved Design System is out of scope unless approved as a change.

Do not claim Provider Setup complete from UI generation or mocked requests alone. Require the assigned WBS's acceptance evidence and the relevant Backend, Media, security and integration gates.

## 11. Change traceability

- **SRS v2.1:** Sections 2–5 and Appendix E FR-SVC-001–FR-SVC-010, FR-PROF-006 and related profile/media requirements.
- **Architecture v1.0.1 EN:** Sections 5, 7–10, 12, 18.2–18.8, 19 and 21.
- **Task Board v1.2:** SH-FL-01, SH-API-01, SH-API-02, SH-DS-01, SH-DB-01, SH-SEC-01, BE-ACCOUNT-01, BE-PROV-01, FL-PROV-01, BE-MEDIA-01, FL-MEDIA-01, BE-DISC-01, INT-PROV-01, TEST-SEC-01 and TEST-REG-01.
- **Related contexts:** Backend Provider Management; Backend Accounts & Profiles; Backend Discovery; Backend Shared Media; cross-cutting API Client & Contracts; Firebase & Security; Media & Storage; Offline & Sync; Design System & Localization.
