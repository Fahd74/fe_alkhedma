# Home Services Marketplace — Task Review Workflow

**Status:** Approved / Active
**Version:** 0.1
**Baseline date:** 17 December 2026
**Audience:** Human task Owners, Team Leader, AI Agents and contributors.

> This document defines the two task-level review stages: the Owner's pre-task review before starting work, and the Agent review after each finished part of a task. It builds on the task readiness / pre-flight checklist in [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md) Section 3 and the evidence rules in [QUALITY_GATES.md](QUALITY_GATES.md); it does not duplicate or replace them. Pull Request review is defined in [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md). WBS records, Owners, dependencies and acceptance criteria are read from [TASK_REGISTER.md](TASK_REGISTER.md), which remains the authoritative task record. This document does not reassign Owners, create WBS tasks, change dependencies, or approve implementation.

## 1. The two review stages

Every WBS task passes through two review stages:

1. **Pre-task review** — before starting, the task Owner themself confirms that the dependencies needed to start are present (Section 2).
2. **Post-part review** — when the Owner finishes a part of the task and asks for review, that part is reviewed then: first by the Agent (Section 4), then by a human reviewer under [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).

## 2. Pre-task review (Owner self-review)

The pre-task review is performed by the task Owner themself, with Agent assistance. It is not a reviewer gate and needs no approval from the Team Leader or any other team member.

Before starting, the Owner confirms, using the readiness checklist in [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md) Section 3 and the dependency verification rules in Section 3.1 of that document:

- The exact WBS ID, task title and single human Owner.
- The deliverable, acceptance criteria and Definition of Done.
- Every dependency needed to start, verified from actual artifacts and evidence — not from a target date or an informal statement.
- Applicable gates, contracts, environment, tools and test data.

### 2.1 Partial dependencies

A dependency does not have to be 100% complete before work starts. If the completed part of a dependency unblocks a defined part of this task, the Owner may start that part and finish the rest when the dependency completes. Work must not be built against the unfinished part of a dependency, and no contract, endpoint or behavior may be invented to fill the gap.

### 2.2 Pre-task verdicts

The pre-task review ends with exactly one verdict, recorded in the task execution brief:

- **Ready** — all dependencies needed for the whole task are present and evidenced.
- **Ready — partial** — only part of the dependencies is complete. The verdict must name the unblocked part that may start now and the acceptance criteria deferred until the dependency completes.
- **Blocked** — a dependency, gate, contract or decision needed to start any part is missing. The verdict must name the exact missing evidence or decision, following the blocker report format in [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md) Section 6.1.

## 3. Parts of a task and multiple Pull Requests

- A task may be delivered in parts only because its dependencies are incomplete. Each finished part is submitted as its own Pull Request and is reviewed, accepted and merged on its own under [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md).
- If all dependencies are fully complete, the task must be finished entirely and submitted as **one** Pull Request. Splitting a fully unblocked task into multiple PRs is not permitted.
- Each partial PR must name, in its title or description, the acceptance criteria it covers and the criteria that remain deferred. Merging a partial PR does not complete the task.
- The task stays open in [TASK_REGISTER.md](TASK_REGISTER.md) until its last part is done. Task status is updated only through the approved task-record change process.

## 4. Post-part Agent review

After each finished part of a task — before the part is handed to a human reviewer — the Agent reviews the part with the following checks, as applicable under the matrix in Section 5:

- **Unit Testing** — domain, service, Cubit/Bloc and utility tests for the changed logic.
- **Widget Testing** — Flutter widget tests for changed screens and components.
- **Integration Testing** — cross-layer flows the Agent can execute (for example Flutter feature against a test Backend, or Backend module integration).
- **API Testing** — endpoint, DTO, error, pagination, idempotency and `expectedVersion` behavior against the approved contract.
- **Functional Testing** — the part's user-visible behavior against its acceptance criteria.
- **Regression Testing** — existing relevant test suites re-run to confirm no previously passing behavior broke.
- **Manual Testing** — the Agent performs the executable part (running the app/flows it can drive, inspecting output); the human remainder is recorded as done by the task Owner under Section 6.
- **UI / Figma Verification** — the Agent compares implemented screens and components against the approved Figma design; the human visual remainder is recorded as done by the task Owner under Section 6.
- **Code Review** — the Agent reviews its own diff for scope creep, wrong module ownership, contract drift, security/privacy issues, secrets and regressions.
- **Self-Review** — the Agent re-checks the part against the task brief: scope boundaries, assumptions, and anything claimed but not evidenced.
- **Requirements Verification** — each acceptance criterion covered by this part is mapped to implementation and evidence; deferred criteria are named explicitly.

### 5. Test applicability matrix

Not every check applies to every part. Apply the matrix by work type so recording reflects real checks, not empty boxes:

| Check | Flutter part | Backend part | Docs / framework part |
|---|---|---|---|
| Unit Testing | Required | Required | Not applicable |
| Widget Testing | Required | Not applicable | Not applicable |
| Integration Testing | When applicable | When applicable | Not applicable |
| API Testing | When applicable (consumed contract) | Required | Not applicable |
| Functional Testing | Required | Required | When applicable (rendered/linked output) |
| Regression Testing | Required | Required | When applicable |
| Manual Testing | Required | When applicable | When applicable |
| UI / Figma Verification | Required for UI parts | Not applicable | Not applicable |
| Code Review | Required | Required | Required |
| Self-Review | Required | Required | Required |
| Requirements Verification | Required | Required | Required |

"When applicable" must be resolved per part: either the check runs and its result is recorded, or the record states why it does not apply to this part. A check marked Required that cannot run is recorded as Not Run / Blocked / Skipped with the reason, never as passed.

## 6. Human review and decision steps

- Human review and decision steps need no written confirmation from their owner. They are assumed done as the member progresses and finishes parts of the task.
- The Agent's role is to remind the task Owner of the human step and to record that it was done — not to demand proof or confirmation.
- This rule never covers Agent-executable tests. Those require actual recorded results under [QUALITY_GATES.md](QUALITY_GATES.md) Section 11. A human step being assumed done does not turn an unrun test into a passed test.

## 7. Recording results

- Results of the post-part Agent review are recorded in the appropriate Agent Workflow Markdown files: the PR description and completion report for the part, and gate evidence records where [QUALITY_GATES.md](QUALITY_GATES.md) requires them. `TASK_REGISTER.md` remains the authoritative task record; do not create a competing per-task status file.
- Every applicable check is recorded as **Passed**, **Failed**, **Skipped**, **Blocked** or **Not Run**, with the command/environment and evidence where applicable.
- Skipped and failed tests are recorded by name, with the reason. A skipped test also names the owner responsible for completing it.
- Non-mandatory tests, and tests the member cannot perform (for example CI/CD pipeline checks or external E2E platforms), are recorded as not done with the reason. They do not block Agent handoff, and they must never be reported as passed.
- A **failed test blocks acceptance** of the part unless Fahd (Team Leader) grants an explicit exception, which is recorded with the result.

## 8. Source references

- [`AGENTS.md`](../../AGENTS.md) — repository-wide rules and required reporting.
- [`START_HERE.md`](START_HERE.md) — mandatory context loading and project references.
- [`EXECUTION_WORKFLOW.md`](EXECUTION_WORKFLOW.md) — task readiness / pre-flight, execution lifecycle, branch/PR and handoff protocol.
- [`PR_REVIEW_WORKFLOW.md`](PR_REVIEW_WORKFLOW.md) — human and Agent review of Pull Requests.
- [`QUALITY_GATES.md`](QUALITY_GATES.md) — quality gates and evidence format.
- [`TASK_REGISTER.md`](TASK_REGISTER.md) — Agent-facing WBS records, Owners, dependencies and acceptance criteria.
- [`GOVERNANCE.md`](GOVERNANCE.md) — team ownership rules and governance decisions.
