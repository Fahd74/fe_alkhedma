# Home Services Marketplace — Execution Workflow

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Audience:** Human task Owners, Technical Lead, AI Agents and contributors.

> This is the operational procedure for Agent execution across Antigravity, Codex, OpenCode, and other coding Agents. The tool-agnostic GitHub identity and permission preflight is defined in [GITHUB_AGENT_PERMISSIONS_CHECK.md](GITHUB_AGENT_PERMISSIONS_CHECK.md). WBS records and task-level acceptance are read from [TASK_REGISTER.md](TASK_REGISTER.md); shared team rules and milestones from [GOVERNANCE.md](GOVERNANCE.md); quality evidence from [QUALITY_GATES.md](QUALITY_GATES.md); Offline details from [the Offline & Sync context](modules/cross-cutting/offline-and-sync.md); and Codex usage from [CODEX_PLAYBOOK.md](CODEX_PLAYBOOK.md). The original Task Board workbook is not an Agent workflow dependency. This document does not reassign Owners, create WBS tasks, change dependencies, or approve implementation.

## 1. Non-negotiable execution principles

- Every implementation task must have one exact WBS ID and exactly one human Owner.
- The human Owner remains accountable for scope, implementation quality, Agent-executable tests, fixes, evidence and final handoff. Owner handoff is not a peer-review gate.
- An AI Agent is an execution assistant, not a WBS Owner and not an approver.
- The human PR reviewers are Fahd (Team Leader), Ramez (`RamezKhaled77`) and Amir (`unseenameer`); any one reviewing a PR authored by another team member is final. Fahd-, Ramez- and Amir-authored PRs require no reviewer. Ramez and Amir cannot change SRS, scope or architecture decisions. No other team-member review or approval is required; see [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md) and the Governance Decision sections below.
- Do not misrepresent missing evidence. Run all relevant checks the Agent can execute; checks unavailable to the Agent are recorded as Not Run/Blocked/Skipped and do not block Agent handoff under the approved Agent Workflow Governance Decision.
- A target date passing is not proof that a task or dependency is complete.
- Do not mark a task Done/Accepted based only on generated code, file existence, a commit, a build, or one successful command.
- Use `TASK_REGISTER.md` for WBS records. Its status and planning dates are a dated snapshot unless explicitly updated through the approved process; verify actual artifacts and evidence before relying on status.

## 2. Agent entry and context loading

Before making project changes, the Agent must:

1. Read repository-root `AGENTS.md`.
2. Read `docs/agent/START_HERE.md`.
3. Read `DOCUMENT_AUTHORITY.md` before resolving a requirements/scope/architecture interpretation or conflict.
4. Read the relevant portions of `PROJECT_CONTEXT.md`, `ARCHITECTURE_GUARDRAILS.md`, and `ENGINEERING_STANDARDS.md`.
5. Read `TASK_REGISTER.md`, locate the exact WBS ID, and identify its single human Owner.
6. Read the exact WBS row and extract its task title, Owner, dependencies, deliverable, acceptance criteria, Definition of Done, start gate, Codex support, planning target date, and status.
7. Read only applicable Markdown references: `GOVERNANCE.md` for shared rules/milestones; `QUALITY_GATES.md` for gate evidence; `modules/cross-cutting/offline-and-sync.md` for Offline behavior; `CODEX_PLAYBOOK.md` when using Codex; and relevant module/API contexts for capability details. Do not read spreadsheet tabs as workflow inputs.
8. Read the relevant authoritative SRS, Scope Baseline, Architecture and applicable shared Agent guidance.
9. Use `docs/agent/modules/README.md` to select only the Backend, Flutter and cross-cutting module contexts relevant to the task.
10. Assemble the temporary task execution brief described in Section 2.1; do not search for or create a separate task-specific Markdown file.
11. Inspect the actual repository structure, Git status, tests, manifests, existing patterns, environment templates and current branch before editing.

For an informational question that does not change project files, answer from relevant sources without inventing a WBS assignment. For implementation, tests, or repository changes, a valid WBS ID and named human Owner are mandatory. If either is missing or cannot be verified, stop before changing code and request direction.


### 2.1 Build the task execution brief on demand

