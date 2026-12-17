# POC-MEDIA-01 — Supabase Storage Free PoC

**WBS:** `POC-MEDIA-01`
**Human Owner:** Monir
**Executor:** Codex, at the user's request
**Branch:** `task/POC-MEDIA-01-supabase-storage-poc-cleanup`
**Scope:** Non-production Storage proof only. This is not the Flask Shared Media API or a production integration.

## Purpose and acceptance evidence

The PoC checks a private Supabase Storage bucket using two separate Supabase Auth test users:

- The owning test user creates a short-lived signed upload URL, uploads a valid JPG/JPEG/PNG/WEBP test image no larger than 5 MiB, creates a short-lived signed download URL, downloads the same bytes, and verifies a SHA-256 match.
- An anonymous request and a second authenticated user cannot download the private object.
- The second user cannot create an upload URL inside the first user's object namespace.
- The download URL stops working after its configured 12-second expiry.
- After evidence is collected, the script deletes the unique object through the Storage API using the owning test user's JWT. It also attempts deletion after a post-upload check fails.
- Output contains only pass/fail states and non-sensitive file metadata. It does not print credentials, JWTs, signed URLs, object paths, or file bytes.

On a successful run, the output reports `"cleanup": "passed"` and `"object_present_after_run": false`; no test object remains to remove manually. A cleanup failure makes the run fail with a nonzero exit code and sets `"manual_cleanup_required": true`. If cleanup fails, inspect only the test owner's `poc/` folder in the configured test bucket and remove the unique test object after reviewing the result. The test bucket must have object versioning disabled: with versioning enabled, deleting a path can add a delete marker while retaining prior versions and their storage usage.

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

create policy "media poc owner deletes own files"
on storage.objects
for delete to authenticated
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

Expected successful output is one JSON object with `"outcome": "passed"`, individual pass results, `"cleanup": "passed"`, and `"object_present_after_run": false`. The command exits `0` only when the checks and cleanup pass; it exits `2` if configuration is missing or any check/cleanup fails. Provider response bodies are deliberately omitted. Record the JSON output in the PR/evidence without adding credentials or signed links.

Automated local validation:

```powershell
cd backend
python -B -m unittest discover -s tests -p "test_supabase_storage_poc.py"
```

## Provider limits and interpretation

Supabase's pricing documentation lists the Free plan's published limits; check the current values when the PoC runs and record them with the run date. Treat published limits as provider documentation, not proof of the actual project's plan or remaining quota. Record the actual project's plan and usage from its Dashboard because quotas may apply across the organization.

Private bucket policies are checked when a signed URL is created. A signed URL is a bearer capability and can be used by anyone who holds it until expiry; a private bucket does not re-check the original user on every signed-URL download. This PoC tests the short lifetime and denies direct anonymous/other-user access before minting such a URL. Do not log or share the signed URL.

**Runtime decision note (17 Dec 2026):** `media-poc` and the configured 12-second download expiry above are isolated test settings only. The approved runtime bucket is `media-private`; runtime download URLs use 600 seconds, while the current Supabase signed-upload flow has a provider-native two-hour lifetime. The BE-MEDIA implementation currently retains the upload URL in its server-only idempotency response for 24 hours; replay after the URL's expiry still needs verification. See [EXT-01](../agent/OPEN_DECISIONS.md#ext-01--supabase-storage-free-privacy-policies-signed-urls-and-free-tier-proof). This note does not extend the PoC evidence to the Flask server-key integration or a runtime bucket.

### Supabase Dashboard record

Dashboard and read-only SQL inspection were performed on 15 Dec 2026 for the dedicated PoC project. Exact project, organization, region, usage, and security-policy values are retained only in the ignored local evidence copy at `backend/.env.poc-media-test/dashboard-evidence-private.md`; they are omitted from this public document pending explicit disclosure approval.

