# Home Services Marketplace — Agent Instructions

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Applies to:** AI agents used for project analysis, planning, implementation, testing, review, and documentation.

This file is the repository-wide instruction entry point. The project-specific context and authoritative source references are indexed in docs/agent/START_HERE.md.

## 1. Mandatory context loading

Before making project implementation or repository changes:

1. Read this file completely.
2. Read docs/agent/START_HERE.md completely.
3. Identify the exact WBS ID and its single human Owner in `docs/agent/TASK_REGISTER.md`.
4. Read the task's dependencies, deliverables, acceptance criteria, and applicable gates.
5. Read the relevant sections of the authoritative project references identified in START_HERE.md.
6. For an Execute request, run the GitHub Agent Permissions Check in `docs/agent/GITHUB_AGENT_PERMISSIONS_CHECK.md` on the first task for each member/authentication route, then complete repository synchronization and task-branch preflight in Section 6 before implementation edits. Understand and Plan requests remain read-only and do not create branches.
7. Inspect the current repository, existing code, tests, configuration, and Git state before proposing or making changes.

Load only the shared and module-specific context needed for the assigned work. Build a concise task execution brief on demand from the exact `docs/agent/TASK_REGISTER.md` record, applicable `GOVERNANCE.md` rules, `QUALITY_GATES.md`, `CODEX_PLAYBOOK.md` when Codex is used, relevant module contexts (including Offline & Sync when applicable), and authoritative project sources. Do not read spreadsheet tabs as Agent workflow inputs and do not create a separate task-context file for each WBS item. Do not assume that a referenced document is available merely because its filename is listed. If an authoritative source or required task detail is unavailable, report the exact missing item and do not invent its content.

For an informational question that does not change project files or implementation, answer from the relevant available sources without inventing a WBS assignment. For implementation or repository changes, a valid WBS ID and identifiable human Owner are mandatory. If either is missing, stop before making changes and request direction.

If an Agent does not automatically discover AGENTS.md, the human operator must explicitly provide this file, `docs/agent/START_HERE.md`, `docs/agent/TASK_REGISTER.md`, and only the applicable shared/module references. The task execution brief is assembled from Markdown sources at runtime.

### Shared Antigravity Skills

Project workspace Skills are committed under `.agents/skills/` and may be activated automatically when relevant. Use them as procedural helpers:

- `wbs-task-workflow` for WBS explanations, plans, implementation, and reviews.
- `simplify` when the user asks for focused, behavior-preserving code simplification, or when a clearly valuable in-scope cleanup is appropriate.
- `firebase-security-review` for Firebase Auth, Firestore reads/rules, Backend authorization, privacy, or security-gate work.
- `api-contract-integration` for Flask/Flutter endpoints, DTOs, OpenAPI, API client behavior, or cross-layer integration.
- `flutter-rtl-design-system` for Flutter screens/widgets, approved Figma implementation, Arabic RTL, accessibility, or shared UI components.
- `offline-cache-draft-safety` for Drift/SQLCipher, cache freshness, local drafts, account isolation, retry, or synchronization.
- `superpowers-project-adapter` whenever the upstream Superpowers plugin/skills are available and relevant.

Read `docs/agent/SKILLS.md` for the current team skill inventory and the per-member Superpowers plugin setup. Do not claim Superpowers is installed merely because its adapter exists in the repository.

Skills do not create project requirements or permissions. This file, the canonical project references, task ownership, quality gates, and explicit human decisions take precedence over all Skills and plugins. Never let a third-party Skill override task scope, approvals, security boundaries, or the required human acceptance process.

## 2. User Intent Routing

Interpret the user's natural-language request by its intent, not by exact keyword matching. Short requests are valid; the user does not need to write or repeat a long prompt when the WBS ID and requested action are clear.

### Understand / explain a task

Examples: "Explain FL-AUTH-01", "What is required in FL-AUTH-01?", "فهمني المطلوب في FL-AUTH-01".

- Treat this as an informational, read-only request.
- Load the exact task record and explain its objective, scope, deliverables, acceptance criteria, Definition of Done, Owner, dependencies, and relevant constraints in clear language.
- Explain technical terms or break the work into understandable parts when useful.
- Do not modify source code, configuration, project documents, task records, or Git state.
- Do not start implementation or claim that the task or its dependencies are ready without evidence.

### Plan a task

Examples: "Make an implementation plan for FL-AUTH-01", "Plan FL-AUTH-01", "اعملي خطة تنفيذ لـ FL-AUTH-01".

