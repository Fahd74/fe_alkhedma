# BE-CHAT-01 Verification Evidence

**WBS / task:** BE-CHAT-01 — Chat message send and authorized realtime read path
**Human Owner:** Ramez
**Evidence date:** 15 December 2026 (Africa/Cairo)
**Status:** Implemented — Not Verified (Agent-executable checks only)
**Purpose:** Record Agent-executable verification for the text-only Chat message command and the participant-scoped Chat read path. This record does not claim task acceptance.

## Scope implemented

- `POST /api/v1/bookings/{bookingId}/chat/messages` implemented against the frozen `docs/api/openapi.json` contract (`MessageCreate`, `Message`, `sendChatMessageResponse`). It requires a Firebase ID token, a canonical UUID `Idempotency-Key`, and a JSON body whose only allowed property is `text` (1–1,000 characters).
- `GET /api/v1/bookings/{bookingId}/chat/messages` implemented against `listChatMessagesResponse`: participant-only, cursor-paginated, 20-by-default/50-maximum page size, newest first with a message ID descending tie-break.
- Identity, fixed role, account state, and the participant relationship are resolved from `userAccounts`/`firebaseUidMappings` by the shared identity-access service; no client-supplied sender or participant value is trusted.
- Booking remains the sole owner of Chat eligibility. A message command revalidates the current Booking status inside the transaction: writable only in `Accepted`, `On The Way`, `In Progress`; a terminal `Completed`, `Cancelled`, or `Rejected` Booking is read-only; a pre-acceptance Booking is rejected.
- Message creation and the `bookings/{bookingId}.latestActivityAt` update commit in one Firestore transaction (Architecture §18.6). Chat is an independent aggregate, so the Booking `version` is not incremented and no `expectedVersion` is required.
- The persisted message projection is exactly `messageId`, `senderRole`, `text` (verbatim, no trimming) and `createdAt`. This matches the approved Security Rules message allowlist, so no sender account field is stored.
- No attachment path, no edit/delete path, and no chat-message push notification exists. The Chat capability never calls the notification service.

## Files

- `backend/src/alkhedma_backend/api/chat.py`
- `backend/src/alkhedma_backend/application/chat.py`
- `backend/src/alkhedma_backend/modules/chat/__init__.py`
- `backend/src/alkhedma_backend/modules/chat/firestore_chat.py`
- `backend/src/alkhedma_backend/__init__.py` (blueprint registration and `_configure_chat` wiring)
- `backend/tests/test_chat_api.py`, `backend/tests/test_chat_emulator.py`
- `firestore.rules` (`get`/`list` split for the participant realtime read path; authorized Security Rules change)
- `security/rules-tests/firestore.rules.test.js` (chat list-denial, projection, and client update/delete coverage)
- `docs/database/SH-DB-01-field-catalogue.md`, `docs/database/SH-DB-01-query-index-mapping.md`

## Checks run

Environment: Linux, `backend/.venv` Python 3.12, Firestore Emulator `cloud-firestore-emulator-v1.22.0.jar` (host `127.0.0.1`, port 8080, repository `firestore.rules`), Node 26.8.1.

| Check | Command | Result |
|---|---|---|
| Chat API/validation tests | `backend/.venv/bin/python -m pytest tests/test_chat_api.py -q` | 21 passed |
| Chat Emulator tests | `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 ... pytest tests/test_chat_emulator.py -q` | 15 passed |
| Backend suite with Emulator | `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 ... pytest -q --ignore=tests/test_brevo_email_poc.py` | 274 passed (green run) |
| Backend suite without Emulator | `GOOGLE_APPLICATION_CREDENTIALS=/nonexistent/creds.json GCE_METADATA_HOST=127.0.0.1:1 pytest -q --ignore=tests/test_brevo_email_poc.py` | 248 passed, 26 skipped (includes the 15 chat Emulator tests) |
| Security Rules suite | `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node --test` in `security/rules-tests` | 11 passed, 0 todo, 0 failed |
| Whitespace/diff hygiene | `git diff --check` | clean |

## Behavior matrix

