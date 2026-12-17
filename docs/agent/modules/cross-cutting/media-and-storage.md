# Cross-Cutting Context — Media & Storage

**Version:** 0.2  
**Baseline date:** 17 December 2026  
**Status:** Shared ownership and Media runtime defaults approved on 17 Dec 2026; provider integration, quota, hosting, and quality evidence remain unverified.  
**Canonical sources:** Architecture v1.0.1 EN Sections 7, 9.8, 11, 14, 16, 18–21; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1.

> Shared Media owns the physical asset/file lifecycle. Each consuming Domain owns whether an image can be attached, how many are allowed, when the attachment becomes immutable, and the business retention rule.

## 1. Purpose and cross-domain boundaries

This context covers the shared image pipeline across Flutter, Flask, and Supabase Storage, from local selection/compression through signed upload, Backend verification, business attachment, authorized download, and cleanup.

### Ownership split

**Shared Media owns:**
- `MediaAsset` identity and technical metadata.
- Storage adapter/abstraction and physical object lifecycle.
- Upload-session creation and stored-object completion validation.
- Signed upload/download access mediation.
- Technical ownership/access checks and cleanup eligibility.

**Consuming Domains own:**
- Business purpose and attachment eligibility.
- Per-actor/per-scenario image count.
- Attachment relationship and edit lock.
- Whether an asset remains referenced and when its business attachment may be removed.

Do not centralize feature-specific attachment limits in Shared Media as a universal rule. The Backend must validate both the Shared Media technical rules and the consuming Domain's business rule.

## 2. Approved storage direction and constraints

- Supabase Storage Free is the selected MVP storage direction.
- Storage objects remain private; public-bucket access is not an acceptable shortcut.
- Flutter performs image compression.
- Flask authorizes upload sessions, validates file metadata/object completion, issues signed access URLs, and checks downloads.
- Flutter uploads the file bytes directly to Supabase using a Backend-issued signed upload URL.
- Firebase Storage is not selected.
- No Firebase Blaze upgrade, Firebase billing account, or paid Firebase dependency may be introduced for MVP.

Supabase Storage Free is a selected direction for implementation/testing, **not** proof of permanent free-tier capacity or operational suitability. `POC-MEDIA-01` must establish the current quota, privacy, signed URL, upload/download, access-denial, and no-billing evidence before it is treated as operationally accepted.

## 3. File constraints and compression

### 3.1 Supported formats and source size

The shared approved file constraints are:

- JPG/JPEG.
- PNG.
- WEBP.
- Maximum input size **5 MB before automatic compression**.
- Profile pictures use the same format and source-size constraints.

Flutter may validate before compression for user feedback, but Backend validation remains authoritative. Do not trust only client-supplied MIME type, byte size, file name, or checksum.

### 3.2 Compression

- Compression occurs on the Flutter side before upload.
- The compressed output must remain a valid decodable supported image.
- The Backend validates the actual stored object and its technical metadata.
- Approved compression parameters (17 Dec 2026): preserve aspect ratio, longest edge at most **1600 px**, quality **80** for JPEG/WebP, and preserve PNG when transparency is needed. Validate output size and visual quality in Flutter/Media tests before claiming behavior verified.

## 4. Business attachment rules — owned by consumers

The following current MVP limits must be preserved:

| Usage | MVP limit / behavior | Business owner |
|---|---|---|
| Initial Booking request | At most **one optional image** from the Customer. | Booking |
| Provider Clarification request | Up to **three images**. | Booking |
| Customer Clarification response | At most **one optional image**. | Booking |
| Provider profile picture | Same supported file formats and 5 MB pre-compression source limit. | Accounts & Profiles |
| Regular Booking Chat | No image/file attachments. | Chat |
| Review / Provider reply | No image/file attachments. | Reviews & Ratings |

Do not mistakenly reduce Provider Clarification images to one: the one-image limit applies to the Customer Clarification response. The Provider may still attach up to three unless the canonical scope is changed by the Project Owner.

### 4.1 Attachment lifecycle

- Booking request images may be replaced/removed only before the Provider's first response.
- Clarification attachments become fixed after the corresponding Clarification submission.
- Replacing/removing media does not preserve historic file versions.
- A `MediaAsset` is tied to exactly one usage/context; do not reuse an asset across unrelated contexts.
- An asset that is still referenced by a permitted business record must not be cleaned up.
- Reviews and Chat do not acquire media support simply because Shared Media exists.

## 5. Approved upload flow

Architecture v1.0.1 Section 19.3 records this initial Shared Media API inventory:

- `POST /media/upload-sessions`
- `POST /media/{mediaAssetId}/complete`

All paths are relative to the `/api/v1` base path. These are representative inventory entries; final field-level OpenAPI contracts still require the API Capability Gate.