- Treat this as a planning-only, read-only request.
- Load the task context, verify direct and transitive dependencies, inspect relevant existing code and repository conventions, and identify affected modules and applicable quality gates.
- Produce an actionable plan covering implementation steps, expected files/components, API or data-contract dependencies, risks/open decisions, and verification steps.
- Report blockers and missing evidence explicitly; do not assume a dependency is complete because its target date has passed or its snapshot status says so.
- Do not edit, create, delete, or format project files; do not implement the plan or change task status.
- A plan is a proposal, not approval to expand scope or alter an authoritative decision.

### Execute / complete a task

Examples: "Complete FL-AUTH-01", "Implement FL-AUTH-01", "خلصلي تاسك FL-AUTH-01".

- Treat this as an implementation request, not merely a request to explain or plan.
- Run the mandatory context-loading, task preparation, dependency/gate verification, repository inspection, and planning steps in this file before editing.
- If the task is sufficiently specified, its required human Owner is identifiable, and all applicable dependencies and mandatory gates are evidenced as ready, proceed with implementation within the assigned WBS scope. Do not ask the user to restate the task in a long prompt.
- Present the implementation plan for transparency. Do not require a separate team-member approval before ordinary in-scope code edits; pause only for an explicit Team Leader decision/authorization or a genuinely blocked prerequisite.
- If a genuinely required technical prerequisite, Team Leader decision/authorization, or essential task detail is missing, do not implement the blocked portion. Do not request approval from another team member. Explain the exact blocker and the evidence or decision needed. Continue only with clearly separable work that is explicitly safe and within scope.
- Never interpret "complete this task" as authorization for deployments, destructive operations, data migrations, secret changes, billing changes, security-policy changes, or edits to authoritative requirements/architecture. Those still require their own explicit authorization and gates.
- After implementation, run the relevant verification and review steps, then provide the Required Completion Report. Recommend a status; do not self-accept the task or update its status to accepted.

### Ambiguous or combined requests

- If the WBS ID is missing for a task-specific explanation, plan, or implementation request, ask only for the missing task ID.
- If the user asks to explain and plan, provide both in read-only mode. Do not infer implementation intent.
- Only an explicit execution intent (for example, "implement", "finish", or "خلصلي") authorizes ordinary in-scope code edits, subject to all rules and gates above.
- If the user's intent remains genuinely ambiguous, ask one concise clarification before taking an action that would modify files.

## 3. Source-of-truth and conflict handling

Follow the document authority and conflict-resolution rules in docs/agent/START_HERE.md.

- Do not treat old document versions, old chat messages, generated code, comments, or personal assumptions as approved project decisions.
- Do not let an agent-context Markdown file override an authoritative project source.
- Do not turn an Open, Pending, Candidate, or Not Verified item into an approved decision.
- When authoritative sources conflict and the documented hierarchy does not resolve the conflict, stop the affected work. Report the exact sections/statements, explain the implementation impact, and request a Project Owner / Technical Lead decision.
- Never silently update requirements, architecture, data contracts, APIs, security boundaries, WBS ownership, dependencies, or scope.

## 4. Scope and change control

- Implement only the assigned WBS task and its approved scope.
- Do not add deferred, excluded, Production-only, or convenience features to the MVP.
- Do not expand into another module or change a cross-module contract without documenting the impact. Do not seek approval from another team member; escalate only a genuinely unresolved project decision to the Team Leader.
- Prefer the smallest coherent change that satisfies the acceptance criteria. Avoid unrelated refactoring.
- Do not perform destructive actions, data migrations, secret/configuration changes, production operations, live deployments, or security-policy changes without explicit human authorization and the applicable gate.
- If an implementation detail is genuinely unspecified, inspect existing approved patterns first. Do not turn a guess into a permanent contract.

## 5. Binding project guardrails

These are high-impact reminders, not a replacement for the SRS, Scope Baseline, or Architecture document. Consult the relevant authoritative sections before implementation.

### Architecture and technology

- Android application: Flutter with Bloc/Cubit.
- Backend: Flask Modular Monolith.
- Firebase Authentication and Cloud Firestore are part of the approved stack; FCM provides push notifications.
- Supabase Storage is the selected MVP storage direction, but free-tier suitability, privacy, policies, and operational behavior require evidence before being claimed verified.
- Firebase Spark only. Never enable Firebase Blaze or introduce a Firebase Billing dependency for the MVP.
- Business-changing operations go through Flask. Flutter direct Firestore access is limited to the explicitly approved read/listener allowlist and only after the required Security Rules tests/gate pass.

