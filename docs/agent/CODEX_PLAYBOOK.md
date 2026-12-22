# Home Services Marketplace — Codex Testing & Review Playbook

**Status:** Active Agent guidance  
**Version:** 1.0  
**Audience:** Human task Owners, Technical Lead, Codex and other AI coding agents.

> Codex is an execution assistant. The named human Owner remains accountable for requirements, implementation, evidence, fixes and acceptance; PRs authored by other team members are reviewed by Fahd, Ramez or Amir (any one final; see [PR_REVIEW_WORKFLOW.md](PR_REVIEW_WORKFLOW.md)), and cross-module/architecture decisions remain Fahd's. This playbook is reusable guidance, not a WBS register, approval record, or substitute for task-specific acceptance criteria.

## 1. How to use this playbook

1. Identify the exact WBS ID and human Owner in [TASK_REGISTER.md](TASK_REGISTER.md).
2. Read [AGENTS.md](../../AGENTS.md), [EXECUTION_WORKFLOW.md](EXECUTION_WORKFLOW.md), the task's acceptance criteria, and the applicable module context.
3. Confirm the required repository, SDK/toolchain, test environment, fixtures and credentials are available.
4. Choose only the relevant work type and prompt below. Do not load or apply every prompt to every task.
5. Report exact commands, exit codes, test counts, failures, skipped tests, changed files and evidence. Never claim a command or test passed unless it was actually run.

## 2. Codex capability and human responsibility matrix

| Work type | Codex may do | Prerequisites | Human check still required |
|---|---|---|---|
| Static analysis / lint | Run `flutter analyze`, Dart format checks, Python/type checks, dependency and security scans; report findings and make task-scoped fixes when authorized. | Repository checked out; SDK/toolchain installed; project instructions available. | Owner reviews meaningful changes and verifies no scope regression. |
| Unit / widget tests | Create or update deterministic tests, run suites, inspect failures, repair task-caused defects and rerun. | Test framework/dependencies and deterministic test data available. | Owner confirms assertions represent SRS behavior and reviews flaky or weakened tests. |
| Flask API / database tests | Run `pytest` and Firestore Emulator tests; test transactions, idempotency, `expectedVersion`, DTOs and authorization. | Firebase Emulator configured; seed fixtures; environment variables; no production secrets. | Owner checks test data, transaction assumptions, authorization boundaries and Rules coverage. |
| Offline / conflict tests | Test Drift migrations, SQLCipher/Keystore integration where testable, TTL boundaries, cache fallback, draft persistence, stale versions and explicit retry behavior. | Flutter/Android build setup; deterministic clock/network fakes; emulator or test device. | Physical network toggling and actual Android Keystore behavior require device verification. Follow [Offline & Sync context](modules/cross-cutting/offline-and-sync.md). |
| End-to-end tests | Write/run Flutter `integration_test` suites against test Backend/Emulators; capture logs and screenshots. | Test accounts, emulator/device, deployed test Backend, seeded data and stable test environment. | Fahd accepts scenario coverage and interprets failures; at least one manual end-to-end rehearsal is required. |
| Load testing | Prepare scripts (for example, Locust or k6), run the approved 25-user profile and produce percentile reports. | Deployed non-production environment, test data, network access and safe test window. | Human validates environment realism, external-latency exclusions and that no production data was touched. |
| Code review | Review uncommitted changes, commits or branch diffs; report prioritized bugs, security concerns and regressions. | Repository and target diff/branch accessible. | Human Owner resolves findings; the Fahd-or-Ramez-or-Amir PR review (any one final) accepts the change, and cross-module/security-sensitive decisions remain Fahd's. |
| External provider checks | Run adapter tests and authorized live checks when credentials/network access are available. | Dedicated test credentials for Brevo, FCM, Supabase and hosting; secrets injected securely, never committed. | Human verifies domain ownership, current free-tier constraints, physical push receipt, privacy and the no-billing requirement. |
| Release checks | Build APK, run smoke checks, inspect CI logs and prepare release notes. | Pinned SDK/build environment, signing configuration handled securely and test Backend URL. | Human installs APK on a supported Android device and approves the final demo. |

## 3. Universal execution and safety rules

- Codex works only within the assigned WBS scope and the Owner's instructions. It must not silently expand scope, create unrelated features, or change authoritative requirements/contracts.
- Keep exactly one human Owner per WBS task. Codex is never a task Owner and cannot accept its own work.
- Use test accounts and non-production environments. Never use production data for routine tests or disclose credentials in prompts, logs, commits or generated reports.
- Do not expose Firebase Admin/service-account credentials, FCM server credentials, OTP secrets, passwords, refresh tokens, storage secrets or signing keys to Flutter or source control.
- Do not weaken tests, authorization, validation, security rules, acceptance assertions or rate limits just to obtain a passing result.
- Separate automated evidence from physical/manual verification. A test emulator does not prove real Android notification permission, push delivery, network loss/recovery, APK installation or the final demo rehearsal.
- A generated file, commit, successful build, mock, local adapter test or single passing command does not prove a task or integration gate is complete.
- The AI Agent must truthfully state when Codex runtime, repository checkout, SDKs, Emulator, credentials or target environment are not connected and therefore a test could not be run.