Do not maintain a separate task-context file for each WBS item. `TASK_REGISTER.md` already contains the complete task register, while the reusable governance, quality, cross-cutting and module contexts contain the shared knowledge that applies across tasks. Combine the relevant pieces when work begins.

For the selected WBS task, create a concise brief in the current Agent prompt/session using this sequence:

1. **Extract the task record.** Use the exact WBS record in `TASK_REGISTER.md` for WBS ID, title, workstream, single human Owner, dependencies, deliverable, acceptance criteria, Definition of Done, start gate, status, and Codex-support guidance. Record target dates as planning targets only.
2. **Read relevant Markdown references selectively.** Consult `GOVERNANCE.md` for shared governance/milestones; `QUALITY_GATES.md` for entry/exit evidence; the Offline & Sync module context for local persistence/drafts/conflicts; `CODEX_PLAYBOOK.md` for Codex work; and the relevant module contexts for API/capability details. Do not load unrelated references.
3. **Select reusable module knowledge.** Use `docs/agent/modules/README.md` to choose the relevant Backend module(s), Flutter feature(s), and cross-cutting context(s). A task may need multiple contexts; load only those that materially apply.
4. **Apply authoritative rules.** Read the relevant SRS and Scope Baseline sections for behavior/scope, Architecture sections for technical design, and the relevant Open Decisions, Engineering Standards, Execution Workflow, and Quality Gates entries.
5. **Check dependencies and gates.** Verify predecessor completion and required evidence from actual artifacts/status, not a target date, assumption, or informal statement.
6. **Compose the brief.** Include only:
   - Task objective and WBS identity / human Owner.
   - Deliverable, acceptance criteria, and Definition of Done.
   - In-scope / out-of-scope boundaries.
   - Dependencies and applicable gate state, including missing evidence.
   - Relevant module/domain ownership and approved technical constraints.
   - Open decisions, unverified assumptions, blockers, and approval needs.
   - Intended inspection areas, implementation sequence, tests, and evidence for handoff.

**Do not persist or duplicate it as another project file.** It is working context for the active execution only. `TASK_REGISTER.md` is authoritative for Agent-facing WBS task-record fields; `GOVERNANCE.md` controls shared team execution rules; canonical SRS/Scope/Architecture documents remain authoritative for requirements, scope and technical design; module contexts remain reusable guidance. The generated brief cannot approve a decision, alter task scope, reassign an Owner, change dependencies, or accept a task.

If a task record or required source is incomplete, inconsistent, or unavailable, report the exact missing information and stop only the affected work. Never invent acceptance criteria, contracts, technical behavior, dependencies, or status. Rebuild the brief when `TASK_REGISTER.md`, approved project sources, task assignment, or dependency evidence changes.

## 3. Task readiness / pre-flight

This checklist is the basis of the Owner's pre-task review in [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 2, including partial dependencies and the Ready / Ready — partial / Blocked verdicts.

A task is ready to start only when the Agent/Owner can identify:

- WBS ID and exact task title.
- Single human Owner.
- Required deliverable(s).
- Acceptance criteria and Definition of Done.
- All predecessor tasks and current completion evidence.
- Applicable API, Firestore Security, External Services, Offline or Release gates.
- Relevant module ownership and cross-domain contracts.
- Available environment, tools, test data and safe credentials.
- Any explicit approval required for the proposed change.

### 3.1 Dependency verification

Read the Dependencies field in `TASK_REGISTER.md`, then verify each predecessor with current evidence:

- Do not infer completion from a date or dashboard target.
- Do not infer completion from a teammate's informal statement if the task's evidence is missing.
- Check the dependency's required deliverable and acceptance criteria.
- Confirm the consuming integration gate has passed before integrating against it.
- If blocked, report the exact dependency/gate and missing evidence. Work on independent tasks may continue if it does not depend on the blocked item.

### 3.2 GitHub Agent Permissions Check

This preflight applies to the **first Execute task for each team member and each distinct Agent/GitHub authentication route**. Repeat it after an account, token, GitHub App, integration, platform, or repository-access change, and after any permission failure. Understand and Plan requests remain read-only.

Follow [GITHUB_AGENT_PERMISSIONS_CHECK.md](GITHUB_AGENT_PERMISSIONS_CHECK.md). The procedure applies to Antigravity, Codex, OpenCode, or another Agent:

