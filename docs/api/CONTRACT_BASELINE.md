# API Contract Baseline — SH-API-01

| Field | Value |
|---|---|
| WBS | SH-API-01 — Capability API contract freeze and OpenAPI baseline |
| Human Owner | Fahd |
| Contract version | 1.0.0 |
| Decision date | 08 December 2026 |
| Status | Implemented baseline; awaiting automated validation and human PR review |
**Machine-readable contract:** [openapi.json](openapi.json)

The contract covers the 49 HTTP operations in Architecture v1.0.1, Section 19.3, plus the participant-verified Booking party-display batch API required by Section 18.4. It records the approved direct-read paths separately. API transport expresses capability rules; it does not transfer domain ownership to the API layer.

## Shared wire decisions

- Base path: `/api/v1`. JSON property names use `camelCase`; timestamps are RFC 3339 date-times with UTC offsets; monetary values are integer piastres.
- Protected routes use `Authorization: Bearer <Firebase ID Token>`. Flask resolves the trusted account and role from the token and checks account state, ownership, participation, and current business eligibility. Client-supplied role or account IDs never establish authorization.
- Every response has `meta.requestId`. A caller may send `X-Request-ID`; otherwise Flask generates one. Success uses `data`, optionally `pagination`; errors use `error.code`, `error.message`, optional structured `error.details`.
- `PATCH` treats omitted fields as unchanged and permits `null` only for fields whose schema allows clearing. `PUT` replaces the complete representation.
- Protected resource lookups that are missing or inaccessible to the caller return 404 to avoid exposing resource existence. A known actor/role denial returns 403.
- Malformed JSON or malformed query syntax returns 400 `INVALID_REQUEST`; field and domain validation returns 422 `VALIDATION_ERROR`. Field errors map a JSON field path to one or more stable validation codes.

## Error catalogue

| HTTP | Code | Use |
|---:|---|---|
| 400 | `INVALID_REQUEST` | Malformed JSON, unsupported query encoding, or malformed cursor. |
| 401 | `UNAUTHENTICATED` | Missing, invalid, expired, or revoked Firebase ID Token on a protected route. |
| 403 | `FORBIDDEN` | Authenticated actor has the wrong role or is not allowed to perform the operation. |
| 404 | `NOT_FOUND` | Resource is absent or intentionally concealed from this actor. |
| 409 | `STATE_CONFLICT` | Current Booking/aggregate state does not permit the command. |
| 409 | `VERSION_CONFLICT` | Booking `expectedVersion` does not match; details include expected/current version when safe. |
| 409 | `IDEMPOTENCY_KEY_REUSED` | Same idempotency key was used with a different canonical payload. |
| 409 | `DUPLICATE_REVIEW` | A Review already exists for the completed Booking. |
| 422 | `VALIDATION_ERROR` | Field format, field bound, or domain input validation failed. |
| 429 | `RATE_LIMITED` | OTP, authentication, or endpoint rate limit; `Retry-After` is included when known. |
| 500 | `INTERNAL_ERROR` | Unexpected server failure; no stack or provider detail is returned. |
| 503 | `SERVICE_UNAVAILABLE` | Required dependency is temporarily unavailable. |

Invalid, expired, used, superseded, or wrong-purpose OTPs share a generic verification failure response so the API does not disclose challenge or account state. Password-reset and registration-OTP requests return the same accepted response regardless of account existence.

## Pagination decisions

- Cursor pagination is used for provider search, Booking active/history/schedule lists, offers, clarifications, appointment proposals, Chat messages, Reviews, and reference lists.
- Default page size is 20; maximum is 50. `cursor` is omitted for the first page. The returned cursor is opaque and must be round-tripped unchanged.
- The server cursor is bound to the filters and sort order for which it was issued. Invalid or mismatched cursors return 400 `INVALID_REQUEST`.
- Stable order: Discovery rating descending (providers without reviews last), or starting price ascending; Customer active bookings and Provider requests by latest activity descending; Provider calendar by confirmed appointment ascending; Booking history by most recent service appointment; offer/clarification/proposal histories and Reviews by creation time descending; Chat messages by creation time descending. A stable internal ID is the final tie-breaker. Fixed reference lists retain their canonical order.
- Firestore cursor fields and document IDs are not exposed as cursor contents.

## Mutation replay and versioning

- `Idempotency-Key` is required on account registration/password reset, Booking create/edit/reject/cancel/status commands, negotiation and clarification commands, appointment proposals, Chat sends, Review/reply publication, and Media upload-session/completion commands. It is not required on safe replacement PUTs, OTP issue/resend, or device activation/deactivation.
- Keys are UUIDs, retained for 24 hours. Same key plus the same canonical payload replays the original outcome; same key plus a different payload returns 409 `IDEMPOTENCY_KEY_REUSED`. Concurrent duplicates apply the business mutation once.
- Every Booking Aggregate mutation includes `expectedVersion` except initial Booking creation. A stale version returns 409 `VERSION_CONFLICT`; the client refreshes and asks the user to review. Chat and Review are separate aggregates and do not use Booking `expectedVersion`.