### End-to-end flow

1. **Select:** The user selects an image in a feature that permits attachments.
2. **Client pre-check:** Flutter checks file readability, supported format, source size, and the consuming Domain's remaining image count.
3. **Compress:** Flutter compresses the image using the approved implementation parameters once finalized.
4. **Request upload session:** Flutter sends an authenticated request to Flask with the intended purpose/context and declared file metadata.
5. **Authorize:** Flask resolves the authenticated account and validates the caller's eligibility/ownership/participant relationship for that intended context.
6. **Issue:** Flask creates/identifies the MediaAsset and issues a short-lived signed upload URL for the private storage object.
7. **Upload bytes:** Flutter uploads the compressed bytes directly to Supabase Storage using that signed URL.
8. **Complete and verify:** Flutter calls the Backend completion endpoint. Flask checks the actual stored object and metadata; client declarations alone are not trusted.
9. **Attach:** The consuming Domain validates its business attachment count, relationship, and edit-lock rule before accepting the MediaAsset reference.
10. **Use/download:** Authorized users request a download URL through Flask; private object access is not exposed publicly.

If upload fails or completion verification fails, do not attach the asset to a Booking/Profile record as though it were valid.

## 6. Authorized download and URL handling

The Architecture initial inventory records:

- `GET /media/{mediaAssetId}/download-url`
- `DELETE /media/{mediaAssetId}` for eligible unused/unreferenced assets with ownership checks.

The Backend must authenticate the caller and validate access to the exact asset usage context before issuing download access. For Booking media, verify the permitted Booking participant and the relevant Booking/Clarification relationship.

Rules:

