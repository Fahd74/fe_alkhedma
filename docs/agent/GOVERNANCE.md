# Home Services Marketplace — Team Governance & Delivery Baseline

**Status:** Active planning and execution rules  
**Version:** 1.0  
**Source snapshot:** Final Task Board v1.2 Reconciled — 07 December 2026  
**Sprint baseline:** 08–21 December 2026

> This file replaces the spreadsheet's **Governance** sheet as the Agent-facing governance reference. WBS task identity, Owners, dependencies, deliverables and task-level acceptance criteria live in [TASK_REGISTER.md](TASK_REGISTER.md). This document defines shared team rules and milestone policy; it does not create tasks or prove progress.

## 1. Task ownership and accountability

- Exactly one named human Owner is assigned to each WBS ID. No shared ownership and no buddy assignment.
- The human Owner is accountable for understanding the requirements, ensuring the assigned work is delivered within scope, resolving implementation issues, and completing the final handoff. The Agent performs the required implementation self-review and Agent-executable checks; Owner accountability does not create a separate review gate.
- Codex / Antigravity / OpenCode / another AI Agent may scaffold, implement, inspect, test and report within the assigned task, but it is not a WBS Owner and cannot accept the work.
- Before the first WBS implementation task through each member's distinct Agent/GitHub authentication route, complete the read-only GitHub Agent Permissions Check in [GITHUB_AGENT_PERMISSIONS_CHECK.md](GITHUB_AGENT_PERMISSIONS_CHECK.md). The first real task handoff then verifies push and PR creation, plus the Fahd74/RamezKhaled77/unseenameer review request when another member authors the PR; do not create a dummy PR.
- The human PR reviewers are Fahd (Team Leader, `Fahd74`), Ramez (`RamezKhaled77`) and Amir (`unseenameer`); any one reviewing a PR authored by another team member is final, and only one review is required. Ramez and Amir have no authority to change SRS, scope or architecture decisions; those remain Fahd's. Fahd-, Ramez- and Amir-authored PRs have no reviewer requirement. No other team-member sign-off is required for technical decisions or cross-module/security work. Every WBS implementation task must be delivered through a dedicated task branch and Pull Request(s) targeting `main`: one PR for the whole task when all dependencies are fully complete, or one PR per finished part only when dependencies are incomplete (see [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) and [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md)). Fahd, Ramez and Amir are the human contributors authorized to approve and merge their own PRs, including PRs they fixed; other authors may not approve or merge their own PRs. Contributors must not close task PRs or enable auto-merge. The implementing Agent must not approve or merge any PR, including a Fahd-authored PR. No additional team-member approval is required. Checks unavailable to the Agent are disclosed but do not block Agent handoff. The final release Go/No-Go is a human decision.
- **Governance decision — 22 December 2026:** Ramez and Amir have exactly the same review and PR permissions. Each is a final reviewer of other members' PRs and may approve and merge his own PRs, including PRs he fixed and pushed to, without Fahd's review. This partially supersedes the 17 December 2026 reviewer rule on this point only. Recorded agent-executable test results remain mandatory before any self-merge, SRS/scope/architecture changes still escalate to Fahd, and the Agent approve/merge ban is unchanged.
- `TEST-E2E-01` is assigned to Fahd in the current task-register baseline; this supersedes an earlier draft allocation to Omnia.
- Do not reassign an Owner or split/shared-own a task without an approved Project Owner change and an update to [TASK_REGISTER.md](TASK_REGISTER.md).

## 2. Design and scope governance

- The Figma UI/UX design is already complete. MVP work implements the approved Figma screens and existing Design System; it does not include a new design phase or redesign.
- New features, unapproved user journeys, and scope expansion are prohibited during the MVP execution baseline.
- The SRS v2.1 controls product behavior and NFRs; the MVP Scope Baseline v1.1 controls MVP inclusion, exclusions and Production-only scope; Architecture v1.0.1 controls technical boundaries. This governance file does not override them.