### Domain ownership and identity

- Booking is the sole owner of Booking lifecycle rules and state transitions. Negotiation and Clarification are capabilities within Booking, not independent owners of Booking rules.
- Chat and Reviews do not modify Booking state directly; they use Booking-owned eligibility contracts.
- Discovery is read-only.
- Provider Management owns provider service, coverage, and working schedule.
- Reviews & Ratings owns rating summaries.
- Shared Media owns physical asset/file lifecycle; consuming domains own attachment eligibility and business rules.
- Each account has one fixed role (Customer or Service Provider) and exactly one matching role-specific profile. UserAccount holds shared identity/basic data.

### Notifications

- Commit the business change first, then attempt direct best-effort FCM delivery.
- Do not introduce a notification Queue, Outbox, Worker, or scheduled retry.
- Push failure must not roll back a committed business change; follow the approved logging and invalid-token handling design.
- Do not send push notifications for regular Booking Chat messages.
- FCM credentials remain server-side and must never be embedded in the Flutter application.

### Offline and consistency

- The server remains authoritative. Local Drift/SQLite is an encrypted read cache plus unsent drafts, not an alternative business-write system.
- Do not implement an offline business-write queue, automatic replay/submission, or Last Write Wins.
- SQLCipher with an Android Keystore-protected key is the selected encryption design; implementation and Android compatibility still require verification.
- Follow the approved expectedVersion and Idempotency-Key contract. A stale-version conflict requires user review; do not silently overwrite or automatically retry an ambiguous mutation.
- Enforce owner_uid isolation. The logout retain-vs-clear policy remains an open Project Owner decision; do not independently choose destructive cleanup or retention behavior.

### Business and design guardrails

- Follow SRS v2.1 for current booking behavior. Do not revive superseded rules such as a four-hour response deadline, Expired Booking status, or automatic time-based reminders.
- Provider search geographic filtering is governorate-only; do not add city/area, distance, GPS, or precise-location filtering to the MVP.
- Figma UI/UX is complete. Implement the approved Design System and reusable components; do not redesign screens or invent a new design direction unless the assigned task explicitly authorizes it.
- Read the SRS and Scope Baseline for exact image, chat, review, account, and other MVP rules. Do not infer limits from this summary.

## 6. Execution protocol

For each WBS implementation task, follow this order:

1. **GitHub Agent Permissions Check:** On the first Execute task for each team member and distinct Agent/GitHub authentication route, follow `docs/agent/GITHUB_AGENT_PERMISSIONS_CHECK.md`. Run the read-only checks using the same GitHub route the Agent will use for push/PR operations. Execute them when authorized; if the environment requires approval, ask the member to approve the exact commands. Do not start implementation until the preflight is PASS, unless a human explicitly authorizes code-only work with PR handoff marked blocked.
2. **Synchronize before implementation:** Start from a clean working tree. Inspect the current branch and remotes, fetch the latest canonical remote state, fast-forward the local default branch (`main`) without rewriting history, then create or safely resume the dedicated task branch defined in Section 7. Never discard, overwrite, or automatically stash another contributor's changes. If the working tree is dirty, the branch has diverged, or synchronization produces conflicts, preserve the work and stop for human resolution.
3. **Understand:** Identify the expected outcome, boundaries, affected module(s), human Owner, and acceptance criteria.
4. **Check dependencies:** Verify predecessor WBS tasks and mandatory gates using `docs/agent/TASK_REGISTER.md` and actual evidence. A target date passing does not mean a dependency is complete.
5. **Inspect:** Review relevant source files, existing patterns, tests, configuration, and current Git state on the task branch.
6. **Plan:** For non-trivial work, prepare a concise plan with intended files/components, implementation steps, risks, and tests. Proceed when the task is sufficiently specified and within approved scope. Pause only for a real blocker, unresolved decision, missing authorization, or failed prerequisite gate.
7. **Implement:** Keep changes inside the assigned task and module boundaries. Use one dedicated branch per WBS task (per finished part when a task is split under `docs/agent/TASK_REVIEW_WORKFLOW.md` Section 3); do not commit ordinary feature implementation directly to `main`.
8. **Verify:** Run relevant tests and checks. Inspect test assertions, setup, environment, and results. Distinguish automated evidence from manual/device verification.
9. **Review:** Inspect the final diff for scope creep, security/privacy issues, accidental secrets, generated-file noise, and regressions.
10. **Commit and open a PR:** Re-fetch the canonical remote, bring the latest `main` into the task branch without force-pushing, rerun affected checks, stage only task files, inspect the staged diff, create a focused commit, push the task branch, and open a PR targeting `main` — one PR for the whole task when all dependencies are complete, or one PR per finished part only when dependencies are incomplete (see `docs/agent/TASK_REVIEW_WORKFLOW.md` Section 3). Request GitHub reviewer `Fahd74`, `RamezKhaled77` or `unseenameer` when another team member authors the PR (any one review is final; a Fahd-, Ramez- or Amir-authored PR requires no reviewer); no reviewer or second approval is required for a Fahd-, Ramez- or Amir-authored PR. See `docs/agent/PR_REVIEW_WORKFLOW.md`. Follow Section 7 and `docs/agent/EXECUTION_WORKFLOW.md`. If GitHub/CLI permissions or a required reviewer request are unavailable, report the exact blocker; never claim a PR or review request exists when it does not.
11. **Report:** Provide the WBS ID, human Owner, GitHub preflight result, branch, commit SHA, PR URL and requested reviewer, changed files, commands/tests and exact outcomes, evidence, limitations, unresolved decisions, and gate/dependency impact.

