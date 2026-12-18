# TEST-UNIT-01 â€” Backend domain test evidence

- Owner: Fares
- Base: `77a0fccb0ba847bd6999fab467fed3afa21c3d70`
- Environment: Windows, Python 3.12.3, pytest 9.2.0, Temurin 25, Firestore Emulator 1.22.0 (`alkhedma-test`, loopback port 8787).

## Results

From `backend/`:

```text
python -m pytest -p no:cacheprovider -q tests/test_booking_review_validation_matrix.py
49 passed
```

The new matrix covers positive integer versions, clarification text and media limits, rating and comment boundaries, and reply text boundaries.

```text
python -m pytest -p no:cacheprovider -q tests/test_booking_application.py tests/test_booking_review_validation_matrix.py tests/test_reviews_api.py::test_review_and_reply_accept_rating_and_text_boundaries tests/test_reviews_api.py::test_review_publish_rejects_invalid_rating_unknown_fields_and_long_comment tests/test_reviews_api.py::test_list_provider_reviews_validates_pagination_and_returns_contract_envelope tests/test_reviews_api.py::test_review_list_openapi_declares_validation_response
```

**80 passed** in total.

With `FIRESTORE_EMULATOR_HOST=127.0.0.1:8787` and `GOOGLE_CLOUD_PROJECT=alkhedma-test`:

```text
python -m pytest -p no:cacheprovider -q tests/test_firestore_booking_emulator.py tests/test_firestore_reviews_emulator.py -k 'counteroffer or appointment_counterproposal or acceptance_records or acceptance_transaction_rolls_back or rejecting_offer or rejection_cancellation or rescheduling or publication_updates_summary or transaction_rolls_back or concurrent_duplicate or summary_accumulates or reply_idempotency'
12 passed, 4 deselected
```

The emulator run covers proposal history, acceptance and rollback, lifecycle transitions, rescheduling, Review aggregation, concurrent duplicate publication and reply replay. The emulator was stopped after the run. The selected commands are not a full backend suite run. Coverage tooling was unavailable (`No module named coverage`).