- Private storage objects are not publicly readable.
- An opaque MediaAsset ID is not authorization.
- Do not accept arbitrary object paths from the client as a download authorization mechanism.
- Signed URLs are short-lived capabilities. A new/renewed URL requires fresh authorization.
- Runtime decisions dated 17 Dec 2026: download TTL **600 seconds**; signed-upload URL uses Supabase's documented **2-hour** provider lifetime; object prefix `media/v1` plus an opaque server-generated `MediaAssetId`. See [EXT-01](../../OPEN_DECISIONS.md#ext-01--supabase-storage-free-privacy-policies-signed-urls-and-free-tier-proof).
- A signed URL is a bearer capability until expiry. Do not persist it in the app cache or log it. The approved server-side idempotency record retains the upload response for 24 hours to preserve same-key replay; its provider URL expires after 2 hours, so an expired replay is not a fresh upload capability. The API replay behavior is covered by a clock-controlled test; provider acceptance and client handling remain live verification items in [EXT-01](../../OPEN_DECISIONS.md#ext-01--supabase-storage-free-privacy-policies-signed-urls-and-free-tier-proof).
- Do not log signed URL query strings, storage credentials, or private media content.
- Download URLs must not be used to expose private data to an unrelated recipient.
- Profile-picture upload purpose is role-scoped: `providerProfilePicture` is Provider-only and `customerProfilePicture` is Customer-only. A user's picture remains in the shared UserAccount field; its download access follows that owner's role and the approved display relationship.

## 7. Deletion, orphan cleanup, and draft media

### 7.1 Asset cleanup

- Immediate cleanup should be attempted when an eligible reference is removed/replaced.
- Scheduled orphan cleanup is the safety net for abandoned/unreferenced assets.
- The cleanup process must first verify that the asset is genuinely eligible and not referenced by another valid consumer record.
- Do not delete historic versions as a side effect of replacing an image; the Architecture explicitly does not preserve them.
- Exact cleanup job/scheduler mechanism, cadence, operational logs, and compatibility with the selected free hosting candidate remain to be validated. Do not assume a paid worker or permanently running background service.

### 7.2 Offline Draft media

- Selected image bytes associated with an unsent draft stay in app-private encrypted storage.
- Drift stores references/metadata only.
- Upload begins only after the user explicitly submits the draft online.
- Failed/uncertain submissions retain the draft image.
- Remove the local encrypted file after confirmed server success or explicit user deletion of the draft.
- Account switching must not expose another UID's draft image.

## 8. Security and privacy

- All upload-session and download URL requests require authenticated identity.
- Flask independently verifies the Firebase ID Token and resolves the trusted UserAccount/role.
- Check owner, Booking participant, intended media context, consumer attachment eligibility, and current lifecycle state.
- The Backend validates stored-object metadata on completion, rather than trusting the Flutter request.
- Keep Booking descriptions, addresses, clarification text and media private to authorized participants.
- Profile and identity images follow the exposure rules for UserAccount/role context; a media URL does not broaden those rules.
- Storage service credentials remain Backend-only and outside Git/Flutter.
- Security Rules, Backend authorization, and Supabase storage policies are separate controls and must each be verified for their applicable access path.

## 9. WBS and gates

Relevant WBS IDs — always verify the current Owner, dependencies, deliverables, acceptance criteria, and status in Task Board v1.2:

- `POC-MEDIA-01` — Supabase Storage Free private upload/download, signed URL expiry/access denial and free-tier/privacy evidence.
- `BE-MEDIA-01` — Authenticated metadata validation, signed upload/download URLs, ownership and cleanup eligibility.
- `FL-MEDIA-01` — Flutter image selection/preview/compression and signed upload/download adapter.
- `INT-MEDIA-01` — Booking and Clarification end-to-end media upload, attachment, authorized download and cleanup eligibility.
- `INT-PROV-01` — Provider profile/media setup integration.
- `SH-API-01` — Per-capability API contract and validation freeze.
- `SH-DS-01` — Reusable UI/media selection components from completed Figma.

Do not start a capability integration as though Storage were operationally proven until the relevant PoC and gate evidence are available.

## 10. Required verification scenarios

### File and compression

- Valid JPG/JPEG, PNG and WEBP under the 5 MB pre-compression limit.
- Unsupported format, malformed file and oversize source are rejected.
- Compressed output is readable and its actual content type/size match the verified object.
- Backend rejects a mismatch between client metadata and stored object metadata.
- Client cancellation and upload failure leave no attached/usable business reference to an unverified asset.

### Business limits

- Initial Booking accepts no more than one optional Customer image.
- Provider Clarification request accepts up to three images.
- Customer Clarification response accepts no more than one optional image.
- Booking image replacement/removal is blocked after first Provider response.
- Clarification attachments cannot be altered after submission.
- Chat and Review have no attachment endpoint/path.

### Authorization and storage

- Eligible owner/participant can upload/download in the intended context.
- Non-owner/non-participant cannot obtain signed access by guessing an ID or object path.
- Private object is not anonymously accessible/listable.
- Signed upload and download URLs expire according to the approved provider/configuration setting.
- Renewal repeats Backend authorization.
- Cleanup does not delete an asset referenced by a valid consumer record.
- No Firebase Storage/Blaze/Billing dependency is introduced.

### Operational PoC

- Test file uploads and downloads successfully through the private signed URL flow.
- Unauthorized access is denied.
- Actual quota, privacy, reliability and free-tier behavior are documented.
- Evidence is attached to `POC-MEDIA-01`; mock tests alone do not prove provider behavior.

## 11. Open implementation details

- Supabase Storage Free quota/privacy/reliability/no-billing suitability: **Not Verified** until PoC evidence is accepted.
- Runtime bucket: `media-private`, private, versioning disabled, maximum 5 MiB, MIME allowlist `image/jpeg,image/png,image/webp`; PoC-only bucket remains `media-poc`. Object prefix is `media/v1` with an opaque server-generated MediaAsset ID. **Provider-side configuration and access-denial verification remain Not Verified.**
- Download TTL: **600 seconds**. Upload URL lifetime: **2 hours** under the current Supabase upload-sign flow; issue just in time. API-level TTL and replay semantics have automated coverage; live runtime expiry, reauthorization, and provider acceptance remain **Not Verified**.
- Compression defaults: longest edge 1600 px, quality 80 for JPEG/WebP, preserve PNG where transparency is needed. **Flutter implementation and visual/output validation remain Not Verified.**
- Complete MediaAsset field catalogue, completion DTO, metadata verification and per-endpoint error contract: **Open where not frozen**.
- Cleanup cadence: immediate eligible deletion plus daily idempotent orphan cleanup. **Scheduler mechanism/Free-hosting compatibility remains Not Verified; do not claim scheduled cleanup until proven.**
- Do not claim the Media capability or integration gate passed based only on a generated implementation or this context file.

## 12. Change traceability

- **Architecture v1.0.1 EN:** Sections 7, 9.8, 10, 11, 12, 14, 16, 18, 19, 20, and 21.
- **SRS v2.1:** Account/profile image and Booking/Clarification attachment requirements; Chat and Review attachment exclusions.
- **MVP Scope Baseline v1.1:** Attachment count and deferred/Production boundaries.
- **Task Board v1.2:** `POC-MEDIA-01`, `BE-MEDIA-01`, `FL-MEDIA-01`, `INT-MEDIA-01`, `INT-PROV-01`, `SH-DS-01`.
- **Handoff v1.0.1:** Media PoC, storage/privacy/security and integration gate requirements.
- **Project Owner decision (17 Dec 2026):** `docs/agent/OPEN_DECISIONS.md`, EXT-01 — runtime bucket, object path, URL lifetime, compression, cleanup cadence and quota evidence.
