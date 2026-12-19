# Backend Module Context — Shared Media

**Version:** 0.2  
**Baseline date:** 17 December 2026  
**Status:** Derived implementation guidance — ownership and high-level flow approved; storage PoC and operational details not yet verified.  
**Canonical sources:** Architecture v1.0.1 EN; SRS v2.1; MVP Scope Baseline v1.1; Task Board v1.2; Handoff v1.0.1.

> Shared Media owns the physical asset/file lifecycle. It does not decide which business action may attach an image, how many images that action permits, or when the consuming business record becomes immutable.

## 1. Purpose and ownership boundary

Shared Media is a reusable Backend capability for validating, identifying, storing, accessing, and cleaning up physical media assets used by other Domains.

### Owns

- `MediaAsset` identity and technical metadata.
- Storage-provider abstraction and physical object lifecycle.
- Authenticated upload-session and download-access mediation.
- Server-side validation of stored-object metadata and file ownership.
- Signed upload/download URL issuance and expiry behavior.
- Media cleanup eligibility and orphan-file lifecycle.

### Does not own

- Business attachment eligibility, per-feature file counts, edit locks, or business retention rules.
- Booking or Clarification state transitions.
- Chat message content or attachments (regular Chat has no attachments).
- Review images/files (not supported in MVP).
- User profile or Booking business data itself.
- Public access to private user/Booking content.

The consuming Domain remains responsible for deciding whether a media asset may be attached to a particular resource and for enforcing the approved per-scenario limits.

## 2. Approved asset model and lifecycle principles

### 2.1 MediaAsset

- `MediaAsset` is an independent Entity owned by Shared Media.
- Each asset is tied to exactly one usage/context. Do not reuse one asset across unrelated contexts.
- Shared Media owns technical metadata and the physical file lifecycle.
- The consuming Domain owns the attachment relationship and its business meaning.
- A client-provided file name, MIME type, size, checksum, or other metadata is input only; the Backend must verify the stored object rather than trust the submitted claims.

Do not invent a final MediaAsset field catalogue, upload state enum, object-key convention, or Firestore schema where the accepted database/API contract has not defined it.

### 2.2 Storage direction

