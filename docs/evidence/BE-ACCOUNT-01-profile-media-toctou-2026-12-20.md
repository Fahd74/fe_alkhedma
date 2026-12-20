# BE-ACCOUNT-01 — Profile-picture media TOCTOU fix, 20 Dec 2026

**WBS ID:** BE-ACCOUNT-01 (UserAccount and role-specific profile APIs)
**Human Owner:** Ramez
**Status recommended:** Implemented — Not Verified
**PR:** #110, branch `task/BE-ACCOUNT-01-profile-media-toctou`

## Defect fixed (ISS-05a)

`_ProfilePictureMediaValidator.assert_usable_in_transaction` called
`MediaService.assert_usable_in_transaction` but ignored its boolean result.
A media asset that became unusable between the pre-check and the profile
transaction (the TOCTOU window this validator exists to close) could still
be attached as a profile picture when the service reported `False` instead
of raising. Fix: a falsy return now raises `ProfilePictureNotUsable`, the
same error as the exception path.

Regression test:
`test_profile_picture_transactional_validator_rejects_false_return`
(`False` raises, `True` succeeds).

## Verification (agent-executed, 20 Dec 2026)

- `pytest tests/test_accounts_profiles.py -q` — see PR body for the count.
- Full backend suite, emulator/live tests skipped as recorded by pytest:
  `PYTHONPATH=.:src pytest -q` — see PR body for the exact result.
- Live Firestore / real-device proof: **Not Verified** in this round.

## Remaining

- Human (Fahd) review and merge of PR #110; the agent does not approve or
  merge.
- TASK_REGISTER status for BE-ACCOUNT-01 is updated in this PR; it lagged
  the implemented account/profile APIs.