## 3. Scheduling and capacity rules

- The current planning baseline is a two-week Sprint 1: **08–21 December 2026**.
- Planning is dependency-first. Raise a blocker as soon as it threatens a downstream task, integration, or gate.
- No individual weekly-hour estimates or numeric capacity assumptions are part of this baseline.
- S/M/L/XL task sizes and Complexity Points are relative planning heuristics only; they are not hours, days, velocity commitments or formal effort estimates.
- Target dates are planning targets. A target date passing is not evidence that a task or gate has completed.

## 4. Start and integration rules

- Shared foundations and independent technical PoCs may start immediately where their task records permit.
- Feature implementation starts only after its recorded dependencies and required contracts are ready and verified.
- Do not integrate protected direct Firestore reads/listeners until the Firestore Security Gate passes: `SH-DB-01 → SH-SEC-01 → TEST-SEC-01`, with executable positive/negative Emulator evidence.
- Offline implementation and acceptance must follow [the Offline & Sync context](modules/cross-cutting/offline-and-sync.md) and the [Offline Gate](QUALITY_GATES.md#7-offline-gate). Do not introduce a local business-write queue, Last Write Wins, or automatic draft submission.
- Do not bypass a dependency or mandatory gate because of schedule pressure. Independent work may continue only if it does not rely on the blocked boundary.

## 5. Delivery milestones

These dates and exit criteria are the planning baseline from the reconciled v1.2 workbook. They are not live progress indicators.

| Milestone | Target date | Exit criteria |
|---|---|---|
| Foundation and technical PoCs complete | 2026-12-13 | Backend and Flutter skeletons, API contract baseline, and Storage / Email / Hosting / FCM PoCs have recorded evidence. |
| Core Backend / Flutter capabilities ready | 2026-12-18 | Auth, Provider, Discovery, Booking, Chat, Media, Notifications, Reviews and Offline feature packages are ready for integration. |
| Feature Freeze | 2026-12-19 | No new feature scope; all required integration work is complete/merged and critical flows are usable. |
| System Testing | 2026-12-20 | Agent-executable E2E, Security, Offline, Regression and Performance checks are run where the Agent has the required environment; checks unavailable to the Agent remain optional/Not Verified and do not block Agent handoff. |
| Release Candidate deployment | 2026-12-20 | `REL-01` uses available Agent-executable evidence and the non-production environment prepared by `SH-INFRA-01`; unavailable external/manual test results are disclosed, not treated as Agent-handoff prerequisites. |
| Final Technical Review | 2026-12-21 | Prepare the evidence/defect report and disclose limitations. Any release Go/No-Go is a separate release decision, not an additional task or PR review gate. |
| MVP ready for use / professor discussion | 2026-12-22 | Installable APK, reachable test Backend, prepared demo accounts/data, rehearsed core demo flow and quick-start guide. |

## 6. Blockers, status and change control

- Report a blocker against the exact WBS ID or gate and state the missing predecessor, Agent-executable artifact, Team Leader decision/authorization, or evidence. Do not block handoff on unavailable external checks or another teammate's approval.
- Do not infer completion from a Dashboard, spreadsheet status, target date, generated code, commit, build, mock or one successful command.
- Update task identity, Owner, dependencies, deliverables, acceptance criteria, status and target dates only through the approved project change/status process, then reconcile [TASK_REGISTER.md](TASK_REGISTER.md).
- Gate evidence and pass/fail criteria are maintained in [QUALITY_GATES.md](QUALITY_GATES.md). Task execution and handoff steps are in [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md).
- This file is shared governance guidance. It cannot accept a task, change product requirements, or approve an architecture/security exception.

## 7. Relationship to human planning sheets

The Dashboard and Allocation Review sheets may remain useful as human-facing views of progress and workload distribution. They are not required inputs to the Agent execution workflow. Task-level Owners and complexity are read from [TASK_REGISTER.md](TASK_REGISTER.md); actual status and completion still require current evidence and human confirmation.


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
