# SH-DB-01 Follow-up Verification — 14 December 2026

## Local Firestore Emulator

- Emulator: Firestore Emulator JAR v1.22.0.
- Project: `alkhedma-test`.
- Endpoint: `127.0.0.1:8080`.
- Rules: repository `firestore.rules`, loaded at startup.
- Data: synthetic fixtures only.

The Emulator was started with `java -jar cloud-firestore-emulator-v1.22.0.jar --host 127.0.0.1 --port 8080 --rules firestore.rules --project_id alkhedma-test` (the cached JAR path and Java temp directory were environment-specific).

## Repeatable seed and query verification

| Command / check | Result |
|---|---|
| `pwsh -NoProfile -File backend/tools/seed_firestore_emulator.ps1` — first run | Exit 0; seeded 11 fixture documents. |
| Same seed command — second run against the same Emulator | Exit 0; seeded the same 11 deterministic document paths. |
| `pwsh -NoProfile -File backend/tools/test_firestore_queries.ps1` | Exit 0; passed Customer Active Bookings, Provider Booking Requests, Provider Schedule month filtering/order, and Booking History participant/status/order. |
| Unauthenticated REST read of a seeded Booking document | HTTP 403, confirming the configured Rules still deny anonymous access. |

The REST scripts now send the Firestore Emulator's built-in test-admin `Bearer owner` token. No real credential was added, and Firestore Rules were not weakened or changed. The emulator process was stopped after verification.

## Provider Management to Booking mapping

The current `FirestoreProviderManagementStore` and `FirestoreBookingRepository` agree on the stored shapes:

- `providerServices/{providerId}` stores `providerServiceId` and `providerAccountId` as the Provider account ID, plus `serviceCategoryId` and `startingPricePiastres`. The BE-BOOK-01 follow-up in [PR #36](https://github.com/Fahd74/fe_alkhedma/pull/36) adds checks for both identity fields before creating a request.
- `providerCoverages/{providerId}_{governorateId}` stores `providerAccountId` and `governorateId`; Booking queries those same fields for the requested service address.
- `providerWorkingSchedules/{providerId}` stores ISO weekday integers in `workingDays` and shared `{startTime, endTime}` maps in `workingPeriods`. Booking validates this stored shape; the Provider Management API adapter expands it to the per-day response representation.

This comparison was made against the merged BE-PROV-01 writer and the BE-BOOK-01 transaction code; it does not approve fields for MediaAsset or any unimplemented domain.

## Index evidence

The deployed-index comparison remains the read-only result recorded in [the 13 December verification](SH-DB-01-verification-2026-12-13.md): 12/12 compound indexes were `[READY]`, matching the 12 manifest entries, with no field overrides. No indexes were deployed or changed during this follow-up.

## Field catalogue and remaining acceptance

The implementation inventory now records the Firestore fields currently written for ProviderService, ProviderCoverage, ProviderWorkingSchedule, Booking creation, its initial PriceOffer, and its initial AppointmentProposal. The catalogue remains partial: clarification/status-history, Chat, Reviews, Media, Device Registration, and notification send-log schemas lack a complete implemented field inventory, and future Booking lifecycle tasks may add fields. The SH-DB-01 Owner review and acceptance remain pending.
