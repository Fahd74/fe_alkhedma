# Home Services Marketplace — Agent Context Entry Point

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Purpose:** Give every team member and AI agent a consistent starting point without duplicating authoritative project documents.

## 1. Mandatory reading order

1. Read the repository-root [`AGENTS.md`](../../AGENTS.md) completely.
2. Read this file completely.
3. Read [`DOCUMENT_AUTHORITY.md`](DOCUMENT_AUTHORITY.md) before resolving a requirements/scope/architecture interpretation or conflict.
4. Read [`PROJECT_CONTEXT.md`](PROJECT_CONTEXT.md) when a product/system overview is useful.
5. For implementation, read [`ARCHITECTURE_GUARDRAILS.md`](ARCHITECTURE_GUARDRAILS.md) and [`ENGINEERING_STANDARDS.md`](ENGINEERING_STANDARDS.md); read [`EXECUTION_WORKFLOW.md`](EXECUTION_WORKFLOW.md) and complete the first-task GitHub preflight in [`GITHUB_AGENT_PERMISSIONS_CHECK.md`](GITHUB_AGENT_PERMISSIONS_CHECK.md) before starting, branching, handing off, or reporting a task.
6. Before implementing a task, check relevant entries in [`OPEN_DECISIONS.md`](OPEN_DECISIONS.md). Before defining or claiming a test/gate result, read [`QUALITY_GATES.md`](QUALITY_GATES.md). Before starting a task or reviewing a finished part, read [`TASK_REVIEW_WORKFLOW.md`](TASK_REVIEW_WORKFLOW.md); before reviewing a Pull Request, read [`PR_REVIEW_WORKFLOW.md`](PR_REVIEW_WORKFLOW.md).
7. Identify the exact WBS ID and its single human Owner in [`TASK_REGISTER.md`](TASK_REGISTER.md).
8. Read that task's dependencies, deliverables, acceptance criteria, and applicable gates.
9. Read the relevant sections of the authoritative project references below. Read full documents when the task crosses domains or boundaries are unclear.
10. Use [`modules/README.md`](modules/README.md) to identify and load only the applicable Backend, Flutter, and cross-cutting module contexts.
11. Follow [`EXECUTION_WORKFLOW.md`](EXECUTION_WORKFLOW.md) to assemble a concise task execution brief from `TASK_REGISTER.md`, [`GOVERNANCE.md`](GOVERNANCE.md), [`QUALITY_GATES.md`](QUALITY_GATES.md), [`CODEX_PLAYBOOK.md`](CODEX_PLAYBOOK.md) when applicable, selected module contexts, and authoritative sources. Do not use spreadsheet tabs as Agent workflow inputs or create a separate task-context file per WBS item.
12. Inspect the current repository, implementation, tests, configuration, and Git state before changing anything.

For informational questions that do not change project files, use the relevant available sources without inventing a WBS assignment. For implementation or repository changes, a valid WBS ID and identifiable human Owner are mandatory. If required source material or task details are unavailable, report the exact gap; do not invent them.

If an Agent does not automatically discover `AGENTS.md`, explicitly provide both `AGENTS.md` and this file, [`TASK_REGISTER.md`](TASK_REGISTER.md), and only the applicable shared/module references. Build the task execution brief from Markdown sources at runtime.

### 1.1 Antigravity Skills

Shared project Skills live in the repository under `.agents/skills/` and are discovered by Antigravity when the repository root is opened as the workspace. See [SKILLS.md](SKILLS.md) for the skill inventory, usage guidance, and the separate per-member installation steps for the upstream Superpowers plugin. Skills are procedural aids and do not override this entry point or canonical project sources.

## 2. Canonical project references

The following are the canonical project documents. Their current approved copies must be available to the team (recommended repository location: `docs/project-reference/`). Preserve exact filenames and version numbers. A filename in this table does not prove that the file is present in the current checkout.

