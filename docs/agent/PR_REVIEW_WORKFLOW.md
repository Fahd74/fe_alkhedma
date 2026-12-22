# Home Services Marketplace — Pull Request Review Workflow

**Status:** Approved / Active
**Version:** 0.1
**Baseline date:** 17 December 2026
**Audience:** Human task Owners, Team Leader, AI Agents and contributors.

> This document defines how a finished part of a task is reviewed as a Pull Request: who reviews it, what the Agent checks to prepare the human reviewer's decision, and what the review output contains. Task-level review stages are defined in [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md); execution, branch and handoff rules are in [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md); evidence rules are in [QUALITY_GATES.md](QUALITY_GATES.md). WBS records remain authoritative in [TASK_REGISTER.md](TASK_REGISTER.md). This document does not approve implementation and does not change product requirements, scope or architecture.

## 1. When PR review happens

- When a team member finishes a part of a task and asks for review, that part is reviewed then, as its own Pull Request targeting `main`.
- A task is split into multiple PRs only when its dependencies are incomplete; each part is reviewed, accepted and merged on its own. If all dependencies are fully complete, the task is finished entirely and submitted as one PR. See [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 3.
- Each PR names the acceptance criteria it covers and the criteria still deferred. The task stays open in `TASK_REGISTER.md` until its last part is done.
- Before requesting human review, the part must have passed the post-part Agent review in [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 4, with results recorded as required there.

## 2. Who reviews

- The human reviewers are **Fahd** (Team Leader, GitHub `Fahd74`), **Ramez** (GitHub `RamezKhaled77`) and **Amir** (GitHub `unseenameer`), with exactly the same review and PR permissions for Ramez and Amir.
- Either one reviewing and accepting a PR is final. Both reviews are **not** required, and no other team-member approval is required.
- Ramez's and Amir's review authority covers accepting or requesting changes on the implementation. Neither has **authority to change SRS, scope or architecture decisions**; any finding that requires such a change is escalated to Fahd, whose decision is required.
- A PR authored by Fahd, Ramez or Amir requires no reviewer; each may approve and merge their own PRs, including PRs they fixed, without the other's review. Recorded agent-executable test results remain mandatory before self-merge. A PR authored by any other team member is reviewed by Fahd, Ramez or Amir, whichever reviews it first.
- The Agent must never approve or merge a PR, close a task PR, or enable auto-merge. The Agent prepares the review; the acceptance and merge decision belongs to the human reviewer.

## 3. Agent PR review

The Agent review prepares the human reviewer's decision. It covers:

1. **Recorded-results review** — read the results recorded in the Agent Workflow Markdown files (PR description, completion report, gate evidence) and confirm there are no hidden problems: no unrecorded skipped or failed tests, no check claimed passed without a recorded result, and no deferred criterion presented as covered.
2. **Code Review** — read the diff for correctness, logic errors, scope creep, wrong module ownership, security/privacy issues, secrets, and regressions.
3. **Requirements Review** — map the PR against the task's acceptance criteria and Definition of Done in `TASK_REGISTER.md`: what is done, what remains, what was implemented wrongly, and what failed.
4. **Architecture Review** — check the change against [ARCHITECTURE_GUARDRAILS.md](ARCHITECTURE_GUARDRAILS.md) and the approved Architecture: module boundaries, domain ownership, Offline rules, and prohibited patterns.
5. **API / Contract Review** — verify endpoints, DTO fields, status values, error behavior, idempotency and `expectedVersion` handling against the real Backend contract (OpenAPI / contract documents), never against an assumed contract. An invented endpoint, field or status is a blocking finding.
6. **UI / Figma Review** — for UI parts, compare implemented screens and components against the approved Figma project: https://www.figma.com/design/Sodo0v1LRx38E9b7aJMl0o/Untitled?node-id=30-208&p=f&t=qtE2AiR9leDokCe1-0 — layout, Design System components, Arabic RTL and accessibility semantics. The Agent performs the executable/comparison part; the human visual remainder is recorded as done by the task Owner under [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 6.
7. **Task-state review** — state plainly what of the task is done, what remains, what was done wrongly, and what failed, including dependency impact on other tasks.

### 3.1 Execution check

- The Agent actually runs the checks it can execute on the PR head: Backend test suites, and Flutter `analyze` and tests for Flutter PRs. Author-reported numbers are verified, not repeated.
- CI/CD pipeline checks are excluded from the Agent execution check and recorded as not done.
- A check that cannot run (missing SDK, emulator, device, credentials or live service) is recorded as **Not Run / Blocked** with the reason. Never claim an unrun check passed.
- A failed test blocks an accept recommendation unless Fahd grants an explicit exception. A skipped test must carry a reason and an owner for completing it.

## 4. Verdict and recommendation

Every Agent PR review ends with one verdict and a recommendation to the human reviewer:

- **Ready for acceptance** — recommend accept and merge, with the evidence that supports it.
- **Needs changes** — recommend requesting changes; list each finding with severity, file reference, and what must change.
- **Blocked** — the PR cannot be accepted yet (for example merge conflicts, missing dependency evidence, or a superseded rule); state the exact blocker and what unblocks it.

The recommendation states why: what was reviewed, what succeeded, what failed, and what remains. The human reviewer makes the final accept/merge or reject decision.

## 5. Feedback to the PR Owner

The review output includes feedback addressed to the PR Owner that the reviewer can send as-is. It states:

- The verdict in one line.
- What is missing or wrong, ordered by severity, with file references.
- Exactly what the Owner must fix or complete, including any deferred acceptance criteria and skipped/failed tests with their reasons.
- What happens next (re-review of the same PR, or the remaining parts of the task).

Human review and decision steps recorded in the feedback follow [TASK_REVIEW_WORKFLOW.md](TASK_REVIEW_WORKFLOW.md) Section 6: assumed done as the member progresses, reminded by the Agent, and recorded — never demanded as written confirmation. Agent-executable test results are the exception and always require actual recorded results.

## 6. Source references

- [`AGENTS.md`](../../AGENTS.md) — repository-wide rules and required reporting.
- [`START_HERE.md`](START_HERE.md) — mandatory context loading and project references.
- [`TASK_REVIEW_WORKFLOW.md`](TASK_REVIEW_WORKFLOW.md) — pre-task Owner review and post-part Agent review.
- [`EXECUTION_WORKFLOW.md`](EXECUTION_WORKFLOW.md) — execution lifecycle, branch/PR discipline and handoff.
- [`QUALITY_GATES.md`](QUALITY_GATES.md) — quality gates and evidence format.
- [`ARCHITECTURE_GUARDRAILS.md`](ARCHITECTURE_GUARDRAILS.md) — technical invariants checked in Architecture Review.
- [`TASK_REGISTER.md`](TASK_REGISTER.md) — Agent-facing WBS records, Owners, dependencies and acceptance criteria.
- [`GOVERNANCE.md`](GOVERNANCE.md) — team ownership rules and governance decisions.
