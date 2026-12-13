# Home Services Marketplace — Team Governance & Delivery Baseline

**Status:** Active planning and execution rules  
**Version:** 1.0  
**Source snapshot:** Final Task Board v1.2 Reconciled — 07 December 2026  
**Sprint baseline:** 08–21 December 2026

> This file replaces the spreadsheet's **Governance** sheet as the Agent-facing governance reference. WBS task identity, Owners, dependencies, deliverables and task-level acceptance criteria live in [TASK_REGISTER.md](TASK_REGISTER.md). This document defines shared team rules and milestone policy; it does not create tasks or prove progress.

## 1. Task ownership and accountability

- Exactly one named human Owner is assigned to each WBS ID. No shared ownership and no buddy assignment.
- The human Owner is accountable for understanding the requirements, executing the task, testing, fixing defects, preparing evidence and completing the task-level self-review.
- Codex / Antigravity / OpenCode / another AI Agent may scaffold, implement, inspect, test and report within the assigned task, but it is not a WBS Owner and cannot accept the work.
- Before the first WBS implementation task through each member's distinct Agent/GitHub authentication route, complete the read-only GitHub Agent Permissions Check in [GITHUB_AGENT_PERMISSIONS_CHECK.md](GITHUB_AGENT_PERMISSIONS_CHECK.md). The first real task handoff then verifies push and PR creation, plus the Fahd74 review request when another member authors the PR; do not create a dummy PR.
- Fahd acts as Technical Lead and reviews PRs authored by other team members, including cross-module / security-sensitive changes, and performs final project review. Every WBS implementation task must be delivered through a dedicated task branch and a Pull Request targeting `main`. No reviewer request or separate PR review is required when Fahd (`Fahd74`) authors the PR. Fahd is the only human contributor authorized to approve and merge his own PRs; other authors may not approve or merge their own PRs. Contributors must not close task PRs or enable auto-merge. The implementing Agent must not approve or merge any PR, including a Fahd-authored PR. This PR-review exception does not waive task evidence, owner acceptance, or separately required quality/security gates. The final release Go/No-Go is a human decision.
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
| System Testing | 2026-12-20 | E2E, Security, Offline, Regression and 25-user Performance evidence is recorded; blocking defects are fixed or release is blocked. |
| Release Candidate deployment | 2026-12-20 | `REL-01` begins only after all required system-test results, including Offline and Performance, are recorded on 20 Dec; use the non-production environment prepared by `SH-INFRA-01`. |
| Final Technical Review | 2026-12-21 | Fahd records Go/No-Go, defect register, known limitations and release checklist after RC validation. |
| MVP ready for use / professor discussion | 2026-12-22 | Installable APK, reachable test Backend, prepared demo accounts/data, rehearsed core demo flow and quick-start guide. |

## 6. Blockers, status and change control

- Report a blocker against the exact WBS ID or gate and state the missing predecessor, artifact, approval or evidence.
- Do not infer completion from a Dashboard, spreadsheet status, target date, generated code, commit, build, mock or one successful command.
- Update task identity, Owner, dependencies, deliverables, acceptance criteria, status and target dates only through the approved project change/status process, then reconcile [TASK_REGISTER.md](TASK_REGISTER.md).
- Gate evidence and pass/fail criteria are maintained in [QUALITY_GATES.md](QUALITY_GATES.md). Task execution and handoff steps are in [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md).
- This file is shared governance guidance. It cannot accept a task, change product requirements, or approve an architecture/security exception.

## 7. Relationship to human planning sheets

The Dashboard and Allocation Review sheets may remain useful as human-facing views of progress and workload distribution. They are not required inputs to the Agent execution workflow. Task-level Owners and complexity are read from [TASK_REGISTER.md](TASK_REGISTER.md); actual status and completion still require current evidence and human confirmation.