## 4. Reusable prompts

Use the following prompts after replacing bracketed placeholders with the current task/diff/environment details. Preserve the scope and safety constraints.

### 4.1 Pre-merge test run

**When:** Before a WBS task is moved to In Review.

> Read `AGENTS.md`, `docs/agent/TASK_REGISTER.md`, the assigned task's acceptance criteria, and its relevant module contexts. Task: [WBS ID]. Do not change scope. Run the formatter, static analysis, and all relevant unit/widget/API/Firestore Emulator tests. Fix only defects caused by this task. Report every command, exit code, test count, failures, skipped tests and files changed. Do not claim a test passed unless you ran it.

**Required output:** Reproducible test log, changed-file list, evidence, and unresolved issues.

### 4.2 Security review

**When:** Before the Security Gate or a security-sensitive merge.

> Review this diff against the authorization matrix, SRS v2.1, Architecture guardrails and the assigned task. Check role escalation, wrong-owner access, non-participant Booking/Chat access, direct client business writes, account-state bypass, secret leakage and stale-state/version bypass. Do not modify code. Rank findings by severity and cite exact file/line locations. Distinguish exploitable defects from missing evidence.

**Required output:** Prioritized findings with severity, exploit preconditions, affected file/line and recommended disposition.

### 4.3 Offline / conflict review

**When:** Before Offline task acceptance.

> Review local persistence and synchronization against `docs/agent/modules/cross-cutting/offline-and-sync.md` and Architecture v1.0.1. Verify SQLCipher/Keystore boundary, `owner_uid` isolation, TTL behavior, stale-cache fallback, draft retention, explicit-only submission, `expectedVersion`, idempotency-key reuse and HTTP 409 review. Verify there is no offline business-write queue, automatic draft submission, background mutation retry or Last Write Wins. Run deterministic tests where the environment permits; do not add background draft sending.

**Required output:** Pass/fail matrix per requirement, commands and logs, defects, missing tests and physical-device checks still required.

### 4.4 End-to-end execution

**When:** `TEST-E2E-01` and final regression.

> Run the core Customer/Provider end-to-end scenarios in the designated non-production test environment. Use only seeded test accounts. Do not use production services or data. Capture the run report, screenshots/logs, failed steps, flaky tests and exact environment/build details. Do not silently weaken assertions to make tests pass. Identify which acceptance criteria each scenario covers.

**Required output:** Scenario matrix, run artifacts, defect list, environment/build identifiers and untested scenarios.

### 4.5 Final diff review

**When:** Before Fahd's final Go/No-Go.

> Review the complete release diff against `main`, SRS v2.1, MVP Scope Baseline v1.1, Architecture v1.0.1 and the applicable task acceptance records. Focus on authorization, transactions, data consistency, media limits, excluded MVP scope, secrets, the Firebase Spark/no-billing constraint and critical UX failures. Do not edit code. Separate blocking from non-blocking findings and cite exact files/lines.

**Required output:** Blocking/non-blocking findings, file/line references, risk rating and recommended disposition.

## 5. Manual / physical verification boundary

The following require a human or a real supported device/service; automated assistance alone is insufficient:

- Actual Android notification permission behavior and push receipt.
- Real connectivity loss, weak/intermittent network and reconnect behavior.
- Android Keystore / SQLCipher compatibility and encrypted local data behavior on supported devices.
- Installing and launching the APK on the supported Android version/device matrix.
- Live provider checks requiring human domain/account ownership, current provider free-tier limits, privacy settings or sender verification.
- Final professor/demo rehearsal and human Go/No-Go.

## 6. Source and maintenance

- WBS identity, Owner, dependencies, deliverables, acceptance criteria, Definition of Done and start gates are read from [TASK_REGISTER.md](TASK_REGISTER.md).
- Project behavior, scope and technical architecture remain governed by the SRS, MVP Scope Baseline and System Architecture through [DOCUMENT_AUTHORITY.md](DOCUMENT_AUTHORITY.md).
- Quality gates and evidence requirements remain in [QUALITY_GATES.md](QUALITY_GATES.md).
- Update this playbook only when the approved Codex workflow or safety boundaries change. Do not copy task-specific Owners, statuses or acceptance criteria into this file.