1. Identify the exact GitHub CLI, native connector, GitHub App, or API route that will perform the eventual push and PR operations. Do not treat a separate local CLI login as proof of a platform connector's identity.
2. When the Agent has an authorized terminal/tool, execute the read-only commands in the guide in their listed order. If the terminal/tool requires human approval, ask the member to approve the exact commands and explain that they inspect CLI availability, authentication identity, repository access, and the default branch only.
3. For GitHub CLI, run `gh --version`, `gh auth status --active --hostname github.com`, `gh api user --jq .login`, and `gh repo view Fahd74/Fe-Alkhedma --json nameWithOwner,viewerPermission,defaultBranchRef --jq '{repository: .nameWithOwner, permission: .viewerPermission, defaultBranch: .defaultBranchRef.name}'` in that order.
4. Confirm the intended user identity, repository `Fahd74/Fe-Alkhedma`, default branch `main`, and effective repository permission `WRITE`, `MAINTAIN`, or `ADMIN`. Confirm Fine-grained PAT / GitHub App permissions as described in the guide: Contents read/write, Pull requests read/write, Metadata read-only.
5. If checks cannot run or required evidence is missing, ask the member to connect the correct account or grant the minimum repository-scoped permission. Never request or expose a token. Mark the preflight PARTIAL/BLOCKED and do not start implementation unless a human explicitly authorizes code-only work with PR handoff blocked.
6. Record platform/auth route, login, repository permission, default branch, result and any non-secret error in the runtime Task Execution Brief. Do not store credentials in the repository.

A read-only preflight is not proof of write success. Do not create a dummy PR or test branch. The first real WBS handoff must verify branch push and PR creation, and verify the `Fahd74`/`RamezKhaled77`/`unseenameer` review request when another member authors the PR; see Section 5.2 and the guide.

### 3.3 Repository synchronization and task-branch preparation

This procedure applies to **Execute** requests for WBS implementation tasks. Understand and Plan requests remain read-only and must not create branches or change Git state.

1. Inspect `git status --short`, `git branch --show-current`, and configured remotes. The working tree must be clean before switching branches or synchronizing. Identify and preserve all existing changes; do not run `git reset --hard`, `git clean`, automatic stash, or overwrite another contributor's work.
2. Fetch the latest canonical remote state (normally `git fetch origin --prune`). Confirm the repository default branch is `main`.
3. Fast-forward local `main` only (for example, `git switch main` then `git pull --ff-only origin main`). If local `main` has diverged or cannot fast-forward, stop and report the state; never reset it to the remote.
4. Create or resume the dedicated branch `task/<WBS-ID>-<short-slug>` from the updated `main` (example: `task/SH-DS-01-design-system`). Reuse an existing branch only when it is clearly the same task and current Owner's work. If it belongs to another contributor, coordinate a unique suffix with the Owner instead of taking it over.
5. If resuming an existing task branch, fetch again and merge the latest `origin/main` into it while the working tree is clean. Resolve only straightforward conflicts with clear evidence; stop for human help on requirements, API, data, architecture, or security conflicts.
6. Record the starting branch and synchronized base commit in the task brief. Re-check the remote before the final PR step; synchronization reduces but cannot guarantee zero merge conflicts.

## 4. Task execution lifecycle

### Stage 1 — Understand

- Restate the desired outcome in terms of the acceptance criteria.
- Identify affected Flutter feature(s), Backend module(s), API contracts, data collections, Security Rules, local storage and external services.
- Confirm what is explicitly out of scope.
- List assumptions and distinguish supported facts from implementation proposals.
- Identify whether the change is within one module or crosses module/security/API boundaries.

### Stage 2 — Plan

For non-trivial work, prepare a concise plan including:

- Files/components expected to change.
- Relevant domain and integration boundaries.
- Implementation steps in dependency order.
- Tests to add/run.
- Risks and rollback/recovery considerations where applicable.
- Open decisions and gates.

Proceed if the task is sufficiently specified, prerequisites pass, and the work is within approved scope. Pause only for a real blocker, unresolved decision, missing authorization, or failed prerequisite gate.

