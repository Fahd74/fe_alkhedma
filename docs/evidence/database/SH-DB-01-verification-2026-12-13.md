# SH-DB-01 Verification Evidence — 13 December 2026

## Environment

- Firestore Emulator project: `alkhedma-test`
- Firestore Emulator endpoint: `127.0.0.1:8080`
- Fixtures: synthetic Customer, Provider, Discovery and Booking documents from `backend/tests/fixtures/firestore/seed.json`
- Deployed-index inspection: Firebase CLI `15.39.0`, project `alkhedma-test`

## Seed repeatability and query checks

| Command | Result |
|---|---|
| `pwsh -File .\backend\tools\seed_firestore_emulator.ps1` — first run | Exit 0; seeded 11 fixture documents. |
| `pwsh -File .\backend\tools\seed_firestore_emulator.ps1` — second run against the same Emulator | Exit 0; seeded the same 11 deterministic document paths. |
| `pwsh -File .\backend\tools\test_firestore_queries.ps1` | Exit 0; passed Customer Active Bookings, Provider Booking Requests, Provider Schedule month filtering/order, and Booking History participant/status/order. |

The seed uses PATCH against deterministic document paths. Both runs completed, and the query assertions returned the expected fixture IDs after the repeat. The Emulator was stopped after verification.

## Deployed composite-index comparison

Command:

```powershell
corepack pnpm dlx firebase-tools@15.39.0 firestore:indexes --project alkhedma-test --pretty
```

Result: exit 0; 12 compound indexes reported `[READY]`; no field overrides. The deployed collection groups and field/direction sequences match the 12 entries in `firestore.indexes.json`: four Booking query indexes and eight Discovery filter/sort combinations. Firestore's CLI output omits the implicit document-name (`__name__`) tie-breaker that the manifest writes explicitly.

This command only read deployed index state; it did not deploy or change indexes.

## Remaining acceptance

- Architecture §18.8's complete field catalogue remains open for logical paths without an approved implementation schema; see [SH-DB-01 field catalogue](../../database/SH-DB-01-field-catalogue.md).
- Human Owner review and acceptance remain required. These verification results do not mark `SH-DB-01` accepted or close the Firestore Security Gate.
