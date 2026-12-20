# BE-DISC-01 — Discovery defect fixes, 20 Dec 2026

**WBS ID:** BE-DISC-01 (Discovery and Provider Details APIs)
**Human Owner:** Amir
**Status recommended:** Implemented — Not Verified (live Firestore/backfill run not verified)
**Decisions:** Fahd (Team Leader), 20 Dec 2026 — name search matches any word
in the provider name; existing projections are refreshed by a one-time
backfill; TASK_REGISTER status is updated in the same PR.

## Defects fixed

1. **Provider details with a deleted account returned 503 instead of 404.**
   `DiscoveryService.get_provider_details` called `account.get("role")`
   without checking the `None` that `get_account` returns for a missing
   account document, so the `AttributeError` became a generic 503.
   Fix: treat a missing account as `DiscoveryNotFound` (404 NOT_FOUND).
   Regression test: `test_provider_details_with_deleted_account_return_not_found`.

2. **Name search only matched the start of the full name.**
   Searching the second word (for example "Mohamed" for "Ahmed Mohamed")
   never matched because `name_search_prefixes` generated prefixes of the
   full normalized name only. Fix: tokens now cover every prefix of the
   full name plus every prefix of each individual word, deduplicated, so a
   single-word query matches any word and a multi-word query still matches
   from the start of the full name. The OpenAPI `name` parameter description
   was updated to state this; no request/response shape changed.
   Regression tests: `test_name_search_prefixes_cover_every_word_and_full_name`,
   `test_search_matches_second_word_of_provider_name`.
   Existing projections keep their old tokens until refreshed, so a one-time
   backfill tool is included:
   `backend/tools/backfill_discovery_name_prefixes.py` (dry-run by default;
   `--apply` additionally requires `--confirm-project` matching
   `FIREBASE_PROJECT_ID`). It only rewrites `nameSearchPrefixes` from the
   stored `providerName` and skips entries with a blank name.
   Tests: `backend/tests/test_discovery_backfill.py` (dry-run writes
   nothing, apply refreshes only stale entries, second run is a no-op).
   **The backfill has not been run against any live project: Not Verified.**
   It must be run once after this change deploys, by Fahd/Amir with the
   project's own credentials; no production credentials were used here.

3. **Deleting the cursor document between pages broke pagination.**
   The search cursor stored only the document ID and the store re-fetched
   that document, failing with 422 `invalid_cursor` when it was gone.
   Fix: the signed cursor now also carries the last row's sort values
   (`hasReviews`/`averageRating` for rating sort, `startingPricePiastres`
   for price sort) and the store pages with `start_after([*sort_values,
   document_id])`, so deletion or filter exit of the cursor document no
   longer breaks paging, with no duplicates or skips.
   Regression tests: `test_cursor_page_survives_deleted_cursor_document`,
   `test_rating_cursor_page_survives_deleted_cursor_document`,
   `test_search_cursor_carries_sort_values_and_rejects_legacy_cursor`.
   Compatibility: cursors issued before this change have no sort values and
   are rejected once with 422 `invalid_cursor`; the client restarts from
   the first page. Acceptable pre-launch.

Each defect was proven first by a failing test (5 new tests failed on the
previous code); the initial fixes were squashed into commit `92b2e81` on the
PR branch.

## Review follow-up fixes (20 Dec 2026)

1. **Backfill concurrency & deletion safety (`backfill.py`):**
   `backfill_name_search_prefixes` now writes with
   `db.write_option(last_update_time=snapshot.update_time)` when available,
   preventing a concurrent rename from being overwritten with stale tokens.
   `FailedPrecondition` and `NotFound` are counted under `conflicts` instead
   of aborting the run. Regression test:
   `test_backfill_uses_precondition_and_records_conflicts_without_aborting`.
2. **Backfill CLI Emulator support (`tools/backfill_discovery_name_prefixes.py`):**
   When `FIRESTORE_EMULATOR_HOST` is set, the CLI now initializes Firebase
   Admin with `AnonymousCredentials` instead of failing with
   `DefaultCredentialsError`.