| Requirement | Evidence |
|---|---|
| Participant can send while the Booking is active after acceptance | `test_participant_message_is_persisted_with_booking_activity_in_one_transaction`, `test_send_message_returns_201_contract_envelope_and_passes_verified_values` |
| Provider participates on the same terms | `test_provider_can_send_and_the_text_is_stored_without_trimming` |
| Non-participant cannot send or read | `test_non_participant_cannot_send_or_read` (Emulator), `test_chat_errors_map_to_the_frozen_error_envelope` (404 mapping) |
| Role must match the Booking participant field | `test_role_mismatch_with_the_booking_participant_field_is_forbidden` |
| Pre-acceptance Booking rejected | `test_preacceptance_booking_rejects_chat_writes_and_reads` (`Pending`, `Clarification`) |
| Terminal Booking is read-only but history stays readable | `test_terminal_booking_is_read_only_but_history_stays_readable` (`Completed`, `Cancelled`, `Rejected`) |
| 1,000-character boundary; no silent normalization | `test_message_length_boundary_is_accepted_without_trimming`, `test_provider_can_send_and_the_text_is_stored_without_trimming`, `test_send_message_rejects_invalid_message_dtos` (1,001 rejected) |
| Idempotent replay and key reuse | `test_idempotent_retry_replays_the_same_message_without_duplicating_it`, `test_reusing_a_key_for_a_different_payload_conflicts` |
| Cursor ordering, tie-break, and cross-booking cursor rejection | `test_messages_are_newest_first_and_cursor_paginated`, `test_equal_timestamps_break_ties_by_message_id_descending`, `test_a_cursor_from_another_booking_is_rejected` |
| Booking activity ordering atomic, version untouched | `test_participant_message_is_persisted_with_booking_activity_in_one_transaction` |
| Client cannot write Chat directly | Security Rules suite: create/update/delete denied; `isSafeMessage` projection denials on `get` |
| Participant realtime `list` read path | Security Rules suite: "Chat list reads stay participant-scoped and unavailable before acceptance" passes as a real assertion (non-participant, pre-acceptance and cancelled-before-chat denied; terminal participant allowed) |
| No chat-message push | `test_send_message_returns_201_contract_envelope_and_passes_verified_values` asserts the configured notification service receives no call |

## Not verified / limitations

- **Realtime `list` read path required a Security Rules change, which was authorized and applied.** The approved Flutter path is a participant listener, which is a `list` query. The previous rule evaluated the per-document projection guard `isSafeMessage` for `list`, which Firestore cannot prove for a collection query, so participant list reads were denied. With Owner authorization, `firestore.rules` now splits the rule into `allow get` (keeps `isSafeMessage` and the participant/state checks) and `allow list: if activeApplicationAccount() && chatIsReadable(bookingId)`. The message shape therefore remains enforced on single-document reads and by the Backend writer; collection reads are authorized by participant identity and Booking state only. The "Chat list reads stay participant-scoped and unavailable before acceptance" test now runs as a real assertion instead of a `todo`, and the full Rules suite is 11 passed / 0 todo / 0 failed. This is the only Security Rules change in this task.
- **Deployed index confirmation Not Run.** The message query orders by `createdAt DESC` plus the `__name__` tie-break, served by the automatic single-field index scanned in reverse. The Emulator does not enforce index requirements, so only query behavior is evidenced.
- **Whitespace-only text is accepted.** The frozen schema is `minLength: 1` and the approved Rules guard only requires a non-empty string, so `"   "` is a valid message under the current contract. Chat does not invent a trimming rule and other text normalization remains contract-open.
- **Pre-existing unrelated flake.** `tests/test_firestore_booking_emulator.py::test_text_clarification_lifecycle_is_atomic_repeatable_and_participant_scoped` fails intermittently (observed 3 of 7 Emulator-backed runs) because it asserts `statusHistory` ordering from an unordered `stream()`. It also fails with every BE-CHAT-01 test excluded, so it is not caused by this task and is not fixed here.
- Booking acceptance already creates the `bookingChats/{bookingId}` root atomically (BE-BOOK-02); Chat recreates it defensively only if the root is missing for an accepted Booking.