### Stage 3 — Inspect and implement

- Complete the GitHub Agent Permissions Check for the member/authentication route when required by Section 3.2, then synchronize the repository and prepare the task branch using Section 3.3 before the first implementation edit.
- Inspect existing code and follow repository conventions.
- Prefer a minimal cohesive change; avoid unrelated refactoring.
- Keep changes scoped to the assigned WBS and module.
- Keep presentation, application/state, domain and data/integration layers separate on Flutter.
- Keep Flask controllers thin and place invariants in the owning Domain/Application Service.
- Use adapters for Firebase, FCM, email, storage and other infrastructure providers.
- Do not bypass Backend for business writes.
- Do not change API/data/security contracts or module ownership without documenting the impact. Escalate only genuinely unresolved project decisions to the Team Leader; do not seek approval from other team members.
- Do not add deferred/Production-only scope.
- Keep secrets and private user data out of source control and logs.

### Stage 4 — Verify

Run the relevant checks required by the task, which may include:

- Formatting and static analysis.
- Flutter unit/widget tests.
- Flask domain/unit/API tests.
- Firestore Emulator positive/negative Security Rules tests.
- API/OpenAPI contract validation.
- Transaction, concurrency, idempotency and expectedVersion conflict tests.
- Offline cache/draft/migration/encryption/UID-isolation tests.
- Integration/E2E tests in a non-production environment.
- Physical Android device, permission, FCM receipt, network-switching or storage checks.
- 25-user non-production performance tests.

For every check, record the exact command, environment/toolchain, exit/test result, skipped cases, failures and evidence location. If an environment/device/credential is unavailable, mark that verification Not Run/Blocked. Do not substitute a mock test for the corresponding live/physical evidence.

### Stage 5 — Review the diff

Before handoff:

- Inspect the complete diff and changed-file list.
- Check for scope creep, wrong Domain ownership, contract drift and accidental API/schema changes.
- Check security, role/participant authorization, owner_uid isolation and data exposure.
- Check that no secret, credential, test export, personal data, local database, build artifact or machine-specific file was added.
- Check no new billing dependency, queue/outbox/worker, offline mutation replay or other prohibited behavior was introduced.
- Check relevant tests still cover positive, negative, error, conflict and edge cases.
- Explain any intentionally skipped tests and outstanding risk.

### Stage 6 — Commit and open a Pull Request

After implementation, verification and diff review:

