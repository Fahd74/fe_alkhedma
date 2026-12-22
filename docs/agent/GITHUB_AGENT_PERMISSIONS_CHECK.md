# GitHub Agent Permissions Check

**Status:** Approved / Active  
**Baseline date:** 08 December 2026  
**Repository:** `Fahd74/Fe-Alkhedma`  
**Applies to:** Antigravity, Codex, OpenCode, and any other AI Agent or coding environment used by the team.

## 1. Purpose and when to run it

This is a tool-agnostic onboarding preflight. It verifies that the GitHub identity and authorization route an Agent will actually use can access this repository and support the team's branch / commit / Pull Request workflow.

Run the check:
- Before the first WBS implementation task performed by each team member through each distinct Agent / GitHub authentication route.
- Again whenever the member changes GitHub account, Agent platform, GitHub integration, CLI credential, token, or repository access.
- Again after any permission-related failure.

Understand and Plan requests remain read-only and do not require branch creation or write-permission validation. The preflight is mandatory before the first implementation edit of an Execute request.

## 2. Agent behavior and permission to run checks

The Agent must first identify the exact GitHub route it will use for repository operations:
1. GitHub CLI plus Git credentials.
2. A platform-native GitHub connector / MCP integration.
3. Another authenticated GitHub API or Git integration supported by the current Agent platform.

The Agent must use the same route for the checks and later GitHub operations whenever possible.

- The checks in Section 3 are read-only. If the Agent has an authorized terminal/tool, it should run them itself in the listed order and inspect exit codes and output.
- If the terminal/tool asks for human approval before running commands, the Agent must request approval and show the exact commands and purpose. It must not silently skip the check.
- If using a platform-native GitHub connector instead of `gh`, the Agent should run equivalent read-only identity and repository-access checks using that same connector.
- If neither a usable CLI nor a GitHub integration is available, ask the member to connect/sign in to the intended GitHub account or authorize the required integration.
- Do not install tools, sign in, refresh credentials, expand token permissions, or change repository access automatically. Ask the member to complete those actions through the official UI / secure authentication flow.
- Never ask the member to paste a token, password, private key, or other secret into chat.

## 3. GitHub CLI check — preferred when the task will use `gh`

Run from the repository workspace, one command at a time, in this order.

### Step 1 — Confirm GitHub CLI is available

```bash
gh --version
```

If the command is unavailable, use the platform-native GitHub integration if that is the actual route for later operations. Otherwise ask the member to install/configure GitHub CLI; do not install it silently.

### Step 2 — Confirm active GitHub authentication

```bash
gh auth status --active --hostname github.com
```

Expected: an active authenticated account for `github.com`, with no authentication error. If no account is active or authentication is expired, stop and ask the member to sign in through `gh auth login` or the approved organization login flow. Do not request or display the token.

### Step 3 — Identify the authenticated account

```bash
gh api user --jq .login
```

Expected: the GitHub login of the team member who is intended to own/run this task. If it is the wrong account, stop and ask the member to switch to the correct account. Do not continue on an assumed identity.

### Step 4 — Verify access to the target repository and default branch

```bash
gh repo view Fahd74/Fe-Alkhedma --json nameWithOwner,viewerPermission,defaultBranchRef --jq '{repository: .nameWithOwner, permission: .viewerPermission, defaultBranch: .defaultBranchRef.name}'
```

Expected:
- `repository` = `Fahd74/Fe-Alkhedma`
- `defaultBranch` = `main`
- `permission` = `WRITE`, `MAINTAIN`, or `ADMIN` for this workflow.

`READ`, `TRIAGE`, `NONE`, a missing repository, or an API error is not sufficient for the complete workflow because the contributor must push a task branch and create a PR. Report the exact result and ask the repository owner/admin to grant suitable access.

### Step 5 — Verify the credential's repository permissions

Do not infer fine-grained token permissions from a successful `gh auth status`, successful repository read, or from the Agent's access to a different GitHub integration.

For a fine-grained Personal Access Token, verify in GitHub Settings that:
- Repository access includes `Fahd74/Fe-Alkhedma`.
- Repository **Contents** is `Read and write`.
- Repository **Pull requests** is `Read and write`.
- Repository **Metadata** is `Read-only` (GitHub requires repository metadata access).

For a GitHub App / platform integration, the app must be installed for this repository and granted equivalent Contents and Pull requests permissions. An OAuth / CLI login must have the required repository access and be authorized for relevant organization / SSO policies.

The member can inspect or adjust these permissions in the credential / app's GitHub settings. The Agent must never request the token value or ask the member to paste secrets. Do not broaden permissions to Administration, Secrets, Actions, or unrelated areas for this workflow.

## 4. If the Agent uses a platform-native GitHub integration

Antigravity, Codex, OpenCode, or another Agent may operate through a GitHub connector rather than the local `gh` CLI. In that case, `gh auth status` may describe a separate local account and is not proof of the connector's identity.

Using the exact integration that will later create the PR, the Agent must verify, where supported:
1. The connected GitHub login / authenticated user.
2. Access to `Fahd74/Fe-Alkhedma`.
3. Effective repository permission sufficient to push a branch and create a PR (Write or higher).
4. Contents write and Pull requests write permissions for the integration.
5. Repository default branch is `main`.

If the connector cannot reveal one of these facts, mark it **Not Verified**. Do not claim the integration is ready based only on a successful read or on a separate CLI login. The real push / PR / reviewer operations in Section 5 provide the operational proof when the first task reaches handoff.

## 5. First real task — verify write operations without a dummy PR

The read-only preflight above does not prove that GitHub will accept writes. The first WBS task is the operational verification; do **not** create a test branch, empty commit, or dummy PR just to test permissions.

After the first real task has passed implementation checks and reached its approved handoff point:

1. Push the actual task branch:

```bash
git push -u origin "$TASK_BRANCH"
```

2. Open the actual task PR targeting `main`:

```bash
gh pr create --repo Fahd74/Fe-Alkhedma --base main --head "$TASK_BRANCH" --title "$PR_TITLE" --body-file "$PR_BODY_FILE"
```

3. If the PR author is not `Fahd74`, `RamezKhaled77` or `unseenameer`, request review from `Fahd74`, `RamezKhaled77` or `unseenameer` (any one review is final; never request review from the PR author themself, so a Fahd-, Ramez- or Amir-authored PR requires no reviewer). If the PR author is `Fahd74`, `RamezKhaled77` or `unseenameer`, skip this step because no reviewer request is required:

```bash
gh pr edit "$PR_NUMBER" --repo Fahd74/Fe-Alkhedma --add-reviewer Fahd74
# or, for a PR not authored by Ramez or Amir:
gh pr edit "$PR_NUMBER" --repo Fahd74/Fe-Alkhedma --add-reviewer RamezKhaled77
# or, for a PR not authored by Ramez or Amir:
gh pr edit "$PR_NUMBER" --repo Fahd74/Fe-Alkhedma --add-reviewer unseenameer
```

4. Verify the PR author and, when applicable, the requested reviewer:

```bash
gh pr view "$PR_NUMBER" --repo Fahd74/Fe-Alkhedma --json url,baseRefName,headRefName,author,reviewRequests
```

Expected: a real PR URL, base branch `main`, and head branch equal to the task branch. If the PR author is not `Fahd74`, `RamezKhaled77` or `unseenameer`, the requested reviewer (whichever of `Fahd74`, `RamezKhaled77` or `unseenameer` was requested, never the author themself) must appear in `reviewRequests`. If Fahd, Ramez or Amir authored the PR, no reviewer request is required; the human Fahd, Ramez or Amir may approve and merge their own PR. An implementing Agent must never approve or merge a PR, including one authored by Fahd.

These are the actual WBS delivery actions, not a separate permission test. If the Agent uses a native integration, it must perform equivalent create-PR, request-review, and get-PR operations through that same integration and verify the returned PR / reviewer data.

When the PR author is none of Fahd, Ramez or Amir, the author must have write access to request a review and the requested reviewer (Fahd, Ramez or Amir) must have access to the repository. If GitHub rejects a required request, preserve the open PR, report the exact non-secret API/CLI error, and ask the Project Owner to resolve the account/repository access issue. No alternate reviewer is required for a Fahd-, Ramez- or Amir-authored PR. This exception applies only to PR review; separately required task acceptance and quality/security gates still apply.

## 6. Security and command-safety rules

- Never run `gh auth token`, print environment variables, inspect credential stores, or display `GH_TOKEN`, `GITHUB_TOKEN`, passwords, private keys, or other secrets as part of this check.
- Never paste, commit, log, or send token values to the Agent conversation.
- Do not use `git push`, PR creation, reviewer requests, permission changes, or other write operations as a preflight probe. Those happen only as part of the actual approved task handoff.
- Do not ask for broad permissions. Request only repository-scoped Contents write, Pull requests write, and required Metadata read, plus normal Git access needed by the selected authentication route.
- If a command fails, preserve its exact non-secret error and identify whether the issue is missing authentication, wrong account, insufficient repository role, missing token/App permission, organization policy / SSO, branch protection, or unavailable tool access.

## 7. Required preflight result

Record the following in the current Task Execution Brief and first-task handoff. Do not store credentials or token values:

```text
GitHub Agent Permissions Check:
- Agent platform / integration:
- Authentication route: GitHub CLI / GitHub App or connector / other
- Authenticated GitHub login:
- Repository: Fahd74/Fe-Alkhedma
- Effective repository permission:
- Default branch:
- Contents write permission: Verified / Not Verified
- Pull requests write permission: Verified / Not Verified
- Preflight result: PASS / PARTIAL / BLOCKED
- First real task push: Pending / Passed / Failed
- First real task PR creation: Pending / Passed / Failed
- Fahd74/RamezKhaled77/unseenameer review request: Pending / Passed / Failed / Not required (PR author is Fahd74, RamezKhaled77 or unseenameer)
- Non-secret errors / required human action:
```

Interpretation:
- **Preflight PASS:** authenticated identity and repository access are verified, and the required permission configuration is confirmed or adequately exposed by the integration.
- **Operationally Verified:** the first real task branch push and PR creation have succeeded; when the PR author is none of `Fahd74`, `RamezKhaled77` or `unseenameer`, the reviewer request also succeeded and PR data confirms it. For a Fahd-, Ramez- or Amir-authored PR, the reviewer-request result is recorded as Not required.
- **PARTIAL / BLOCKED:** do not claim the GitHub delivery workflow is ready. Report the exact unresolved permission or tool gap and request the member's action.

A permission check is required once per team member and distinct Agent/GitHub authentication route. Reuse a previous PASS only when the same member, GitHub account, Agent integration, and credential context are demonstrably unchanged. Repeat after any account, token, app installation, repository access, or platform change.

## 8. Official references

- [GitHub CLI `gh repo view`](https://cli.github.com/manual/gh_repo_view)
- [GitHub CLI `gh pr create`](https://cli.github.com/manual/gh_pr_create)
- [GitHub CLI `gh pr edit`](https://cli.github.com/manual/gh_pr_edit)
- [GitHub CLI `gh pr view`](https://cli.github.com/manual/gh_pr_view)
- [Fine-grained Personal Access Token permission requirements](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens)
- [Requesting a Pull Request review](https://docs.github.com/en/pull-requests/how-tos/create-pull-requests/requesting-a-pull-request-review)
