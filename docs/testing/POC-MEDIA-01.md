# POC-MEDIA-01 — Supabase Storage Free PoC

**WBS:** `POC-MEDIA-01`
**Human Owner:** Monir
**Executor:** Codex, at the user's request
**Branch:** `task/POC-MEDIA-01-supabase-storage-poc`
**Scope:** Non-production Storage proof only. This is not the Flask Shared Media API or a production integration.

## Purpose and acceptance evidence

The PoC checks a private Supabase Storage bucket using two separate Supabase Auth test users:

- The owning test user creates a short-lived signed upload URL, uploads a valid JPG/JPEG/PNG/WEBP test image no larger than 5 MiB, creates a short-lived signed download URL, downloads the same bytes, and verifies a SHA-256 match.
- An anonymous request and a second authenticated user cannot download the private object.
- The second user cannot create an upload URL inside the first user's object namespace.
- The download URL stops working after its configured 12-second expiry.
- Output contains only pass/fail states and non-sensitive file metadata. It does not print credentials, JWTs, signed URLs, object paths, or file bytes.

The random test object is intentionally left in the bucket so the evidence can be reviewed. Remove it manually in Supabase Studio after review; the script does not request delete permission or perform cleanup.

## Safe Supabase test setup

1. Use a non-production Supabase project on the Free plan. Confirm the organization/project billing page shows Free and no paid plan/add-on has been enabled. Do not add a billing dependency to Firebase.
2. Create a Storage bucket named `media-poc` (or set `SUPABASE_POC_BUCKET` to the chosen ID) and keep **Public bucket** disabled. Set the bucket's maximum file size to 5 MiB and allowed MIME types to `image/jpeg,image/png,image/webp`.
3. Create two email/password test users in Supabase Auth. Sign in each and obtain its access token locally. These users and Supabase JWTs are for this isolated PoC only; they are not the marketplace's Firebase users/tokens.
4. Add the following narrowly scoped policies to `storage.objects` for this test bucket, replacing `media-poc` if needed. Do not add any policy for the second user or anonymous role. Remove the test policies/bucket after the PoC if the project will be reused.

```sql
create policy "media poc owner uploads to own folder"
on storage.objects
for insert to authenticated
with check (
  bucket_id = 'media-poc'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
);

create policy "media poc owner reads own files"
on storage.objects
for select to authenticated
using (
  bucket_id = 'media-poc'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
);
```

The PoC script creates its object under the authenticated owner's JWT `sub`. Supabase validates the JWT; the local script only reads `sub` to construct that test path. Do not use a Supabase secret/service-role key: it bypasses RLS and would invalidate the access-denial test.

## Run

Set these variables in the shell or put them in the ignored `backend/.env` file. Never commit that file or paste credentials into chat.

```text
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_PUBLISHABLE_KEY=<publishable-key>
SUPABASE_POC_OWNER_JWT=<access-token-for-first-test-user>
SUPABASE_POC_OTHER_JWT=<access-token-for-second-test-user>
SUPABASE_POC_BUCKET=media-poc
SUPABASE_POC_FILE=<path-to-a-non-sensitive-supported-test-image>
```

Run from the repository root:

```powershell
python backend/tools/supabase_storage_poc.py
```

Expected successful output is one JSON object with `"outcome": "passed"` and individual pass results. The command exits `0` on pass and `2` if configuration is missing or a check fails. Provider response bodies are deliberately omitted. Record the JSON output in the PR/evidence without adding credentials or signed links.

Automated local validation:

```powershell
cd backend
python -B -m unittest discover -s tests -p "test_supabase_storage_poc.py"
```

## Provider limits and interpretation

Supabase's current pricing documentation lists the Free plan with 1 GB file storage, 5 GB egress, 5 GB cached egress, up to two active Free projects, and project pausing after a week of low activity. Image transformations are unavailable on Free. Treat those values as the provider's published plan limits at the time the PoC ran, not a capacity guarantee. Record the actual project's plan/quota from its Dashboard because quotas apply across the organization where relevant.

Private bucket policies are checked when a signed URL is created. A signed URL is a bearer capability and can be used by anyone who holds it until expiry; a private bucket does not re-check the original user on every signed-URL download. This PoC tests the short lifetime and denies direct anonymous/other-user access before minting such a URL. Do not log or share the signed URL.

Free-plan status, privacy configuration/data region, quota use, reliability, and account ownership must be checked in the actual test project. Provider documentation alone does not prove those settings. No production readiness, SLA, or long-term free-tier suitability is claimed by this spike.

## Execution record

| Check | Result | Evidence / notes |
|---|---|---|
| Free project and billing state | Not run | Requires project Owner access to Supabase Dashboard. |
| Private bucket and scoped RLS policies | Not run | Requires a non-production Supabase project. |
| Repeatable signed upload and download | Not run | Credentials and authorized test file are not configured in this environment. |
| Anonymous and second-user access denial | Not run | Requires the live two-user setup. |
| Signed URL expiry | Not run | Requires live provider request; script uses 12 seconds for signed download. |
| Free-tier limits/privacy/reliability review | Partial | Published limits are documented above; actual account/quota/privacy verification remains with the project Owner. |
| Local unit tests | Passed | `cd backend; python -B -m unittest discover -s tests -p "test_supabase_storage_poc.py"` — 9 tests passed with Python 3.11.10. |
| Python syntax and diff checks | Passed | `python -B -c "import ast, pathlib; [ast.parse(pathlib.Path(p).read_text(encoding='utf-8'), filename=p) for p in ['backend/tools/supabase_storage_poc.py','backend/tests/test_supabase_storage_poc.py']]; print('Python syntax: OK')"` passed; `git diff --cached --check` passed. |
| Live PoC configuration check | Blocked | `python backend/tools/supabase_storage_poc.py` safely reported the six missing `SUPABASE_*` settings; it made no network request. |

### Current source references

- [Supabase Free plan and billing](https://supabase.com/docs/guides/platform/billing-on-supabase)
- [Storage pricing and quotas](https://supabase.com/docs/guides/storage/pricing)
- [Private buckets and signed downloads](https://supabase.com/docs/guides/storage/serving/downloads)
- [Storage access policies](https://supabase.com/docs/guides/storage/security/access-control)
- [Signed upload behavior](https://supabase.com/docs/guides/storage/uploads/standard-uploads)
- [Free project pausing](https://supabase.com/docs/guides/platform/free-project-pausing)