| Setting | Recorded value / evidence |
|---|---|
| Project ref and organization | Verified in Dashboard; exact identifiers are in the ignored local evidence copy. |
| Plan, paid add-ons and cost control | Verified in Dashboard; exact plan, add-on, spend-cap and quote values are in the ignored local evidence copy. |
| Project region and data location | Region and available data-location controls were checked; exact location is in the ignored local evidence copy. |
| Bucket privacy and versioning | Checked in Dashboard and read-only SQL; exact bucket configuration is in the ignored local evidence copy. |
| Maximum file size and allowed MIME types | Checked in Dashboard and read-only SQL; exact limits are in the ignored local evidence copy. |
| Ownership policies | Checked in read-only SQL; policy definitions are in the ignored local evidence copy. |
| Storage/egress quota and current usage | Checked in the Dashboard Usage page; exact figures are in the ignored local evidence copy. |
| Initial project data | Auth-user and Storage-object counts were checked with read-only SQL; exact counts are in the ignored local evidence copy. |

No production readiness, SLA, or long-term free-tier suitability is claimed by this spike.

## Execution record

| Check | Result | Evidence / notes |
|---|---|---|
| Free plan, add-ons, spend cap and region | Verified — Evidence Available | Dashboard values were checked and recorded in the ignored local evidence copy; values are omitted here pending disclosure approval. |
| Private bucket, size/MIME limits, versioning and ownership policies | Verified — Evidence Available | Dashboard settings and read-only SQL were checked; exact values and policy definitions are in the ignored local evidence copy. |
| Current quota/usage | Verified — Evidence Available | Dashboard Usage was checked; exact figures are in the ignored local evidence copy. |
| Local test setup | Verified | Ignored `backend/.env` contains the project URL, publishable key, bucket, two distinct test-user access tokens, and the test-image path. The generated PNG is 70 bytes. Secret values are not recorded. |
| Signed upload and download | Verified — Live | Upload and signed download succeeded; downloaded content matched the uploaded PNG by SHA-256. The file was 70 bytes (`image/png`). |
| Anonymous and second-user access denial | Verified — Live | Anonymous private download, second-user private download, and second-user signed-upload session creation were all denied. |
| Signed URL expiry | Verified — Live | The signed download URL stopped working after its configured 12-second TTL. |
| Automatic object cleanup | Verified — Live | Storage API cleanup passed; `object_present_after_run` was `false` and `manual_cleanup_required` was `false`. A read-only SQL check also found zero objects in the test bucket after the run. |
| Auth/session setup | Verified | Two distinct Supabase Auth test users were used. No service-role key, direct `auth.users` insert, or auth-policy weakening was used. |
| Free-tier/privacy/reliability conclusion | Partial — single-run live evidence | Dashboard plan, add-ons, spend cap, region, bucket privacy, limits, policies, and usage were verified and remain in the ignored local evidence copy. One live run proved the listed access and cleanup behavior; it does not establish long-term reliability or production readiness. |
| Local unit tests | Passed | From `backend`, `python -B -m unittest discover -s tests -p test_supabase_storage_poc.py` — 14 passed with Python 3.12.11. |
| Python syntax and diff checks | Passed | `python -B -c "import ast, pathlib; paths=['backend/tools/supabase_storage_poc.py','backend/tests/test_supabase_storage_poc.py']; [ast.parse(pathlib.Path(p).read_text(encoding='utf-8'), filename=p) for p in paths]; print('Python syntax: OK')"` and `git diff --check` both passed. |
| Live PoC run | Passed — 15 Dec 2026 | Fahd ran `python .\tools\supabase_storage_poc.py` from `backend` in PowerShell with `SSL_CERT_FILE` set to the installed Certifi CA bundle. The reported JSON outcome was `passed`; upload, checksum, access-denial, expiry, and cleanup checks all passed. |

### Current source references

- [Supabase Free plan and billing](https://supabase.com/docs/guides/platform/billing-on-supabase)
- [Storage pricing and quotas](https://supabase.com/docs/guides/storage/pricing)
- [Private buckets and signed downloads](https://supabase.com/docs/guides/storage/serving/downloads)
- [Storage access policies](https://supabase.com/docs/guides/storage/security/access-control)
- [Signed upload behavior](https://supabase.com/docs/guides/storage/uploads/standard-uploads)
- [Delete objects through the Storage API](https://supabase.com/docs/guides/storage/management/delete-objects)
- [Storage object versioning (public alpha)](https://supabase.com/changelog/object-versioning-lifecycle-policies)
- [Free project pausing](https://supabase.com/docs/guides/platform/free-project-pausing)
- [Dashboard branching label on new projects](https://supabase.com/docs/guides/deployment/branching/dashboard)