| Reference | Authority and intended use |
|---|---|
| `Home_Services_Marketplace_SRS_English_v2.1.docx` | Authoritative functional and non-functional MVP requirements. |
| `Home_Services_Marketplace_MVP_Scope_Baseline_English_v1.1.docx` | Approved MVP boundaries and deferred/Production-only scope. Read with the SRS. |
| `Home_Services_Marketplace_System_Architecture_Design_v1.0.1_EN.docx` | Current reconciled technical, domain, data, API, security, Offline, and validation design. |
| [`docs/agent/TASK_REGISTER.md`](TASK_REGISTER.md) | Agent-facing execution register for all 51 WBS IDs, single human Owners, dependencies, deliverables, task acceptance, start gates and planning dates. Use this file in the Agent workflow. |
| `Home_Services_Marketplace_Final_Task_Board_v1.2_Reconciled.xlsx` | Dated source snapshot / optional human-facing planning view only. It is not required or read by the Agent workflow; reconcile any approved task-record changes into `TASK_REGISTER.md`. |
| `Home_Services_Marketplace_Implementation_Handoff_v1.0.1.docx` | Practical kickoff guide, execution sequence, mandatory gates, ownership/review rules, and known open/unverified items. |
| `README_Home_Services_Marketplace_Handoff_Pack_v1.2.txt` | Pack contents, document authority, current open/unverified status, and planning-date caveat. Included inside the v1.2 handoff ZIP. |

Supporting planning context:

- `Home_Services_Marketplace_Detailed_Design_and_Implementation_Roadmap_v1.0_AR.docx` is supporting planning history only. It does not override the current SRS, Scope Baseline, Architecture, or `TASK_REGISTER.md`.

### 2.1 Document authority

- **Detailed conflict and authority rules:** [DOCUMENT_AUTHORITY.md](DOCUMENT_AUTHORITY.md).
- **Product/system overview:** [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md).
- **Technical invariants:** [ARCHITECTURE_GUARDRAILS.md](ARCHITECTURE_GUARDRAILS.md).
- **Coding/testing practices:** [ENGINEERING_STANDARDS.md](ENGINEERING_STANDARDS.md).
- **Task execution protocol:** [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md).
- **Task review stages (pre-task Owner review, post-part Agent review):** [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md).
- **Pull Request review (Fahd, Ramez or Amir, Agent review criteria):** [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).
- **Quality gates and evidence:** [QUALITY_GATES.md](QUALITY_GATES.md).
- **Open decisions / validation:** [OPEN_DECISIONS.md](OPEN_DECISIONS.md).
- **Module context map:** [modules/README.md](modules/README.md).
- **MVP requirements:** SRS v2.1.
- **MVP boundary and deferred/Production scope:** Scope Baseline v1.1, read together with SRS v2.1.
- **Technical design:** Architecture v1.0.1 EN/AR, the current reconciled architecture.
- **Agent-facing task identity, ownership, dependencies, deliverables, task acceptance, start gates, and planning dates:** `TASK_REGISTER.md`.
- **Shared ownership rules, sprint assumptions and milestone dates:** `GOVERNANCE.md`.
- **Gate evidence and pass/fail requirements:** `QUALITY_GATES.md`.
- **Codex capabilities, prompts and human-review boundaries:** `CODEX_PLAYBOOK.md`.
- **Offline persistence/cache/draft/conflict design:** `modules/cross-cutting/offline-and-sync.md`.
- **Kickoff and execution guidance:** Implementation Handoff v1.0.1.
- **Pack index and status caveats:** README v1.2.
- **Supporting roadmap:** planning context only; not an override source.

Apply the relevant authority above rather than treating the table as one simple chronological ranking. If two authoritative sources conflict and these rules do not resolve the issue, stop the affected work, quote the exact sections/statements, explain the impact, and request a Project Owner / Technical Lead decision. Do not silently choose one interpretation.

Agent-context Markdown files are derived operational guidance. They must never silently override the canonical project documents.

## 3. Project baseline at a glance

- Product: Android Home Services Marketplace connecting Customers with Service Providers.
- Required stack: Flutter Android application with Bloc/Cubit; Flask Modular Monolith backend; Firebase Authentication and Cloud Firestore; FCM for push notifications.
- MVP has no in-app payments, wallet, payment collection, commissions, or Firebase Blaze/Billing dependency. Firebase Spark only.
- Figma UI/UX is complete. Implement the approved Design System and reusable components; redesign is not implied.
- Backend is authoritative for business-changing operations. Flutter direct Firestore access is restricted to the approved read/listener allowlist and the applicable Security Rules gate.
- This summary is a navigation aid, not a replacement for the SRS, Scope Baseline, or Architecture.