- Supabase Storage Free is the selected MVP direction.
- The MVP must not use Firebase Storage or introduce Firebase Blaze/Billing dependency.
- Objects must remain private; no public-bucket shortcut is allowed for user/Booking media.
- Flutter performs client-side compression before upload.
- Flask validates the request and mediates signed upload/download access.
- Approved runtime defaults (17 Dec 2026): private `media-private` bucket; versioning disabled; 5 MiB and JPEG/PNG/WEBP bucket constraints; `media/v1/<opaque MediaAssetId>.<validated extension>` object keys; 600-second download URLs and Supabase-native two-hour upload URLs. See [EXT-01](../../OPEN_DECISIONS.md#ext-01--supabase-storage-free-privacy-policies-signed-urls-and-free-tier-proof). These defaults do not prove the live bucket is configured or the integration works.

## 3. Supported files and shared constraints

The Architecture records these common file constraints:

- Supported formats: JPG/JPEG, PNG, and WEBP.
- Maximum input size: **5 MB before automatic compression**.
- Profile pictures follow the same format and size constraints.
- `providerProfilePicture` uploads require the authenticated Provider role; `customerProfilePicture` uploads require the authenticated Customer role. The shared UserAccount picture reference is validated against the trusted role when it is updated.
- Approved Flutter compression defaults (17 Dec 2026): preserve aspect ratio, longest edge at most 1600 px, quality 80 for JPEG/WebP, and preserve PNG when transparency is needed. Validate image quality and output size before claiming this behavior verified.
- Backend validation remains authoritative even when Flutter has already validated/compressed a file.

A file exceeding the allowed format or source-size rule must be rejected through the agreed validation response; do not silently accept it because the client claims it was compressed.

## 4. Consumer-owned attachment rules

The following limits are business rules enforced by the relevant consumer, not by Shared Media as a universal per-request limit:

| Usage context | MVP rule | Owning business area |
|---|---|---|
| Initial Booking request | At most **one optional image** from the Customer. | Booking |
| Provider Clarification request | Up to **three images**. | Booking |
| Customer Clarification response | At most **one optional image**. | Booking |
| Provider profile picture | Same supported formats and 5 MB pre-compression constraint. | Accounts & Profiles |
| Regular Booking Chat | No images or attachments. | Chat |
| Review and Provider reply | No images or files. | Reviews & Ratings |

Do not apply the Customer clarification-response limit to Provider clarification requests. The Provider-side limit remains up to three unless the Project Owner changes the canonical source.

### 4.1 Edit and retention boundaries

- Booking request images may be changed/removed only before the Provider's first response, in line with the Booking edit lock.
- Clarification attachments are fixed after the Clarification submission.
- Replacement/removal does not preserve historic media versions.
- Unreferenced assets become eligible for cleanup according to the approved lifecycle; do not delete an asset still referenced by an eligible business record.
- Shared Media may report technical cleanup eligibility, but the consuming Domain determines whether an attachment reference is still valid.

## 5. Upload and download flow

### 5.1 Approved high-level upload flow

1. The authenticated Flutter client selects a permitted image and performs the approved compression step.
2. Flutter requests an upload session from Flask. The Architecture API inventory records the representative route:
   `POST /media/upload-sessions`
3. The request declares intended purpose/context, content type, and claimed size. Treat these as untrusted declarations until verified.
4. The Backend validates the caller, permitted purpose, declared file constraints, and any relevant owner/participant relationship before issuing a short-lived signed upload URL and a MediaAsset identifier.
5. Flutter uploads the compressed object directly to the private Supabase Storage location using the signed URL.
6. Flutter calls the Backend completion operation. The Backend verifies the stored object and relevant metadata before the consuming Domain accepts/uses the MediaAsset reference.

The route above is a representative design inventory entry. The completion route, exact DTOs, field names, and error catalogue must be confirmed by the current OpenAPI contract. Runtime object-key and URL-lifetime defaults are recorded in `docs/agent/OPEN_DECISIONS.md`, EXT-01; do not invent other fields.

### 5.2 Download/access flow

- Flutter obtains file access through the Backend's authorized media access path.
- The Backend verifies the authenticated user and whether that user is the permitted owner or Booking participant for the asset's exact usage context.
- The Backend issues a short-lived signed download URL or other approved access response.
- Expired URLs must not be treated as permanent access. Renewal must repeat authorization.
- Direct public object URLs and unrestricted bucket listing are prohibited.

The exact access endpoint shape remains an OpenAPI implementation detail. Signed-URL lifetimes are decided in `docs/agent/OPEN_DECISIONS.md`, EXT-01; runtime expiry and renewal still require verification.

## 6. Authorization and privacy

- All upload-session and download-access requests require authenticated identity.
- Validate the Firebase ID Token and resolve the caller's real account/role on the Backend.
- Check asset ownership, intended usage, and consuming-resource eligibility; for Booking media, verify the relevant Booking participant and applicable action context.
- A signed URL is a narrow, time-limited capability; it must not replace the Backend's authorization decision.
- A same-key upload-session replay returns the original response and original `expiresAt`, even after that URL expires. The caller must use a new `Idempotency-Key` to request a fresh upload session; do not represent a replayed expired URL as live.
- Do not allow a client to request a signed URL for an arbitrary MediaAsset or object path.
- Keep private Booking descriptions, addresses, clarification content, and images limited to authorized Booking participants.
- Do not expose private email/phone fields through media metadata.
- Storage service credentials and privileged integration secrets must remain server-side and outside Git/Flutter.
- Security Rules and API authorization must be tested independently; do not assume that an opaque asset ID is an authorization control.

## 7. Persistence, cleanup, and failure behavior

- Keep MediaAsset metadata in the approved persistence model; the exact field catalogue remains part of the database design work.
- External storage upload, download, and signed-URL interactions must not run as irreversible work inside a Firestore transaction.
- Business attachment references should be committed only after the Backend has verified the uploaded object and the consuming Domain has validated attachment eligibility.
- Failed or abandoned drafts retain their local draft media until the user explicitly deletes the draft or a confirmed successful submission allows cleanup.
- Architecture records immediate cleanup plus scheduled orphan cleanup. The concrete mechanism, cadence, host compatibility, and no-billing fit still require validation; do not assume a paid worker or an always-running scheduler.
- A failed upload or verification must not leave the consuming business record pointing to an unverified object.
- Preserve enough technical diagnostics to investigate upload, validation, signed URL, and cleanup failures without logging secrets or unnecessary personal data.

## 8. Dependencies and WBS map

Relevant WBS IDs (read current Owner, dependencies, deliverables, and acceptance criteria from Task Board v1.2):

- `POC-MEDIA-01` — Supabase Storage Free private upload/download, signed URL, access-denial, expiry, quota and privacy proof.
- `BE-MEDIA-01` — Authenticated media metadata validation, signed upload/download endpoints, ownership and cleanup eligibility.
- `FL-MEDIA-01` — Image selection, preview/compression and signed-media client flow for Booking/Clarification.
- `INT-MEDIA-01` — End-to-end upload, attachment reference, authorized download and cleanup eligibility.
- `INT-PROV-01` — Provider setup/profile-media integration.
- `SH-API-01` — Capability API contract baseline and DTO/error validation.

Do not treat the media direction as operationally proven until the PoC evidence is reviewed. Task Board v1.2 identifies `POC-MEDIA-01` as an independent technical spike and requires human confirmation of provider quota/privacy behavior.

## 9. Required verification scenarios

### File validation

- Accept each supported format when valid and within the 5 MB pre-compression limit.
- Reject unsupported formats, malformed files, oversize inputs, and metadata inconsistent with the stored object.
- Verify the Backend does not trust a client-supplied size or content type without checking the object.
- Verify compression output remains decodable and the resulting upload is handled consistently.

### Context and access

- Correct owner/participant can obtain access to the asset for its exact usage context.
- A non-owner/non-participant cannot upload against or download another user's/Booking's asset.
- A valid-looking MediaAsset identifier cannot bypass authorization.
- A signed upload/download URL expires as configured; an expired URL cannot be reused as permanent access.
- Private objects cannot be downloaded anonymously or listed publicly.

### Business limits and lifecycle

- Initial Booking accepts no more than one optional Customer image.
- Provider Clarification request allows up to three images.
- Customer Clarification response accepts no more than one optional image.
- Booking image changes are blocked after the Provider's first response.
- Clarification attachments cannot be changed after submission.
- Chat and Review APIs/UI expose no attachment path.
- Orphan cleanup does not remove an asset still referenced by a valid consumer record.
- Draft media survives failed submission and is removed only after confirmed success or explicit user deletion, according to the Offline baseline.

### External service proof

- Private upload and download succeed using short-lived signed URLs.
- Unauthorized access is denied.
- Quota, privacy controls, URL expiry, and free-tier limits are documented.
- No Firebase Storage or Blaze/Billing dependency is introduced.

## 10. Open and unverified implementation details

- Supabase free-tier quota, privacy, reliability, and no-billing fit: **Not Verified** until `POC-MEDIA-01` evidence is accepted.
- Runtime bucket/path and URL lifetimes: **Decided 17 Dec 2026; provider configuration and runtime expiry/access-denial evidence remain Not Verified.**
- Upload URL replay: current idempotency response persists the signed URL for 24 hours, while the provider URL expires after 2 hours. The API replay behavior after expiry is covered by a clock-controlled test; provider acceptance of an expired URL and client handling remain **Not Verified** until live Flask-to-Supabase evidence is recorded.
- Final media metadata fields, object-key generation, and completion validation contract: **Open** where not frozen by the approved schema/API artifacts.
- Compression defaults: **Decided 17 Dec 2026; Flutter implementation and image-quality/output validation remain Not Verified.**
- Cleanup cadence: immediate eligible deletion plus daily idempotent orphan cleanup; scheduler mechanism and Free-hosting compatibility remain **Not Verified**.
- Full storage error classification, retries and cleanup observability: **Implementation detail requiring contract and testing**.

## 11. Change traceability

- **Architecture v1.0.1 EN:** Sections 3.3, 7, 9.8, 10, 11, 12, 14–16, 18, and 19.5–19.7.
- **SRS v2.1:** Booking image and Clarification requirements in Sections 6–7; account/profile image rules in Section 3; Chat and Review exclusions in Sections 9–10.
- **MVP Scope Baseline v1.1:** Sections 13–14 and latest clarification-image scope alignment.
- **Task Board v1.2:** `POC-MEDIA-01`, `BE-MEDIA-01`, `FL-MEDIA-01`, `INT-MEDIA-01`, `INT-PROV-01`.
- **Handoff v1.0.1:** Media PoC, storage-policy, security and integration gate requirements.
- **Project Owner decision (17 Dec 2026):** `docs/agent/OPEN_DECISIONS.md`, EXT-01 — runtime bucket, object path, URL lifetime, compression, cleanup cadence and quota evidence.
