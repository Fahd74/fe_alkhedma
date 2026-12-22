---
name: wbs-task-workflow
description: Understands, plans, and executes Home Services Marketplace WBS tasks using the repository Task Register, dependencies, approved scope, module contexts, and quality gates. Use whenever a team member asks to explain, plan, implement, finish, or review a specific WBS task.
---

# WBS Task Workflow

Use this skill for task-specific work in the Home Services Marketplace repository. `AGENTS.md` remains the primary instruction source. This skill operationalizes its rules; it does not replace project references or create new authority.

## 1. Route the user's intent

Interpret natural language, including short Egyptian Arabic requests. Do not require a long prompt when the WBS ID and intent are clear.

| Intent | Examples | Required behavior |
|---|---|---|
| Understand | "Explain FL-AUTH-01", "فهمني التاسك" | Read-only explanation. No file changes. |
| Plan | "Plan FL-AUTH-01", "اعملي خطة" | Inspect and prepare a read-only plan. No file changes. |
| Execute | "Complete FL-AUTH-01", "خلصلي التاسك" | Prepare, gate-check, plan, implement, verify, review, and report within scope. |
| Review | "Review FL-AUTH-01" | Compare the implementation/diff and evidence with the task criteria; do not silently modify code. |

Only explicit execution intent authorizes ordinary in-scope implementation edits. An explanation or plan request never authorizes implementation.

## 2. Load the task context

For an identified WBS item:

1. Read its exact record in `docs/agent/TASK_REGISTER.md`.
2. Identify its single human Owner, workstream, dependencies, deliverables, acceptance criteria, Definition of Done, start gate, and current recorded status.
3. Read `docs/agent/START_HERE.md`, `DOCUMENT_AUTHORITY.md`, `EXECUTION_WORKFLOW.md`, relevant `GOVERNANCE.md` and `QUALITY_GATES.md` sections, `OPEN_DECISIONS.md`, and only applicable module contexts.
4. Read relevant authoritative SRS, MVP Scope Baseline, and Architecture sections. Agent-context notes do not override these sources.
5. Inspect the current repository, existing implementation, tests, configuration, and Git working tree before proposing or making changes.

Do not read the Excel workbook tabs as Agent workflow inputs. The Markdown Task Register is the execution source. Do not create a separate task-context Markdown file for each WBS item. Assemble a temporary Task Execution Brief in the current session.

If the user omitted the WBS ID for task-specific implementation or task-scoped repository changes, ask for that ID. Such work requires an identifiable human Owner. Do not invent a WBS assignment for informational questions or for framework maintenance explicitly authorized by `/AGENTS.md` or a direct human instruction; follow the relevant delegated authorization and keep the change inside its stated scope.

## 3. Verify dependencies and gates

- Check direct and transitive predecessor tasks in `TASK_REGISTER.md`.
- Require actual evidence of readiness: passing relevant checks, accepted interface/contract, completed prerequisite work, or documented gate evidence.
- A target date passing or a stale snapshot status is not evidence of completion.
- Check mandatory quality/security/integration gates before work that depends on them.
- If a dependency, authorization, essential task detail, or decision is missing, report the exact blocker and the evidence/decision required. Do not bypass it or invent a substitute.
- Continue only clearly separable work that is independently safe and inside the task scope.

## 4. Explain requests

Explain the task in plain language. Cover:
- What outcome the team must deliver and why.
- What is included and excluded.
- The Owner and dependencies.
- Deliverables, acceptance criteria, and Definition of Done.
- Relevant technical constraints and likely implementation areas.
- Unclear items or blockers, clearly separated from approved requirements.

Do not edit code, documents, task status, or Git state.

## 5. Planning requests

Produce a concise, actionable plan containing:
- Preconditions and dependency/gate evidence.
- Implementation steps in dependency order.
- Expected modules/files/components to inspect or change (mark estimates as provisional).
- API/data/security contracts that must be reused.
- Test scenarios and exact verification commands when known.
- Risks, open decisions, and manual/device/external-service checks.

Keep the plan in the current conversation/session unless the user explicitly asks to save it. Do not create `docs/superpowers/plans/` or any per-task plan file by default. Planning is read-only; do not format or otherwise modify project files.

## 6. Execution requests

Before editing:
1. Complete context loading, dependency/gate checks, and repository inspection.
2. Prepare the runtime Task Execution Brief and concise implementation plan.
3. Use Antigravity's plan-approval flow when available and required by the active workspace settings.
4. Confirm the task is sufficiently specified and within its approved scope.