- Re-fetch the canonical remote and merge the latest `origin/main` into the task branch. Do not force-push or rewrite shared history. If conflicts arise in requirements, API, data, architecture or security-sensitive files, stop for human resolution.
- Re-run the relevant checks after the merge, especially checks affected by changed base files.
- Stage only files belonging to this WBS task; inspect the staged diff before creating a focused commit. Use `<type>(<WBS-ID>): <summary>` for the commit message.
- Push the task branch to GitHub and open a PR targeting `main` — one PR for the whole task when all dependencies are complete, or one PR per finished part only when dependencies are incomplete ([TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 3). The PR title must identify the WBS ID. Its description must include the Owner, scope summary, acceptance-criteria mapping, test commands/results, manual/device evidence, and unresolved limitations.
- Request GitHub reviewer `Fahd74`, `RamezKhaled77` or `unseenameer` on every WBS task PR authored by another team member and verify the request (any one review is final; Fahd-, Ramez- or Amir-authored PRs require no reviewer). A Fahd-, Ramez- or Amir-authored PR requires no reviewer or separate PR approval. See [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).
- Open the PR when the Agent's own implementation, self-review, and executable checks are complete. External or otherwise non-Agent-executable checks are optional/unverified limitations; they do not require a Draft PR or block handoff. Never claim unrun checks passed.
- If GitHub CLI/integration access, branch push permission, or a required reviewer-request permission is unavailable, report exactly which step could not be completed. Do not report a PR as created until its URL is confirmed.
- The implementing Agent must not approve or merge any PR. Contributors must not close task PRs or enable auto-merge. Fahd (`Fahd74`), Ramez (`RamezKhaled77`) and Amir (`unseenameer`) may each approve and merge their own PRs, including PRs they fixed, without a second reviewer. Other contributors' PRs remain open for Fahd's, Ramez's or Amir's review (any one final); no other team-member approval is required.

### Stage 7 — Owner handoff, PR review and status recording

- The Agent completes all in-scope implementation, self-review, and applicable checks it can actually execute, records their exact results, and prepares the handoff report.
- The task Owner's final handoff and PR submission records **Accepted by Human Owner**. This is the Owner's delivery/acceptance event, not a separate review or approval request.
- The required human PR review is Fahd's, Ramez's or Amir's review (any one final) of a PR authored by another team member, following [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md). A Fahd-, Ramez- or Amir-authored PR has no reviewer request and no separate PR review; a Fahd-, Ramez- or Amir-authored PR requires no reviewer.
- No capability owner, dependency owner, task Owner, peer, or other teammate provides an additional technical sign-off. Escalate a genuinely unresolved project-level decision only to the Team Leader.
- If the reviewer (Fahd, Ramez or Amir) requests changes on a member-authored PR, address the findings on that same PR, rerun affected Agent-executable checks, and update the PR.
- Checks/reviews the Agent does not execute are optional and non-blocking for Agent completion and PR handoff. Record them as Not Run / Not Available / Not Verified with the reason; never claim they passed.
- Keep the three status dimensions separate:
  - **Task status:** Not Started, In Progress, Implemented — Not Verified, Verified — Evidence Available, Blocked, Accepted by Human Owner.
  - **PR review status:** Not Required (Fahd-, Ramez- or Amir-authored), Pending Review (Fahd, Ramez or Amir), Changes Requested, Accepted by Review, Merged.
  - **Gate status:** Not Satisfied, Partially Satisfied, Not Verified, Gate Satisfied. Gate Satisfied requires its defined technical artifacts and actual evidence; it is not a human approval.
- A PR review does not automatically satisfy a technical gate, and an unavailable non-Agent check does not block Agent handoff. Do not claim production/release readiness without its applicable evidence.

## 5. Branch, commit and pull-request discipline

### 5.1 One task branch per WBS

- The repository default branch is `main`; the canonical remote is normally `origin`. Verify both in the current checkout rather than assuming the local branch is current.
- Start each Execute request with a clean working tree. Inspect existing changes and preserve them; never discard, overwrite or automatically stash another contributor's work.
- Fetch the latest remote state before implementation. Fast-forward local `main` only (`git pull --ff-only origin main`); if it diverged, stop and report instead of resetting.
- Create or safely resume one dedicated branch per WBS using `task/<WBS-ID>-<short-slug>`, for example `task/SH-DS-01-design-system`. Do not reuse another contributor's branch. Coordinate a unique suffix if the normal branch name is already owned by someone else.
- Before opening the PR, fetch again and merge the latest `origin/main` into the task branch. If conflicts occur, preserve both sides and resolve only when the intended result is unambiguous. Escalate requirements, API, data, architecture or security conflicts to the human Owner/Technical Lead.
- Do not use destructive resets, automatic stash, force-push, or history rewriting as a shortcut. This procedure reduces conflicts but cannot guarantee none will occur.

### 5.2 Commit and PR requirements

- Stage only files in the assigned WBS scope; inspect `git diff --cached` before committing. Do not use a blanket `git add .` when unrelated or untracked files may exist.
- Use focused commit messages in the form `<type>(<WBS-ID>): <summary>`, such as `feat(SH-DS-01): implement shared Flutter theme`.
- Push the task branch and open a Pull Request targeting `main` — one PR for the whole task when all dependencies are fully complete; multiple PRs, one per finished part, only when dependencies are incomplete ([TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 3). Use a title that starts with the WBS ID, e.g. `SH-DS-01: Implement the shared Flutter Design System`.
- The PR description must identify the Owner, summarize the implemented scope, map acceptance criteria to the implementation, list Agent-executed checks with exact outcomes, and disclose any non-Agent-executed manual/device checks as optional limitations or follow-ups.
- Request GitHub reviewer `Fahd74`, `RamezKhaled77` or `unseenameer` on every WBS task PR authored by another contributor and verify the reviewer is actually listed (any one review is final; Fahd-, Ramez- or Amir-authored PRs require no reviewer). No reviewer request is required for a Fahd-, Ramez- or Amir-authored PR.
- Open the PR when applicable Agent-executable checks are complete and accurately reported. A check the Agent cannot execute does not require a Draft PR or block handoff; disclose it as Not Run / Not Verified.
- If GitHub CLI/integration access or permissions are missing, report the exact incomplete action. Never claim push, PR creation, or reviewer assignment without confirmation.
- The implementing Agent must not approve or merge an implementation PR. Contributors must not close task PRs or enable auto-merge. Only the humans Fahd, Ramez and Amir may approve and merge their own PRs, including PRs they fixed; other contributors must leave theirs open for Fahd's, Ramez's or Amir's review and approval (any one final) before a human maintainer merges them.

### 5.3 Agent Context Framework maintenance exception

The Project Owner has explicitly delegated direct creation and maintenance of `/AGENTS.md` and `docs/agent/**` to the designated context maintainer. Within that narrow scope, new/updated framework files may be committed directly to the configured default branch without waiting for per-file review.

This exception is only for Agent Context Framework files. It does **not** authorize:

- Application/backend code or tests outside the framework.
- Changes to canonical SRS, Scope Baseline, Architecture, `TASK_REGISTER.md`, `GOVERNANCE.md`, Handoff or README sources.
- Data migrations, secrets/configuration changes, production operations or deployments.
- Destructive repository operations, force pushes, branch protection changes or unrelated administration.

Do not generalize the framework direct-commit permission to ordinary WBS implementation.

## 6. Human collaboration and escalation

- One Owner per WBS task; no Buddy/shared ownership assignment.
- Team members report blockers against the exact dependency/WBS/gate promptly.
- Fahd is Technical Lead; the requested GitHub reviewer on a WBS task PR authored by another member is Fahd (`Fahd74`), Ramez (`RamezKhaled77`) or Amir (`unseenameer`), any one review final. Cross-module and security changes require particular technical scrutiny, and any SRS/scope/architecture decision remains Fahd's. Fahd's, Ramez's and Amir's own PRs do not require a separate PR reviewer; Fahd's, Ramez's and Amir's PRs require no reviewer.
- The Owner is responsible for final handoff of the assigned work. A PR authored by another team member remains pending Fahd's, Ramez's or Amir's review; a Fahd-, Ramez- or Amir-authored PR has no separate review requirement.
- Ask for a Project Owner decision when product scope, an unresolved policy, or a cross-source conflict affects implementation.
- Do not request a separate technical sign-off for architecture, module ownership, shared contracts, database/security boundaries, or shared infrastructure. Escalate a genuinely unresolved project-level decision to the Team Leader; the Fahd-or-Ramez-or-Amir PR review remains the only required review.
- Never silently change WBS ownership, dependencies, acceptance criteria, scope, architecture or authorization boundaries.

### 6.1 Blocker report

Every blocker report should contain:

- WBS ID and task Owner.
- Exact failed dependency or gate.
- Required evidence and what is currently missing.
- Relevant source section / API / module / file.
- Implementation or acceptance impact.
- Safe independent work that can continue.
- Exact Team Leader decision/authorization needed, if any.

Do not use vague labels such as "blocked by backend" without identifying the exact contract or prerequisite.

## 7. External services and environments

- Use non-production test projects/accounts/data for API, emulator, storage, email, FCM, performance, and E2E tests.
- Inject credentials through the approved environment/secret mechanism. Never commit credentials or ask a user to paste them into committed files.
- Confirm each provider's current free-tier and policy constraints rather than relying on old documentation or assumption.
- Do not claim email deliverability, physical FCM receipt, Supabase privacy/authorization, hosting stability, or Android Keystore compatibility without direct evidence.
- PythonAnywhere Free is the current test/demo host (PoC health-verified; evidence in `docs/ops/POC-HOST-01.md`); the Render Free route is blocked because creating the free web service required payment-card details. Neither is a production approval; cold-start/idle evidence remains partial and the operational limits (monthly expiry/renewal, one web worker, outbound allowlist) still apply.
- Never enable Firebase Blaze/Billing to make a task easier.
- Do not run destructive load tests against production.

## 8. Mandatory project gates

Follow the exact dependency graph and task criteria in `TASK_REGISTER.md`, shared milestone/ownership rules in `GOVERNANCE.md`, and technical evidence in Architecture v1.0.1 / `QUALITY_GATES.md`. Major gates include:

| Gate | Minimum expected evidence |
|---|---|
| API Capability Gate | Frozen DTOs, validation, request/response/error contracts, pagination, idempotency and expectedVersion; valid OpenAPI, examples and Agent-executable contract tests. No capability-owner or other teammate approval record is required. |
| Firestore Security Gate | Executable Rules and Agent-executable positive/negative Emulator results where the Agent can run them; denied client business writes, role/participant/ownership checks and Backend authorization evidence. |
| External Services Gate | Free-tier/no-billing proof, secure provider credentials, permission/timeout/failure behavior, logs and available live evidence. Checks requiring unavailable external access are recorded as unverified and are non-blocking for Agent handoff. |
| Offline Gate | Drift migrations, SQLCipher + Keystore proof, UID isolation, TTL/refresh, draft lifecycle and 409 conflict evidence from checks the Agent can execute; physical-device/network checks unavailable to the Agent are optional. Logout retention remains a Project Owner decision. |
| Feature Freeze | All required Agent implementation/integration work complete; no new feature scope. |
| System Test / Release Gate | Record results for tests the Agent actually executes. E2E platforms, physical-device/manual regression, external CI/CD, performance environments and provider-side checks unavailable to the Agent are optional/non-blocking for Agent handoff and must remain Not Run/Not Verified. |
| Final Review / Handoff | Agent evidence report, APK/build ID, reachable test Backend where verified, prepared demo accounts/data, core-flow evidence where executable, known limitations and operations/redeploy information. Any separate release Go/No-Go is not a PR/task peer-review gate. |

A technical gate/evidence status is based on its defined artifacts and actual results, not on an additional team-member sign-off. The Fahd-or-Ramez-or-Amir PR review is the only required human review. An external check unavailable to the Agent is recorded as unverified and is not an Agent-handoff blocker.

## 9. Required task completion report

Use this structure when handing work to the human Owner:

```text
WBS ID / Task:
Human Owner:
Task status: Not Started / In Progress / Implemented — Not Verified /
              Verified — Evidence Available / Blocked / Accepted by Human Owner
PR review status: Not Required (Fahd-, Ramez- or Amir-authored) / Pending Review (Fahd, Ramez or Amir) /
                  Changes Requested / Accepted by Review / Merged
Gate status: Not Satisfied / Partially Satisfied / Not Verified / Gate Satisfied

Scope completed:
Files changed:
Implementation summary:

Tests/checks:
- Command:
- Environment / toolchain:
- Result / exit code:
- Passed / failed / skipped:
- Evidence path or report:

Manual / external verification:
- What was checked:
- Device / provider / environment:
- Evidence:
- Not tested / limitations:

Open decisions / blockers:
Dependency and gate impact:
Security / privacy / no-billing review:
GitHub Agent Permissions Check (platform / route / login / repo permission / result):
First-task write verification (push / PR creation / applicable Fahd74/RamezKhaled77/unseenameer review request):
Branch / commit SHA:
Pull Request URL (base: main):
Requested GitHub reviewer (Fahd74, RamezKhaled77 or unseenameer for other-member PRs; Not required for Fahd-, Ramez- or Amir-authored PRs):
Human PR review required (Fahd, Ramez or Amir; PRs not authored by Fahd, Ramez or Amir only):
Owner final handoff / PR review status (if applicable):
```

Use exact statuses; do not claim Verified when evidence is partial. The Agent can recommend acceptance but cannot approve its own output.

## 10. Release and handoff discipline

A usable MVP handoff is not merely a successful APK build. Follow `TASK_REGISTER.md`, `GOVERNANCE.md`, `QUALITY_GATES.md` and the Handoff for the release checklist. The v1.2 handoff pack describes the intended package as including:

- Android APK and build/version identifier.
- Reachable test Backend, environment details and health check.
- Prepared Customer and Provider demo accounts plus seeded service/booking data.
- Rehearsed core journey: registration/login → Provider setup → Discovery → Booking/offer → negotiation/clarification → Accepted Booking → chat → completion → review.
- Applicable unit/widget/API/integration/security/Offline/E2E/performance/regression reports.
- Known limitations, deployment/restart instructions, logs/health-check access and rollback/redeploy steps.
- Explicit confirmation that Firebase Blaze/Billing was not introduced.

Do not claim Release Candidate or production readiness without the applicable technical evidence. For Agent handoff, only checks actually executable and executed by the Agent are mandatory; unavailable external, CI/CD, E2E-platform, physical-device, manual, or provider-side checks are optional/non-blocking and must be disclosed as Not Run / Not Verified. A separate release Go/No-Go, when a release is explicitly being considered, is distinct from task acceptance and PR review.

## 11. Source references

- [`AGENTS.md`](../../AGENTS.md) — repository-wide rules and required reporting.
- [`START_HERE.md`](START_HERE.md) — mandatory context loading and project references.
- [`DOCUMENT_AUTHORITY.md`](DOCUMENT_AUTHORITY.md) — source authority and conflict handling.
- [`ARCHITECTURE_GUARDRAILS.md`](ARCHITECTURE_GUARDRAILS.md) — technical invariants.
- [`ENGINEERING_STANDARDS.md`](ENGINEERING_STANDARDS.md) — implementation and verification standards.
- [`TASK_REGISTER.md`](TASK_REGISTER.md) — Agent-facing WBS records, Owners, dependencies, deliverables, task-level acceptance criteria, start gates and planning dates.
- [`GOVERNANCE.md`](GOVERNANCE.md) — team ownership rules, sprint/capacity assumptions, start rules and delivery milestones.
- [`GITHUB_AGENT_PERMISSIONS_CHECK.md`](GITHUB_AGENT_PERMISSIONS_CHECK.md) — tool-agnostic first-task GitHub identity, access, permission and operational verification procedure.
- [`CODEX_PLAYBOOK.md`](CODEX_PLAYBOOK.md) — Codex capabilities, limits, reusable prompts and human verification boundaries.
- [`TASK_REVIEW_WORKFLOW.md`](TASK_REVIEW_WORKFLOW.md) — pre-task Owner review, partial dependencies, post-part Agent review and recording rules.
- [`PR_REVIEW_WORKFLOW.md`](PR_REVIEW_WORKFLOW.md) — human reviewers (Fahd, Ramez or Amir), Agent PR review criteria, verdicts and Owner feedback.
- [`modules/cross-cutting/offline-and-sync.md`](modules/cross-cutting/offline-and-sync.md) — Offline architecture, local persistence, cache, drafts and conflicts.
- `Home_Services_Marketplace_Implementation_Handoff_v1.0.1` — execution sequence, owner/reviewer rules and release acceptance.
- `Home_Services_Marketplace_System_Architecture_Design_v1.0.1_EN` — current technical design baseline.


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

Approved by Fahd (Team Leader) on 17 December 2026. This decision supersedes the reviewer rules in the 14 December 2026 decision above (its Sections 1 and 3) and the one-Pull-Request-per-task rule wherever stated in the Agent Workflow. Section 2 of the 14 December decision (Agent-executable verification only) remains in force.

### 1. Human PR reviewers: Fahd, Ramez or Amir

- The human PR reviewers are Fahd (Team Leader, GitHub `Fahd74`), Ramez (GitHub `RamezKhaled77`) and Amir (GitHub `unseenameer`). Any one reviewing and accepting a PR authored by another team member is final; only one review is required, and no other team-member approval is required.
- Ramez and Amir have no authority to change SRS, scope or architecture decisions. Findings requiring such a change are escalated to Fahd.
- A Fahd-, Ramez- or Amir-authored PR requires no reviewer.
- Review procedure: [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).

### 2. Task review stages and multiple PRs per task

- Pre-task review is performed by the task Owner themself: confirming the dependencies needed to start are present. Partial dependencies are enough to start the part they unblock.
- A task may have multiple PRs only because its dependencies are incomplete; each finished part is reviewed, accepted and merged on its own. If all dependencies are fully complete, the task is finished entirely and submitted as one PR.
- Human review/decision steps need no written confirmation and are assumed done as the member progresses; the Agent reminds and records. This never covers Agent-executable tests, which require actual recorded results.
- Procedure: [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md).
