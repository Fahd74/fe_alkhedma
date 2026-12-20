# BE-MEDIA-01 — Clarification draft-media privacy fix, 20 Dec 2026

**WBS ID:** BE-MEDIA-01 (Shared Media signed-URL and metadata lifecycle)
**Human Owner:** Amir
**Status recommended:** Implemented — Not Verified
**PR:** #111, branch `task/BE-MEDIA-01-clarification-draft-privacy`

## Defect fixed (ISS-05b)

`FirestoreMediaRepository.can_access_asset` let any booking participant
download a `bookingClarificationRequest` / `bookingClarificationResponse`
asset as soon as it was uploaded, before it was attached to a clarification
request — so a draft attachment the owner never sent was exposed to the
counterpart. Fix: counterpart access now additionally requires the asset to
be referenced in `clarificationRequests.mediaAssetIds` (request) or
`clarificationRequests.responseMediaAssetIds` (response). Owner access to
their own draft uploads is unchanged; non-participants are still denied.

Tests: `backend/tests/test_media_access.py` covers unattached/attached
request and response assets and non-participants.

## Verification (agent-executed, 20 Dec 2026)

- `pytest tests/test_media_access.py -q` — see PR body for the count.
- Full backend suite, emulator/live tests skipped as recorded by pytest:
  `PYTHONPATH=.:src pytest -q` — see PR body for the exact result.
- Live Flask→Supabase upload/download proof: **Not Verified** (still
  outstanding for BE-MEDIA-01; needs non-production credentials).
- Clarification end-to-end flow: **Not Verified** here; it also depends on
  PR #113 (BE-BOOK-01), which passes the clarification `purpose=` when
  validating media, so E2E proof needs #113 merged as well.

## Remaining

- Human (Fahd) review and merge of PR #111; the agent does not approve or
  merge.
- Live Supabase proof and clarification E2E (after #113) remain owner
  follow-ups.
- TASK_REGISTER status for BE-MEDIA-01 is updated in this PR; it lagged the
  implemented media lifecycle.