Before the first implementation edit:
- On the first Execute task for this member and Agent/GitHub authentication route, complete `docs/agent/GITHUB_AGENT_PERMISSIONS_CHECK.md`. Run the read-only checks yourself when the Agent has an authorized terminal or connector; if execution requires human approval, ask the member to approve the exact commands. Test the same GitHub route that will perform later push and PR operations. Do not assume Antigravity, Codex, OpenCode, CLI, and connector credentials are interchangeable.
- Record the non-secret identity, route, repository permission, default branch, and preflight result in the runtime Task Execution Brief. Do not ask for or expose tokens.
- If preflight is blocked, do not begin implementation unless a human explicitly authorizes code-only work with PR handoff blocked.
- Confirm the working tree is clean; preserve and report any pre-existing changes rather than overwriting, resetting, cleaning, or automatically stashing them.
- Fetch the latest canonical remote state, fast-forward local `main` only, and create/resume `task/<WBS-ID>-<short-slug>` from the latest base. Follow the exact synchronization procedure in `AGENTS.md` and `docs/agent/EXECUTION_WORKFLOW.md`.
- If the local branch diverges, the task branch belongs to another contributor, or synchronization causes conflicts, stop and request safe human resolution.

Then:
- Implement only the assigned WBS task.
- Reuse existing patterns, APIs, Design System components, and module ownership.
- Do not invent endpoint paths, DTO fields, Firestore permissions, business rules, or visual designs.
- Keep changes minimal and preserve unrelated working-tree changes.
- Do not commit ordinary feature implementation directly to `main`.
- Do not perform deployments, destructive changes, migrations, secret changes, billing changes, or security-policy changes without separate explicit authorization and required gates.

## 7. Verification and review

- Select tests from the task DoD and `QUALITY_GATES.md`; include relevant unit, widget, integration, emulator, build, and manual/device checks.
- Run checks where possible and inspect their real output and exit status.
- Distinguish automated checks from manual Android/device verification and external-service evidence.
- Review the final diff for task scope, requirements, security/privacy, ownership, regression, and generated-file noise.
- Never claim a test, service, or gate passed without current evidence.
- Never mark the task Accepted or accept your own work. The human Owner and required reviewer decide acceptance.

## 8. Commit and Pull Request handoff

After the implementation, verification, and final diff review:

1. For the first real task using this member/authentication route, verify operational write capability through the actual WBS handoff; do not create a dummy PR. Record push, PR creation, and the applicable Fahd74/RamezKhaled77/unseenameer review-request result separately from the read-only preflight. Record the reviewer request as Not required when Fahd, Ramez or Amir authored the PR.
2. Fetch the latest canonical remote and merge the latest `origin/main` into the task branch. Stop for human help on ambiguous or contract/security-sensitive conflicts; do not force-push.
2. Re-run affected checks after synchronization. Stage only files for this WBS and inspect the staged diff.
3. Create a focused commit using `<type>(<WBS-ID>): <summary>`, then push the task branch.
4. Open a PR targeting `main` — one PR for the whole task when all dependencies are complete, or one PR per finished part only when dependencies are incomplete (`docs/agent/TASK_REVIEW_WORKFLOW.md` Section 3) — with the WBS ID in the title and a description covering Owner, scope, acceptance criteria covered and deferred, test commands/results, manual evidence, and limitations.
5. Request and verify GitHub reviewer `Fahd74`, `RamezKhaled77` or `unseenameer` (any one review is final; never the PR author themself, so a Fahd-, Ramez- or Amir-authored PR requires no reviewer) on every WBS task PR authored by another contributor. No reviewer request or separate PR review is required when Fahd, Ramez or Amir authored the PR; each of them may approve and merge their own PRs, including PRs they fixed.
6. Use a Draft PR when implementation is shareable but required verification remains outstanding. Do not claim Verified/Accepted. If GitHub access or permissions prevent push, PR creation, or reviewer assignment, report the exact incomplete step.
7. The implementing Agent must not approve or merge any PR. Contributors must not close task PRs or enable auto-merge. Leave other contributors' PRs open for Fahd's, Ramez's or Amir's review and approval (any one final). Fahd, Ramez and Amir may each approve and merge their own PRs, including PRs they fixed, as the human author. This exception does not waive task evidence or separately required quality/security gates.

A commit or PR is not task acceptance. Understand and Plan requests must remain read-only and must not create branches, commits, or PRs.

## 9. Completion report

Report:
- WBS ID / task and human Owner.
- Status (use the repository's defined status vocabulary).
- Scope completed and files changed.
- Commands/tests, environment, exact results, failures/skips.
- Evidence and manual/external checks still required.
- Open decisions, blockers, dependency/gate impact.
- Human review required and why.

## 10. Non-negotiable project precedence

Always follow `/AGENTS.md`, `docs/agent/START_HERE.md`, the authority hierarchy, approved source documents, Task Register, and explicit human instructions. This skill cannot approve scope changes, alter task ownership/dependencies, override architecture/security, or turn an Open/Candidate/Not Verified decision into an approved one.
