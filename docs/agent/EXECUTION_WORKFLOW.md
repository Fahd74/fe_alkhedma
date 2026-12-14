# Home Services Marketplace — Execution Workflow

**Status:** Approved / Active  
**Version:** 0.1  
**Baseline date:** 08 December 2026  
**Audience:** Human task Owners, Technical Lead, AI Agents and contributors.

> This is the operational procedure for Agent execution across Antigravity, Codex, OpenCode, and other coding Agents. The tool-agnostic GitHub identity and permission preflight is defined in [GITHUB_AGENT_PERMISSIONS_CHECK.md](GITHUB_AGENT_PERMISSIONS_CHECK.md). WBS records and task-level acceptance are read from [TASK_REGISTER.md](TASK_REGISTER.md); shared team rules and milestones from [GOVERNANCE.md](GOVERNANCE.md); quality evidence from [QUALITY_GATES.md](QUALITY_GATES.md); Offline details from [the Offline & Sync context](modules/cross-cutting/offline-and-sync.md); and Codex usage from [CODEX_PLAYBOOK.md](CODEX_PLAYBOOK.md). The original Task Board workbook is not an Agent workflow dependency. This document does not reassign Owners, create WBS tasks, change dependencies, or approve implementation.

## 1. Non-negotiable execution principles

- Every implementation task must have one exact WBS ID and exactly one human Owner.
- The human Owner remains accountable for scope, implementation quality, tests, fixes, evidence and acceptance.
- An AI Agent is an execution assistant, not a WBS Owner and not an approver.
- Fahd is Technical Lead and final reviewer. Cross-module and security changes require Fahd's review; final release Go/No-Go remains a human decision.
- No dependency or mandatory gate may be bypassed because of schedule pressure.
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

A read-only preflight is not proof of write success. Do not create a dummy PR or test branch. The first real WBS handoff must verify branch push and PR creation, and verify the `Fahd74` review request when another member authors the PR; see Section 5.2 and the guide.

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
- Do not change API/data/security contracts or module ownership without the required human decision/review.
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
- Push the task branch to GitHub and open one PR targeting `main`. The PR title must identify the WBS ID. Its description must include the Owner, scope summary, acceptance-criteria mapping, test commands/results, manual/device evidence, and unresolved limitations.
- Request GitHub reviewer `Fahd74` on every WBS task PR authored by another team member, not only cross-module/security PRs. Verify that the reviewer request is present. No reviewer request or separate PR review is required when Fahd (`Fahd74`) authors the PR.
- If all mandatory automated checks are complete and pass, open the PR ready for review. If implementation is shareable but required verification is still outstanding, use a Draft PR and clearly mark the missing evidence; do not claim Verified or Accepted.
- If GitHub CLI/integration access, branch push permission, or a required reviewer-request permission is unavailable, report exactly which step could not be completed. Do not report a PR as created until its URL is confirmed.
- The implementing Agent must not approve or merge any PR. Contributors must not close task PRs or enable auto-merge. Human contributors must not approve or merge their own PRs, except Fahd (`Fahd74`), who alone may approve and merge his own PRs. Keep other contributors' PRs open for Fahd's review and approval; this exception does not waive any separately required human decision or quality/security gate.

### Stage 7 — Human review and acceptance