## 4. High-impact architecture and business guardrails

Read the relevant Architecture and SRS sections before implementation.

- Booking is the single owner of Booking lifecycle rules and state transitions. Negotiation and Clarification are capabilities within Booking.
- Chat and Reviews do not change Booking state directly; they use Booking-owned eligibility contracts.
- Discovery is read-only. Provider Management owns provider services, coverage, and working schedule. Reviews & Ratings owns rating summaries.
- Shared Media owns physical asset/file lifecycle; consuming domains own attachment eligibility and business rules.
- Each account has one fixed role (Customer or Service Provider) and exactly one matching role-specific profile. Shared identity/basic data belongs to `UserAccount`.
- Business mutation APIs follow the approved `expectedVersion` and `Idempotency-Key` semantics. Stale-version conflicts require user review; do not silently overwrite.
- Notifications are push-delivery only. After a business commit, the backend attempts direct best-effort FCM delivery. Do not add a Queue, Outbox, Worker, or scheduled retry. Push failure does not roll back the business commit.
- Offline local storage is a read cache plus unsent drafts, not an alternative business-write system. No offline business-write queue, automatic replay, or Last Write Wins.
- SQLCipher with an Android Keystore-protected key is the selected Offline encryption design; implementation and Android compatibility require verification.
- Provider search geographic filtering is governorate-only.
- Follow SRS v2.1 for current Booking behavior. Do not revive superseded rules such as a four-hour response deadline, Expired Booking status, or automatic time-based reminders.

## 5. MVP scope guardrails

Always check SRS v2.1 and Scope Baseline v1.1 for exact rules. Do not reintroduce deferred/excluded items into MVP without an explicit approved scope change. High-impact exclusions include:

- Admin role/dashboard and provider verification/approval.
- Online payments, wallets, payment collection, commissions, Firebase Blaze, or any billing dependency.
- Phone OTP/sign-in verification.
- Maps, GPS, navigation, or automatic precise-location detection.
- City/area, distance, or precise-location provider filtering; filtering is governorate-only.
- iOS/tablet support, favorites, coupons, advanced analytics, or AI assistant features.
- In-app notification center/history, regular chat-message push, and time-based/deadline reminders.
- Regular-chat attachments; regular chat is text-only in the MVP.
- Account deletion workflow, Daily Backup, and MVP RPO/RTO targets.
- Automatic offline submission/replay of drafts or booking transactions.

Do not assume a feature is in scope merely because a library or service is available.

## 6. Open and unverified items

The v1.2 Handoff Pack records the following statuses as of **07 December 2026**. This is a dated snapshot, not live project status. Re-check `TASK_REGISTER.md`, repository artifacts, and evidence before relying on any item.

| Item | Recorded status and required handling |
|---|---|
| Logout cache/draft retain-vs-clear | **Open Project Owner decision.** Immediate in-memory session isolation and `owner_uid` separation are mandatory. Do not independently choose destructive cleanup or retention. |
| Firestore Security Rules Emulator coverage | Not evidenced as passed in the handoff snapshot. Require positive and negative Emulator tests and applicable gate evidence. |
| API Capability contracts / OpenAPI | Contract freeze recorded as open. Do not invent DTOs, validation, error, pagination, idempotency, or `expectedVersion` behavior where unspecified. |
| Supabase Storage | Selected MVP direction; free-tier suitability, privacy, bucket/path policies, and operational proof require verification. |
| Brevo email delivery | Free-tier, sender/domain, and delivery proof not verified in the handoff snapshot. |
| FCM physical delivery | Physical push receipt and token lifecycle not verified. Follow Architecture v1.0.1: direct post-commit best-effort attempt only; no queue/worker/scheduled retry. |
| Hosting | PythonAnywhere Free is the current test/demo host (PoC health-verified; Render Free route blocked on payment-card requirement). Monthly expiry/renewal, one web worker, outbound allowlist; cold-start evidence partial; not production approval. Evidence: [POC-HOST-01](../ops/POC-HOST-01.md). |
| Offline implementation | Drift schema/migrations, SQLCipher/Keystore integration, account isolation, refresh, drafts, conflicts, and device tests require implementation/verification. |
| Performance and device regression | 25-user performance evidence and Android physical-device/network regression were not evidenced in the handoff snapshot. |
| Repository baseline | README v1.2 says repository setup/connection was not part of producing the handoff pack. Inspect the current repository; do not assume it remains empty. Repository baseline is included in WBS `SH-BE-01` (Owner: Fahd). |