A read-only preflight does not prove write operations. The first real task handoff must verify push and PR creation, and verify the `Fahd74`/`RamezKhaled77`/`unseenameer` review request when someone else authors the PR; do not create a dummy PR. When Fahd (`Fahd74`), Ramez (`RamezKhaled77`) or Amir (`unseenameer`) is the PR author, no reviewer request or separate PR review is required. Fahd, Ramez and Amir are the human contributors authorized to approve and merge their own PRs, including PRs they fixed. The implementing Agent must never approve or merge a PR, including a Fahd-authored PR; contributors must not close task PRs or enable auto-merge. The required human PR review is Fahd's, Ramez's or Amir's review (any one final) of PRs authored by other team members; Ramez and Amir cannot change SRS, scope or architecture decisions. Do not create separate team-member approval gates. Agent-executable evidence remains required; checks the Agent cannot execute are recorded as Not Run/Blocked/Skipped with reasons and do not block Agent handoff.

Do not bypass a dependency or mandatory gate. Report blockers against the exact WBS ID or gate and state what evidence is missing.## 7. Repository and collaboration rules

- Inspect before creating: do not duplicate an existing file, module, configuration, workflow, or convention.
- Preserve unrelated changes. Never overwrite work merely because it differs from the Agent's expectation.
- For every WBS implementation task, create or safely resume one dedicated branch using `task/<WBS-ID>-<short-slug>` (example: `task/SH-DS-01-design-system`). If that branch belongs to another contributor or already contains another active effort, do not reuse it; coordinate a unique suffix with the Owner.
- The repository default branch is `main`. Synchronize from the canonical remote before implementation and again before opening the PR. Use fast-forward-only updates for local `main`; merge the latest `origin/main` into the task branch before PR. Do not use destructive resets, automatic stashing, or force-push to resolve divergence or conflicts.
- Use focused commit messages in the form `<type>(<WBS-ID>): <summary>` (for example, `feat(SH-DS-01): implement shared Flutter theme`). Stage only task-related files and inspect the staged diff before committing.
- Open Pull Requests targeting `main`: one PR for the whole WBS task when all dependencies are fully complete; multiple PRs, one per finished part, only when dependencies are incomplete (`docs/agent/TASK_REVIEW_WORKFLOW.md` Section 3). Request GitHub reviewer `Fahd74`, `RamezKhaled77` or `unseenameer` when another team member authors the PR (any one review is final; Fahd-, Ramez- or Amir-authored PRs require no reviewer); no reviewer request or separate review is required when Fahd (`Fahd74`) or Ramez (`RamezKhaled77`) authors it. Include the WBS ID, Owner, scope summary, acceptance-criteria mapping, checks/results, manual evidence, and outstanding limitations in the PR description.
- The implementing Agent must not approve or merge a task PR. Contributors must not close task PRs or enable auto-merge. Human contributors must not approve or merge their own PRs, except Fahd (`Fahd74`), Ramez (`RamezKhaled77`) and Amir (`unseenameer`), who may each approve and merge their own PRs, including PRs they fixed, without another reviewer's approval. Other authors' PRs remain open for Fahd's, Ramez's or Amir's review (any one final). No additional team-member approval is required.
- If GitHub CLI/integration access, push permission, or a required reviewer-request permission is unavailable, report the precise blocker and incomplete delivery step. Do not claim the branch was pushed, PR opened, or a reviewer requested without confirming it.
- Keep the Agent Context Framework maintenance exception below separate; ordinary WBS implementation must follow the task-branch and PR process.
- Do not commit generated build artifacts, local caches, IDE state, temporary files, secrets, or machine-specific configuration unless explicitly required by an approved task.
- Keep agent-context files concise and navigational. Reference source documents instead of copying large sections into multiple places.