- The task Owner reviews the implementation and evidence against the `TASK_REGISTER.md` acceptance criteria and responds to findings.
- The first-task handoff records the read-only GitHub preflight result; successful push, PR creation, and the applicable reviewer-request result are recorded separately as operational verification. Record a Fahd-authored PR's reviewer request as Not required.
- Fahd (`Fahd74`) reviews every other contributor's task PR and performs the final review; cross-module and security-sensitive changes require particular scrutiny of module boundaries, contracts, authorization and privacy. Fahd-authored PRs do not require a separate reviewer or PR review, and Fahd alone may approve and merge them as the human author.
- The Owner resolves review findings on the same task branch, pushes the fixes, reruns affected checks, and updates the PR. Do not create a second PR for the same WBS task unless the Owner explicitly directs it.
- No alternate reviewer is required when Fahd authored the PR. This does not waive task evidence, human Owner acceptance, or separately required quality/security review. The Agent must not self-approve, mark a task Done/Accepted, or approve/merge a PR on behalf of any human.
- Update `TASK_REGISTER.md` only through the approved human ownership/status process and only when evidence supports the change.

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
- Push the task branch and open one Pull Request targeting `main`. Use a title that starts with the WBS ID, e.g. `SH-DS-01: Implement the shared Flutter Design System`.
- The PR description must identify the Owner, summarize the implemented scope, map acceptance criteria to the implementation, list checks with exact outcomes, provide manual/device evidence, and disclose any limitations or open decisions.
- Request GitHub reviewer `Fahd74` on every WBS task PR authored by another contributor and verify the reviewer is actually listed. No reviewer request is required for a Fahd-authored PR.
- Open a ready-for-review PR only when applicable mandatory automated checks have passed. If implementation is shareable but verification remains outstanding, use a Draft PR and state what remains unverified.
- If GitHub CLI/integration access or permissions are missing, report the exact incomplete action. Never claim push, PR creation, or reviewer assignment without confirmation.
- The implementing Agent must not approve or merge an implementation PR. Contributors must not close task PRs or enable auto-merge. Only the human Fahd may approve and merge his own PRs; other contributors must leave theirs open for Fahd's review and approval before a human maintainer merges them.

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
- Fahd is Technical Lead and the requested GitHub reviewer (`Fahd74`) on every WBS task PR authored by another member; cross-module and security changes require particular technical scrutiny from him. His own PRs do not require a separate PR reviewer.
- The Owner remains responsible for accepting their assigned work. A commit or open PR does not equal acceptance; the PR remains open pending human review.
- Ask for a Project Owner decision when product scope, an unresolved policy, or a cross-source conflict affects implementation.
- Ask for Technical Lead review when a solution changes architecture, module ownership, shared contracts, database/security boundaries or shared infrastructure.
- Never silently change WBS ownership, dependencies, acceptance criteria, scope, architecture or authorization boundaries.

### 6.1 Blocker report

Every blocker report should contain:

- WBS ID and task Owner.
- Exact failed dependency or gate.
- Required evidence and what is currently missing.
- Relevant source section / API / module / file.
- Implementation or acceptance impact.
- Safe independent work that can continue.
- Exact human decision/review needed.

Do not use vague labels such as "blocked by backend" without identifying the exact contract or prerequisite.

## 7. External services and environments

- Use non-production test projects/accounts/data for API, emulator, storage, email, FCM, performance, and E2E tests.
- Inject credentials through the approved environment/secret mechanism. Never commit credentials or ask a user to paste them into committed files.
- Confirm each provider's current free-tier and policy constraints rather than relying on old documentation or assumption.
- Do not claim email deliverability, physical FCM receipt, Supabase privacy/authorization, hosting stability, or Android Keystore compatibility without direct evidence.
- Render Free is a candidate, not a verified deployment target; PythonAnywhere Free is a fallback candidate. Measure cold starts and operational limitations in the hosting PoC.
- Never enable Firebase Blaze/Billing to make a task easier.
- Do not run destructive load tests against production.

## 8. Mandatory project gates

Follow the exact dependency graph and task criteria in `TASK_REGISTER.md`, shared milestone/ownership rules in `GOVERNANCE.md`, and technical evidence in Architecture v1.0.1 / `QUALITY_GATES.md`. Major gates include:

| Gate | Minimum expected evidence |
|---|---|
| API Capability Gate | Frozen DTOs, validation, request/response/error contracts, pagination, idempotency and expectedVersion; valid OpenAPI, examples, contract tests and approval record. |
| Firestore Security Gate | Executable Rules, positive/negative Emulator results, denied client business writes, role/participant/ownership checks and Backend authorization tests. |
| External Services Gate | Free-tier/no-billing proof, secure provider credentials, permission/timeout/failure behavior, logs and relevant live evidence. |
| Offline Gate | Drift migrations, SQLCipher + Keystore proof, UID isolation, TTL/refresh, draft lifecycle, 409 conflict review and device/network evidence; logout retention choice remains a Project Owner decision. |
| Feature Freeze | All required integration tasks complete; no new feature scope. |
| System Test / Release Gate | E2E, security, Offline, regression, performance and Android-device results recorded; no unresolved critical/high defects before Release Candidate. |
| Final Review / Handoff | Human Go/No-Go, APK/build ID, reachable Backend, prepared demo accounts/data, rehearsed core flow, test reports, known limitations and operations/redeploy information. |

A gate is passed only when its required evidence is available and accepted by the responsible human reviewer. A configuration file, mock, planned PoC, target date, or generated test script is not sufficient.

## 9. Required task completion report

Use this structure when handing work to the human Owner:

