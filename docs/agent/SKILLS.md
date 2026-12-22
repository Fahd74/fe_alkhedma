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
| `requesting-code-review` / `receiving-code-review` | Use only for the required Fahd-or-Ramez-or-Amir review (any one final) of PRs authored by other members. Do not request reviews from other team members or for Fahd-, Ramez- or Amir-authored PRs. |
| `subagent-driven-development` | Optional only when Antigravity supports the required subagent tools and the work is genuinely separable. Preserve one accountable WBS Owner and do not delegate scope/security decisions. |
| `using-git-worktrees` / branch-finishing skills | Follow only the repository's approved branch/PR conventions. Do not invent a convention, commit to the default branch, or push/merge without authorization. |

### Where Superpowers must not overrule this project

- A request to understand or plan a task is read-only.
- A WBS task's approved record and canonical sources are the specification; do not start a new brainstorming interview when the requirement is already settled.
- Do not create `docs/superpowers/plans/` or one task-context file per WBS item by default.
- Do not autonomously resolve a genuinely unresolved product, architecture, data, API, security, billing, or scope decision; escalate it only to the Team Leader. Do not request routine approval from any other team member.
- Do not continue through a failed dependency/gate, an irreversible action, a security-sensitive action, or a required human decision.
- Do not claim completion without the verification evidence required by `AGENTS.md` and `QUALITY_GATES.md`.
- The task Owner makes the final handoff; Fahd, Ramez or Amir (any one final) is the required PR reviewer for PRs authored by other team members.

## 5. Future Skill additions

The four project-specific candidates previously listed in this section have now been added as shared Skills in `.agents/skills/` and are included in the inventory above.

Do not add a large catalogue of overlapping Skills. Consider further Skills only when the team repeatedly performs a distinct workflow that is not already covered. Any future Skill must remain procedural, cite the correct project source of truth, and be tested against actual project tasks before becoming a team standard.

## 6. Maintenance

- Keep shared Skills short and focused; move long supporting material into referenced files where useful.
- Update the project adapter when the approved WBS workflow, Quality Gates, or canonical architecture changes.
- Do not duplicate authoritative requirements or copy entire project specifications into Skills.
- Review third-party plugins before installation and after upstream upgrades. Never grant broad permissions or expose project secrets simply to enable a Skill.
- Record shared project Skills in Git. Record third-party plugin installation and version in each member's local Antigravity environment.


## 7. Applying the approved review and verification policy

All Skills and upstream Superpowers methods are subordinate to the Agent Workflow Governance Decisions dated 14 and 17 December 2026 (see [GOVERNANCE.md](GOVERNANCE.md)):

- Do not request review or approval from any team member other than the Fahd-or-Ramez-or-Amir PR review (any one final) for PRs authored by other members.
- Do not request a reviewer for a Fahd-, Ramez- or Amir-authored PR; a Fahd-, Ramez- or Amir-authored PR requires no reviewer.
- Run relevant checks that the Agent can execute. Checks unavailable to the Agent (including external CI/CD, E2E platforms, physical/manual verification, or third-party reviews) must be reported honestly but are not Agent-handoff blockers.
- Skills may recommend additional checks, but must not turn an unavailable or non-Agent-executable check into a mandatory human approval gate.