3. **Finite rating cursor validation (`firestore_store.py`):**
   `_valid_sort_values` now checks `math.isfinite(rating)` so `NaN`/`Infinity`
   rating cursor values are rejected as `invalid_cursor`. Regression test:
   `test_cursor_rejects_non_finite_rating_sort_value`.
4. **Expanded deleted-cursor and Emulator coverage:**
   Added `test_rating_cursor_page_survives_deleted_unreviewed_cursor_document`
   in `test_discovery_store.py` and
   `test_discovery_deleted_cursor_any_word_search_and_backfill_in_emulator`
   in `test_discovery_emulator.py`.

## Test evidence (agent-executed, 20 Dec 2026)

Initial PR run (local Python 3.12 venv, no Firestore Emulator, CI/CD excluded):

- Discovery tests (`test_discovery_api.py`, `test_discovery_store.py`,
  `test_discovery_cursor.py`, `test_discovery_backfill.py`): **17 passed**.
- Full backend suite (`python -m pytest -q` in `backend/`):
  **347 passed, 46 skipped** (skips are Emulator-gated suites requiring
  `FIRESTORE_EMULATOR_HOST`, including `test_discovery_emulator.py`).
- OpenAPI: regenerated with `backend/tools/build_openapi.py`; the only diff
  is the `name` parameter description. `test_openapi_contract.py` passed.

Review follow-up + Firestore Emulator run (local Python 3.11.16 venv +
`cloud-firestore-emulator-v1.22.0.jar` on `127.0.0.1:8080`, project
`alkhedma-test`, rules `firestore.rules`, CI/CD excluded):

- Discovery + OpenAPI unit tests (`test_discovery_api.py`,
  `test_discovery_store.py`, `test_discovery_cursor.py`,
  `test_discovery_backfill.py`, `test_openapi_contract.py`): **30 passed**.
- Backend suite (`python -m pytest -q --ignore=tests/test_media_api.py` in
  `backend/`): **342 passed, 47 skipped** (skips are Emulator-gated suites
  requiring `FIRESTORE_EMULATOR_HOST`; `test_media_api.py` ignored because
  Pillow/`PIL` is not installed in the local Python 3.11 venv).
- Firestore Emulator suite (`test_discovery_emulator.py`): **2 passed**
  (1.83s) — covers query combinations, rating/price sorts, unreviewed last,
  any-word search before/after backfill, dry-run/apply/re-run idempotency,
  `last_update_time` conflict & concurrent delete handling, and deleted-cursor
  pagination across price sort, reviewed rating sort, and unreviewed (`None`
  rating) rating sort.
- Backfill CLI smoke on Emulator (`tools/backfill_discovery_name_prefixes.py`
  against seeded `smoke-bf-1_gov-cairo`, then cleaned up):
  - Dry-run: `DRY RUN (nothing written): {'scanned': 1, 'stale': 1, 'updated': 0, 'skipped': 0, 'conflicts': 0}` (exit 0)
  - Apply (`--apply --confirm-project alkhedma-test`): `APPLY: {'scanned': 1, 'stale': 1, 'updated': 1, 'skipped': 0, 'conflicts': 0}` (exit 0)
  - Re-run dry-run: `DRY RUN (nothing written): {'scanned': 1, 'stale': 0, 'updated': 0, 'skipped': 0, 'conflicts': 0}` (exit 0)
  - Verified `'mohamed' in nameSearchPrefixes` (20 tokens) and `startingPricePiastres == 45000` unchanged.

## Not verified / limitations

- **Live Firestore (`fe-alkhedma`) and live backfill run: Not Verified /
  Blocked** in this environment — neither `GOOGLE_APPLICATION_CREDENTIALS`
  nor Application Default Credentials (`application_default_credentials.json`)
  are present on this machine. Run once after deploy against the real project
  (dry-run first, then `--apply --confirm-project fe-alkhedma`) by Fahd/Amir
  with project credentials.
- Other Emulator-gated backend suites (45 tests) were not re-run in this
  follow-up, and `tests/test_media_api.py` (10 tests) could not be collected
  in the local Python 3.11 venv because Pillow (`PIL`) is not installed.
- A corrupt card (whitespace-only provider name) can still fail a whole
  search page; its root cause is BE-ACCOUNT-01 name validation and it is
  intentionally out of scope for this fix set.