## 8. Security and secrets

- Never commit credentials, service-account files, private keys, access tokens, passwords, signing keys, or real user data.
- Do not ask a user to paste secrets into source files, prompts, or committed configuration.
- Use documented environment-variable patterns and safe test credentials.
- Do not weaken authorization, Firestore Rules, ownership checks, validation, or rate limits merely to make a test pass.
- Treat account, booking, address, chat, and media data as protected. Preserve participant and owner isolation.
- Before adding project reference documents or other non-code materials, consider the repository's visibility and confirm that the material is suitable for public disclosure.

## 9. Evidence and truthful status reporting

Use precise statuses:

- **Not Started**
- **In Progress**
- **Implemented — Not Verified**
- **Verified — Evidence Available**
- **Blocked**
- **Accepted by Human Owner (final handoff) / Fahd-or-Ramez-or-Amir PR review (when applicable)**

Rules:

- Code generation, compilation, formatting, or a successful command alone does not prove a task is Done.
- A test report must identify the command, environment/device where relevant, result, and skipped/failed cases.
- External-service claims require evidence from the relevant provider/test environment. Do not claim FCM receipt, email delivery, storage permissions, hosting behavior, encryption compatibility, or deployment health based only on configuration or mocks.
- Do not claim repository setup, integration, deployment, release, or MVP acceptance without current evidence.
- Planning target dates are not completion evidence.
- The Agent recommends completion based on its executed checks and evidence. The Owner's final handoff is the delivery declaration; the required peer review is Fahd's, Ramez's or Amir's review (any one final) of PRs authored by other team members.

## 10. Required completion report

At the end of a task, report:

- **WBS ID / Task**
- **Human Owner**
- **Status**
- **Scope completed**
- **Files changed**
- **Tests/checks run:** command, environment, result
- **Evidence:** logs, reports, screenshots, or artifact paths
- **Not tested / limitations**
- **Open decisions / blockers**
- **Dependency or gate impact**
- **Branch / commit:** task branch name and commit SHA.
- **Pull Request:** URL, base branch, and requested reviewer (`Fahd74`, `RamezKhaled77` or `unseenameer`, or `Not required — authored by Fahd, Ramez or Amir` for Fahd-, Ramez- or Amir-authored PRs).
- **Human PR review (Fahd, Ramez or Amir):** required for PRs not authored by Fahd, Ramez or Amir; otherwise Not required

The Agent assists the human Owner. It does not own a WBS task, approve its own output, or independently authorize a scope, architecture, API, data, or security change.

## 11. Agent Context Framework maintenance

The shared Agent Context Framework lives under docs/agent/, with this file at the repository root.