```text
WBS ID / Task:
Human Owner:
Status: Not Started / In Progress / Implemented — Not Verified /
        Verified — Evidence Available / Blocked / Accepted by Human Owner / Reviewer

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
First-task write verification (push / PR creation / applicable Fahd74 review request):
Branch / commit SHA:
Pull Request URL (base: main):
Requested GitHub reviewer (Fahd74, or Not required when Fahd is PR author):
Human review required:
Acceptance decision / reviewer:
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

Do not deploy a Release Candidate before required system-test results are recorded and accepted. Human Go/No-Go is mandatory.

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
- [`modules/cross-cutting/offline-and-sync.md`](modules/cross-cutting/offline-and-sync.md) — Offline architecture, local persistence, cache, drafts and conflicts.
- `Home_Services_Marketplace_Implementation_Handoff_v1.0.1` — execution sequence, owner/reviewer rules and release acceptance.
- `Home_Services_Marketplace_System_Architecture_Design_v1.0.1_EN` — current technical design baseline.


## Controlling Agent Workflow Policy — 14 December 2026

This section records the Project Owner / Team Leader's approved workflow decision and takes precedence over any older, conflicting Agent-facing wording in this file or another `docs/agent/**` file. It does not amend product requirements, MVP scope, architecture, or the WBS itself.

### Human review and decision authority

- The only required human PR review is the Team Leader's review of PRs authored by other team members. The Agent must request the Team Leader (`Fahd74`) as reviewer on those PRs and verify the request.
- A PR authored by the Team Leader requires no reviewer request and no separate PR review. The Team Leader may approve/merge their own PR under the established repository exception.
- No other teammate's review, approval, sign-off, domain-owner confirmation, dependency-owner approval, or team decision may be requested or treated as a workflow prerequisite. Escalate human decisions only to the Team Leader.
- A task Owner remains accountable for their assigned implementation and final handoff, but is not an additional reviewer/approver gate. Do not block work waiting for a non-Leader teammate's approval.
- Preserve the agreed `Accepted by Human Owner` meaning: after all Agent-required implementation, Agent self-review, Agent-executable required tests, and the Agent handoff report are complete, the human task Owner's final handoff and PR submission records Owner acceptance. This is a handoff/acceptance event, not an extra review request. For a Team-Leader-authored PR, no separate PR reviewer stage follows. For another member's PR, the Team Leader's PR review is the only required human review.
- If the Team Leader requests changes, the Agent addresses the findings, reruns affected Agent-executable checks, and updates the same PR. Do not solicit another teammate's approval.

### Agent-executable verification only

- Mandatory Agent verification consists of the applicable checks/tests the Agent can actually execute with the available repository, tools, permissions, and non-production environment, plus the task's implementation review and self-review.
- Tests, reviews, and operational checks that the Agent does not execute are not automatic prerequisites for Agent completion or Owner handoff. Examples include externally operated CI/CD, full E2E runs, physical-device/manual checks, external service sign-offs, deployment validation, and other checks unavailable to the Agent.
- Record every applicable unexecuted check honestly as `Not Run`, `Not Available`, or `Not Verified`, with the reason and any known limitation. Never mark it Passed, imply it was performed, or fabricate evidence.
- An unexecuted external check alone does not block Agent completion, Owner acceptance, PR creation, or the Agent's handoff. Do not wait for external test results or another teammate to perform them unless the Team Leader explicitly makes a specific check a required condition.
- The Team Leader may explicitly designate an additional test, external validation, review, or decision as mandatory. Only then does it become a blocker, and the Agent must identify the exact instruction and missing evidence.
- Keep Quality Gate status separate from Task, PR, and Owner-acceptance status. Record unperformed external gate evidence as pending/not verified; do not claim the gate passed. Do not independently demand a non-Leader approval to close it. Escalate any gate decision that genuinely requires human judgment to the Team Leader.

### Required completion and reporting

- Complete all applicable Agent implementation work, Agent self-review, and Agent-executable tests; record exact commands, environment, date, result, details, evidence, and executor. Report external/manual checks that were not run without treating them as automatic blockers.
- Do not add approval steps for module owners, dependency owners, peer reviewers, or other teammates. The Team Leader is the sole human decision and review authority in this workflow.
- Stage 7 must not require an additional task-Owner review or any teammate sign-off beyond the Owner's final handoff/PR submission event described above. The Team Leader PR review is the sole required human review when the PR author is not the Team Leader.
- External/CI/CD/E2E/device/manual checks not executed by the Agent are reported as Not Run/Not Verified and are non-blocking by default.
