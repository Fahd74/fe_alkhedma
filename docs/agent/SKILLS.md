# Agent Skills — Team Setup and Usage

**Status:** Active team guidance  
**Baseline date:** 08 December 2026  
**Applies to:** Antigravity users working from this repository.

## 1. Purpose

This project uses shared workspace Skills to make common Agent behavior consistent across team members. Workspace Skills are committed to the repository under `.agents/skills/`; after a member pulls the repository and opens the repository root in Antigravity, Antigravity can discover the skills and activate relevant ones based on the user's request.

Skills are procedural helpers, not new sources of product or architecture authority. Always follow `/AGENTS.md`, `START_HERE.md`, the document authority hierarchy, canonical project references, and the exact WBS task record.

## 2. Skills committed to this repository

| Skill | Location | Intended use |
|---|---|---|
| WBS Task Workflow | `.agents/skills/wbs-task-workflow/SKILL.md` | Explain, plan, implement, or review a task from `TASK_REGISTER.md` using project dependencies, gates, module contexts, and completion reporting. |
| Simplify | `.agents/skills/simplify/SKILL.md` | Focused, behavior-preserving simplification of in-scope code when requested or when a clear low-risk cleanup is useful. |
| Superpowers Project Adapter | `.agents/skills/superpowers-project-adapter/SKILL.md` | Applies project-specific WBS, scope, gate, and team-ownership guardrails when upstream Superpowers is installed and relevant. |
| Firebase Security Review | `.agents/skills/firebase-security-review/SKILL.md` | Reviews Firebase Auth, Firestore access, Security Rules, Backend authorization, privacy, and Emulator security-gate evidence. |
| API Contract & Integration | `.agents/skills/api-contract-integration/SKILL.md` | Keeps Flask/Flutter contracts, envelopes, DTOs, pagination, idempotency, version conflicts, and integration tests aligned. |
| Flutter RTL & Design System | `.agents/skills/flutter-rtl-design-system/SKILL.md` | Implements approved Figma and Design System in Arabic RTL with accessibility and Android verification, without redesign. |
| Offline Cache & Draft Safety | `.agents/skills/offline-cache-draft-safety/SKILL.md` | Protects Drift/SQLCipher persistence, cache TTLs, UID isolation, drafts, explicit submission, and conflict behavior. |

### Automatic activation

Antigravity discovers the available skill names and descriptions when a conversation starts. It reads the full `SKILL.md` only when a skill is relevant to the request. Team members should not need to write a special prompt to activate a relevant project skill. A skill can also be invoked explicitly with its slash command, for example `/wbs-task-workflow` or `/simplify`, where supported by the Antigravity surface/version.

Open the repository root as the workspace. Do not open only a nested Flutter or Backend subfolder if you expect the repository-level `.agents/skills/` to be discovered.

## 3. Superpowers plugin — separate per-member installation

The upstream Superpowers project provides a broader set of development-methodology skills and an Antigravity plugin. This repository does **not** vendor or silently install the upstream plugin. Each team member must install it in their own Antigravity environment; committing this repository cannot automatically install a local plugin on another person's machine.

**Upstream repository:** https://github.com/obra/superpowers  
**Antigravity install command documented upstream:**

```bash
agy plugin install https://github.com/obra/superpowers
```

Each member should:
1. Pull the latest project repository and open its root in Antigravity.
2. In the local Antigravity environment, run the installation command above using the Antigravity CLI.
3. Check the Antigravity Customizations / Skills area and confirm that Superpowers skills appear.
4. Confirm the project Skills in Section 2 are also discovered.
5. Use the project adapter when Superpowers skills are activated.

The upstream repository states that rerunning the same install command updates the plugin. Coordinate updates across the team and verify the installed version in Antigravity; do not assume every member has the same version merely because they share this Git repository.

**Version/licence note:** The upstream `.antigravity-plugin/plugin.json` was inspected on 08 December 2026 and identified Superpowers version **7.0.2**, under the MIT License. This is the reviewed upstream version, not a promise that the install command pins that version or that future upstream releases preserve the same behavior. Review upstream changes before coordinated upgrades.

## 4. Recommended Superpowers usage in this project

Superpowers is useful as a set of optional engineering methods. Apply methods proportionately and always through `superpowers-project-adapter`.

| Upstream capability | Project recommendation |
|---|---|
| `brainstorming` | Use for genuinely new product ideas, unresolved requirements, or design choices. Do not reopen approved SRS, Scope, Architecture, or WBS decisions for an existing task. |
| `writing-plans` | Use for multi-step tasks. Keep the plan in the current session and integrate it with the runtime Task Execution Brief; do not create a plan file per WBS task by default. |
| `test-driven-development` | Prefer test-first for behavior that can be reliably tested. Do not force the ritual for generated code, config, visual-only work, or cases where a pre-code test is impractical; follow the task DoD and Quality Gates. |
| `systematic-debugging` | Strongly recommended for bugs, failing tests, build failures, and integration issues. Find and verify the root cause before changing code. |
| `verification-before-completion` | Strongly recommended before any completion claim. Fresh command output and direct evidence are required. |
| `requesting-code-review` / `receiving-code-review` | Use for substantial changes and before merge when the platform/repository process supports review. Verify reviewer comments against project sources and code. |
| `subagent-driven-development` | Optional only when Antigravity supports the required subagent tools and the work is genuinely separable. Preserve one accountable WBS Owner and do not delegate scope/security decisions. |
| `using-git-worktrees` / branch-finishing skills | Follow only the repository's approved branch/PR conventions. Do not invent a convention, commit to the default branch, or push/merge without authorization. |

### Where Superpowers must not overrule this project

- A request to understand or plan a task is read-only.
- A WBS task's approved record and canonical sources are the specification; do not start a new brainstorming interview when the requirement is already settled.
- Do not create `docs/superpowers/plans/` or one task-context file per WBS item by default.
- Do not autonomously resolve a product, architecture, data, API, security, billing, or scope decision that requires human approval.
- Do not continue through a failed dependency/gate, an irreversible action, a security-sensitive action, or a required human decision.
- Do not claim completion without the verification evidence required by `AGENTS.md` and `QUALITY_GATES.md`.
- The human task Owner and required reviewer retain acceptance authority.

## 5. Future Skill additions

The four project-specific candidates previously listed in this section have now been added as shared Skills in `.agents/skills/` and are included in the inventory above.

Do not add a large catalogue of overlapping Skills. Consider further Skills only when the team repeatedly performs a distinct workflow that is not already covered. Any future Skill must remain procedural, cite the correct project source of truth, and be tested against actual project tasks before becoming a team standard.

## 6. Maintenance

- Keep shared Skills short and focused; move long supporting material into referenced files where useful.
- Update the project adapter when the approved WBS workflow, Quality Gates, or canonical architecture changes.
- Do not duplicate authoritative requirements or copy entire project specifications into Skills.
- Review third-party plugins before installation and after upstream upgrades. Never grant broad permissions or expose project secrets simply to enable a Skill.
- Record shared project Skills in Git. Record third-party plugin installation and version in each member's local Antigravity environment.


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
- Skills must not request peer review, module-owner approval, dependency-owner sign-off, or other teammate approval. The Team Leader is the sole human review/decision authority.
- Skills may recommend external CI/CD, E2E, physical-device, manual, or deployment checks, but if the Agent does not execute them they are Not Run/Not Verified and non-blocking by default unless the Team Leader explicitly requires them.