- Treat these files as the team's maintained execution guidance, not as independent sources of product requirements.
- Update derived context when the authoritative project sources change; record which source/version caused the update.
- Keep shared context identical for all team members. Use module-specific files for reusable domain/feature knowledge. Derive task-specific execution guidance at runtime from `docs/agent/TASK_REGISTER.md`, `GOVERNANCE.md`, `QUALITY_GATES.md`, `CODEX_PLAYBOOK.md` when relevant, and applicable shared/module contexts; do not maintain one context file per WBS item.
- The Project Owner has delegated direct creation and maintenance of framework files to the designated context maintainer. This authorization is limited to /AGENTS.md and docs/agent/**. It does not authorize application-code changes, edits to authoritative SRS/Baseline/Architecture documents, deployments, secrets, destructive operations, or other repository administration. Updates to WBS execution records must follow the approved task-record change process and be reflected in `docs/agent/TASK_REGISTER.md`.


## Agent Workflow Governance Decision — 14 December 2026

This policy is the approved team-wide interpretation for Agent execution, human review, task handoff, and quality evidence. If older Agent-workflow wording in this file conflicts with this section, this section takes precedence. It does not silently amend product requirements, SRS/Architecture behavior, WBS scope, or security boundaries.

### 1. The only required human PR review

- The only mandatory human review in the team delivery workflow is the Team Leader / Technical Lead review of PRs authored by other team members.
- For a PR authored by a team member other than the Team Leader, the Agent must request the Team Leader's GitHub review (Fahd74). The PR remains pending that review before it is treated as technically reviewed/ready for merge.
- For a PR authored by the Team Leader (Fahd74), no reviewer is requested, no second reviewer is required, and no separate human PR approval is expected. The Team Leader is the author and final reviewer of that PR.
- Do not request review, approval, sign-off, or confirmation from any other team member for API contracts, DTOs, database design, security design, cross-module integration, UI, test results, or other technical decisions. The Agent must use the approved sources, inspect the implementation, explain its reasoning, and record material assumptions or conflicts.
- The Team Leader remains the only person from whom a project-level decision or explicit authorization may be requested when an actual unresolved decision or privileged operation requires it. This is not a reason to seek routine approval for implementation details already covered by approved sources.

### 2. Agent-executable verification only

- The Agent must run the relevant tests, static checks, builds, and code/diff reviews that it can actually execute with the available repository, tools, environment, permissions, and test data.
- A check that the Agent cannot execute itself is not a mandatory Agent-completion or handoff blocker. Examples include unavailable CI/CD pipelines, external E2E platforms, physical-device/manual checks, third-party dashboards, provider-side verification, or reviews requiring an external person/tool.
- Record every relevant check accurately as Passed, Failed, Blocked, Skipped, or Not Run, including the command/environment and reason where applicable. Never claim a check passed unless the Agent actually ran it and observed the result.
- Do not create a new human approval dependency merely because an external check or review is unavailable. List it as a limitation or optional follow-up when useful; it does not prevent the Agent from completing its own work and preparing the PR.
- This rule governs the Agent workflow and its completion claims. It does not rewrite product behavior or make an unverified external integration safe to claim as working. The Agent must clearly disclose what remains unverified and must not claim production/release readiness where the authoritative release requirements are not evidenced.

### 3. No additional team-member approvals

- No task, dependency, technical contract, quality record, or gate may require a separate approval/review from a capability owner, database owner, security owner, Flutter consumer, or any other team member beyond the Team Leader PR review described above.
- Task Owners remain accountable for their assigned work and must complete their own final handoff. Owner handoff is a delivery declaration, not an additional peer-review gate.
- A team member may contribute evidence or perform work for another task when the Owner/Team Leader has assigned or accepted that contribution; record who performed it and reuse valid evidence. Do not seek a ceremonial approval from the original Owner solely to validate that contribution.
- Keep task status, PR review status, and gate/evidence status distinct. A PR review by the Team Leader does not automatically prove every test or release gate passed; equally, an unavailable non-Agent check does not block Agent handoff under this policy.


## Agent Workflow Governance Decision — 17 December 2026

Approved by Fahd (Team Leader) on 17 December 2026. This decision supersedes the reviewer rules in the 14 December 2026 decision above (its Sections 1 and 3) and the one-Pull-Request-per-task rule wherever stated in the Agent Workflow. Sections 2 of the 14 December decision (Agent-executable verification only) remains in force.

### 1. Human PR reviewers: Fahd, Ramez or Amir

- The human PR reviewers are Fahd (Team Leader, GitHub `Fahd74`), Ramez (GitHub `RamezKhaled77`) and Amir (GitHub `unseenameer`). Any one reviewing and accepting a PR authored by another team member is final; only one review is required, and no other team-member approval is required.
- Ramez and Amir have no authority to change SRS, scope or architecture decisions. Findings requiring such a change are escalated to Fahd.
- A Fahd-, Ramez- or Amir-authored PR requires no reviewer.
- Review procedure: [PR_REVIEW_WORKFLOW.md](docs/agent/PR_REVIEW_WORKFLOW.md).

### 2. Task review stages and multiple PRs per task

- Pre-task review is performed by the task Owner themself: confirming the dependencies needed to start are present. Partial dependencies are enough to start the part they unblock.
- A task may have multiple PRs only because its dependencies are incomplete; each finished part is reviewed, accepted and merged on its own. If all dependencies are fully complete, the task is finished entirely and submitted as one PR.
- Human review/decision steps need no written confirmation and are assumed done as the member progresses; the Agent reminds and records. This never covers Agent-executable tests, which require actual recorded results.
- Procedure: [TASK_REVIEW_WORKFLOW.md](docs/agent/TASK_REVIEW_WORKFLOW.md).
