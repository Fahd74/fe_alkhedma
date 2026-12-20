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
previous code), then fixed in its own commit.

## Test evidence (agent-executed, 20 Dec 2026)

Environment: local Python 3.12 venv, no Firestore Emulator, CI/CD excluded.

- Discovery tests (`test_discovery_api.py`, `test_discovery_store.py`,
  `test_discovery_cursor.py`, `test_discovery_backfill.py`): **17 passed**.
- Full backend suite (`python -m pytest -q` in `backend/`):
  **347 passed, 46 skipped** (skips are Emulator-gated suites requiring
  `FIRESTORE_EMULATOR_HOST`, including `test_discovery_emulator.py`).
- OpenAPI: regenerated with `backend/tools/build_openapi.py`; the only diff
  is the `name` parameter description. `test_openapi_contract.py` passed.

## Not verified / limitations

- Live Firestore behavior (real `start_after` values query, composite
  indexes) is **Not Verified** here; the Emulator suite was skipped for
  lack of `FIRESTORE_EMULATOR_HOST`. The installed
  `google-cloud-firestore` client converts a string `__name__` cursor value
  to a document reference, which the value-based cursor relies on.
- The backfill live run is **Not Verified** (see defect 2).
- A corrupt card (whitespace-only provider name) can still fail a whole
  search page; its root cause is BE-ACCOUNT-01 name validation and it is
  intentionally out of scope for this fix set.
