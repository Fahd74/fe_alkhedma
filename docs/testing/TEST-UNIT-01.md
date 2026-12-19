# TEST-UNIT-01 - Backend domain test evidence

- WBS: TEST-UNIT-01 - Backend domain, transaction and API test suite
- Human Owner: Fares
- Tested base: `main` at `7fa0338729c766ca25f0fdb0dd1dfbcf9882d935`
- Test environment: Windows, Python 3.12.3, pytest 9.2.0, Firestore Emulator 1.22.0, project `alkhedma-test`, loopback port 8787.
- Scope: verification evidence only; no application behavior changed.

## Acceptance criteria evidence

- Booking, Negotiation, Clarification and Reviews boundaries: `backend/tests/test_booking_review_validation_matrix.py` covers positive and negative versions, clarification text/media limits, rating/comment boundaries, and Provider reply text boundaries.
- Transaction behavior and duplicate commands: Booking/Reviews Firestore Emulator tests cover atomic acceptance and rollback, lifecycle changes, Review aggregation, concurrent duplicate publication, and reply idempotency.
- API validation: Booking and Reviews API/domain tests run as part of the focused and complete Backend suites.
- Full Backend suite execution and actual results are recorded below.

## Focused checks

From `backend/`:

```text
python -m pytest -p no:cacheprovider -q tests/test_booking_review_validation_matrix.py
49 passed
```

Focused Booking/Reviews domain and API checks:

```text
python -m pytest -p no:cacheprovider -q tests/test_booking_application.py tests/test_booking_review_validation_matrix.py tests/test_reviews_api.py::test_review_and_reply_accept_rating_and_text_boundaries tests/test_reviews_api.py::test_review_publish_rejects_invalid_rating_unknown_fields_and_long_comment tests/test_reviews_api.py::test_list_provider_reviews_validates_pagination_and_returns_contract_envelope tests/test_reviews_api.py::test_review_list_openapi_declares_validation_response
80 passed
```

The Firestore Emulator selector below passed all selected cases. Its four excluded cases were then run as the complementary set and passed; together, all 16 cases in these two files were exercised.

```text
FIRESTORE_EMULATOR_HOST=127.0.0.1:8787
GOOGLE_CLOUD_PROJECT=alkhedma-test
python -m pytest -p no:cacheprovider -q tests/test_firestore_booking_emulator.py tests/test_firestore_reviews_emulator.py -k 'counteroffer or appointment_counterproposal or acceptance_records or acceptance_transaction_rolls_back or rejecting_offer or rejection_cancellation or rescheduling or publication_updates_summary or transaction_rolls_back or concurrent_duplicate or summary_accumulates or reply_idempotency'
12 passed, 4 deselected
```

Complementary four-case run: **4 passed, 12 deselected**.

## Complete Backend suite

With `FIRESTORE_EMULATOR_HOST=127.0.0.1:8787` and `GOOGLE_CLOUD_PROJECT=alkhedma-test`:

```text
python -m pytest -p no:cacheprovider -q
382 passed, 2 skipped, 12 warnings, 8 subtests
44.56 seconds
```

The Firestore Emulator tests ran against the local emulator. The two skipped cases require the Firebase Auth Emulator; `FIREBASE_AUTH_EMULATOR_HOST` was not configured for this run. No test failures remained in the final run.

Coverage collection was not available because the coverage package is not installed (`No module named coverage`); no coverage percentage is claimed.

## Failure triage

An initial run in the temporary test copy used an older OpenAPI file and failed the affected contract check. The copy was synchronized to the tested `main` version, the contract check passed individually, and the complete Backend suite then passed. This was a stale test-copy issue; it is not an outstanding failure.

## Limitations

- Firebase Auth Emulator-dependent cases remain skipped; Firestore Emulator transaction tests passed.
- Coverage percentage was not measured because coverage tooling was unavailable.
- External CI was not run; CI execution is optional when unavailable to the Agent.