The existence of handoff documents does not prove tests, integrations, deployments, releases, or MVP acceptance. Require current evidence. Planning target dates are not completion evidence.

## 7. Execution sequence and gates

Follow `TASK_REGISTER.md`, `GOVERNANCE.md`, the latest Handoff and actual dependency evidence for task order and gates. Do not infer order from filenames, WBS numbering, or target dates alone.

Before starting a task:

1. Confirm its WBS ID and single human Owner.
2. Confirm predecessor tasks and mandatory gates using current evidence, not dates or informal claims.
3. Confirm required contracts, test environments, credentials, and external-service proofs are available.
4. If a prerequisite is incomplete, report the blocker against the relevant WBS ID/gate. Do not bypass it or mark it complete by assumption.

`TASK_REGISTER.md` is the Agent-facing execution register. Do not create competing task status or ownership records in module/shared context files. Spreadsheet Dashboard and Allocation Review remain optional human-facing views, not Agent workflow inputs.

## 8. Context framework map

The shared framework is organized as follows. All ten Backend and all six cross-cutting contexts listed below are present. All eight Flutter feature contexts are now available.

- `/AGENTS.md` — repository-wide agent operating rules.
- `docs/agent/START_HERE.md` — this entry point and project reference map.
- [`docs/agent/PROJECT_CONTEXT.md`](PROJECT_CONTEXT.md) — concise product and system overview.
- [`docs/agent/DOCUMENT_AUTHORITY.md`](DOCUMENT_AUTHORITY.md) — detailed source hierarchy and conflict examples.
- [`docs/agent/ARCHITECTURE_GUARDRAILS.md`](ARCHITECTURE_GUARDRAILS.md) — maintainable technical invariants extracted from Architecture v1.0.1.
- [`docs/agent/ENGINEERING_STANDARDS.md`](ENGINEERING_STANDARDS.md) — language/framework/code/test/security conventions.
- [`docs/agent/EXECUTION_WORKFLOW.md`](EXECUTION_WORKFLOW.md) — task workflow, branch/PR, and handoff protocol.
- [`docs/agent/TASK_REVIEW_WORKFLOW.md`](TASK_REVIEW_WORKFLOW.md) — pre-task Owner review, partial dependencies, post-part Agent review and recording rules.
- [`docs/agent/PR_REVIEW_WORKFLOW.md`](PR_REVIEW_WORKFLOW.md) — human reviewers (Fahd, Ramez or Amir), Agent PR review criteria, verdicts and Owner feedback.
- [`docs/agent/GITHUB_AGENT_PERMISSIONS_CHECK.md`](GITHUB_AGENT_PERMISSIONS_CHECK.md) — tool-agnostic GitHub authentication, permission preflight, and first real task write verification.
- [`docs/agent/QUALITY_GATES.md`](QUALITY_GATES.md) — acceptance and evidence requirements by gate.
- [`docs/agent/OPEN_DECISIONS.md`](OPEN_DECISIONS.md) — decision register with owner, status, and decision evidence.
- [`docs/agent/modules/README.md`](modules/README.md) — module context index and authoring guide.
- [`backend/authentication-and-otp.md`](modules/backend/authentication-and-otp.md) — Backend registration, email OTP, sign-in and password reset.
- [`backend/identity-and-access.md`](modules/backend/identity-and-access.md) — Firebase ID-token verification, application identity and authorization.
- [`backend/accounts-and-profiles.md`](modules/backend/accounts-and-profiles.md) — UserAccount, role-specific profiles and Customer default address.
- [`backend/provider-management.md`](modules/backend/provider-management.md) — Provider service, coverage and weekly schedule ownership.
- [`backend/discovery.md`](modules/backend/discovery.md) — read-only provider search, filtering, sorting and projection.
- [`backend/booking.md`](modules/backend/booking.md) — Booking lifecycle, negotiation, appointment proposals and clarification.
- [`backend/chat.md`](modules/backend/chat.md) — BookingChat ownership, Accepted-only participant chat, immutable text messages and closure.
- [`backend/shared-media.md`](modules/backend/shared-media.md) — MediaAsset lifecycle, private signed storage access and consumer-owned attachment rules.
- [`backend/notifications.md`](modules/backend/notifications.md) — device registration and direct post-commit business-event FCM delivery.
- [`backend/reviews-and-ratings.md`](modules/backend/reviews-and-ratings.md) — Review, ProviderReply, completion eligibility, and RatingSummary ownership.
- [`cross-cutting/api-client-and-contracts.md`](modules/cross-cutting/api-client-and-contracts.md) — shared HTTP envelopes, authentication headers, pagination, idempotency, and version conflicts.
- [`cross-cutting/firebase-and-security.md`](modules/cross-cutting/firebase-and-security.md) — Firebase Auth/Firestore boundaries, server authorization, Security Rules, and Emulator gate.
- [`cross-cutting/offline-and-sync.md`](modules/cross-cutting/offline-and-sync.md) — encrypted Drift cache, account isolation, freshness, drafts, explicit retry, and conflict review.
- [`cross-cutting/media-and-storage.md`](modules/cross-cutting/media-and-storage.md) — Flutter compression, private Supabase upload/download, attachment boundaries, and media cleanup.
- [`cross-cutting/design-system-and-localization.md`](modules/cross-cutting/design-system-and-localization.md) — Figma implementation, reusable components, Arabic-only RTL, and accessibility semantics.
- [`cross-cutting/testing-and-observability.md`](modules/cross-cutting/testing-and-observability.md) — Test pyramid, Firebase Emulator strategy, performance verification, structured logs, health checks, and quality evidence.
- [`flutter/authentication-and-onboarding.md`](modules/flutter/authentication-and-onboarding.md) — Flutter registration, email OTP verification, email/password sign-in and password recovery.
- [`flutter/customer-profile.md`](modules/flutter/customer-profile.md) — Customer profile, default address, privacy, profile media and offline boundaries.
- [`flutter/provider-setup.md`](modules/flutter/provider-setup.md) — Provider profile, single service, coverage governorates and recurring weekly schedule.
- [`flutter/discovery.md`](modules/flutter/discovery.md) — Read-only Provider discovery, Governorate/category filters, sorting, pagination and Provider Details.
- [`flutter/booking-and-negotiation.md`](modules/flutter/booking-and-negotiation.md) — Customer/Provider Booking flows, offers, appointments, clarification, cancellation and lifecycle UI.
- [`flutter/booking-chat.md`](modules/flutter/booking-chat.md) — Accepted-only Booking Chat, real-time participant messages, text-only composer and local unsent draft.
- [`flutter/reviews.md`](modules/flutter/reviews.md) — Customer Review after completion, one immutable Provider reply, and rating display.
- [`flutter/notifications.md`](modules/flutter/notifications.md) — Post-login Android permission, device-token lifecycle and authorized push routing.
- Additional backend, Flutter, and cross-cutting context files — load only when present and relevant to the task.
- **Task execution brief (runtime only):** assembled from the selected `TASK_REGISTER.md` record, `GOVERNANCE.md`, `QUALITY_GATES.md`, applicable module contexts, relevant open decisions and authoritative project sources. It is working context, not a separate maintained file or source of truth.
- [`GOVERNANCE.md`](GOVERNANCE.md) — shared governance and delivery milestones.
- [`CODEX_PLAYBOOK.md`](CODEX_PLAYBOOK.md) — Codex testing/review playbook.
- `docs/agent/team/<member-id>.md` — optional role/responsibility profile; do not duplicate `TASK_REGISTER.md` ownership or status.

Keep the shared core identical for all team members. Give each Agent the shared core plus only the applicable module contexts. Generate the task execution brief on demand from `TASK_REGISTER.md` and approved sources; do not create/maintain a separate file per WBS item. The Excel Dashboard and Allocation Review are optional human-facing planning views only. Update reusable derived context when an authoritative source or approved task record changes; record the source/version used. Never allow derived context to become a competing source of truth.