## Capability-specific decisions

- **Authentication:** Firebase SDK remains responsible for password sign-up/sign-in and token refresh; no sign-in HTTP route is added. Registration binds a newly created Firebase identity through its ID Token, then verifies the OTP and creates the single role profile. Customer registration requires a default address; Provider registration omits it. Password confirmation stays client-side. Reset requires email, OTP, and a new password; password minimum is 8 and the contract maximum is 256 characters.
- **Accounts:** `/accounts/me` owns shared profile fields; `/accounts/me/profile` owns role-specific fields. Provider bio and years-of-experience remain Accounts & Profiles data. Provider service, coverage, and schedule remain Provider Management data. Private phone and address data are excluded from provider discovery DTOs.
- **Provider Management:** one service is represented by category and starting price (minimum EGP 300 / 30,000 piastres); coverage is a unique list of 1–27 governorate IDs; schedule is replaced as a whole and contains ISO weekdays and non-overlapping local-time periods.
- **Discovery:** governorate is required; category and provider-name prefix are optional; only `rating` and `startingPrice` sorts are accepted. Filters combine with AND. City/area, distance, GPS, and maps filters are excluded. Card DTO omits bio, schedule, phone, and address; Details includes approved profile/service/coverage/schedule/rating fields.
- **Booking:** initial request contains provider/service IDs, description (1–1,000 characters), optional up-to-one media ID, initial offer (at least 30,000 piastres), and future appointment time. The service address may be omitted only when the server can snapshot the Customer's current default address. Rejection uses the contract reason codes `serviceUnavailable`, `outsideCoverage`, `outsideServiceScope`, `scheduleUnavailable`, or `other`; details are allowed only with `other`. Cancellation uses the ten reason codes derived from the SRS list and may include explanatory details.
- **Booking party-display batch:** accepts 1–50 unique Booking IDs, verifies participation in every Booking, returns only the counterpart's current display name and profile-picture reference in request order, and fails the entire batch when any Booking is unavailable to the caller. Arbitrary Account IDs are not accepted.
- **Negotiation / Clarification / Appointments:** offers are integer piastres and optional notes; appointment commands carry one future timestamp; clarification request allows up to three media IDs and Customer response up to one. Clarification requires text or at least one image. All Booking mutations carry `expectedVersion`.
- **Chat:** text-only, 1–1,000 characters; participant-only; writable after acceptance until closure; newest-first cursor results; no attachment or Chat push endpoint.
- **Reviews:** one immutable 1–5 rating per completed Booking, optional comment up to 1,000 characters, one optional immutable Provider reply up to 1,000 characters. Review writes use idempotency but not Booking `expectedVersion`.
- **Booking `hasReview` (INT-REV-01, decided 2026-12-20):** every Booking response carries the required boolean `hasReview`, true only when a Review already exists for that Booking (possible only after Completed; the Review document ID is the Booking ID). Single reads check it directly and list endpoints resolve a whole page with one batch read — never one read per Booking. Clients hide the Customer review entry when it is true, reload the Booking/history after returning from the review form, and treat a racing 409 `DUPLICATE_REVIEW` as already-rated. Mutation responses (including idempotency replays of the stored response) report the value as of that outcome, so clients reload after mutations.
- **Media:** supported purposes are `providerProfilePicture`, `customerProfilePicture`, `bookingRequest`, `bookingClarificationRequest`, and `bookingClarificationResponse`; the two profile-picture purposes require the matching trusted Provider or Customer role. Supported types are JPEG, PNG, and WEBP; declared size is 1–5,242,880 bytes. Clarification upload sessions require `bookingId`; it is omitted for Booking requests and profile pictures. Completion repeats the session purpose. Supabase upload URLs use the provider-native two-hour lifetime; signed download URLs use the approved 600-second TTL. Both return `expiresAt`. A same-key upload-session replay returns the original result and expiry; if that URL has expired, request a new session with a new `Idempotency-Key`. Inaccessible or unavailable download assets return the same 404 to avoid exposing asset existence. Backend verifies stored image bytes/metadata and authorizes exact asset use. An asset cannot be physically deleted while a consuming document still references it.
- **Device registration:** a device ID is path-scoped and its token can be registered/refreshed or deactivated. Token content is write-only and never returned in a response.

## Approval and remaining verification

The human Owner asked for the API choices to be finalized and authorized implementation on 08 December 2026. This record and OpenAPI are the resulting Owner-directed baseline. The Agent does not accept the task. Validate the OpenAPI document, run contract tests, and leave cross-module/security review to the human reviewer before reporting the API Capability Gate as passed.
