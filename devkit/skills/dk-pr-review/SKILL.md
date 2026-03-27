---
name: dk-pr-review
description: Comprehensive PR audit with code quality, security, and scope analysis
command: dk-pr-review
aliases:
  - dkrev
version: 2.0.0
user_invocable: true
context: fork
agent: Explore
tags:
  - git
  - pr
  - review
  - audit
---

# dk-pr-review Skill

**Command:** `/dk-pr-review [PR-number-or-url]` | **Aliases:** `/dkrev`

**Description:** Perform a comprehensive audit of a pull request, analyzing code quality, security, test coverage, and scope.

**Usage:**
- `/dk-pr-review` - Audit the PR for the current branch
- `/dk-pr-review 123` - Audit PR #123
- `/dk-pr-review https://github.com/owner/repo/pull/123` - Audit by URL

## Your Task

Follow this workflow to audit a pull request:

### 0. Present Plan

Before doing anything, present the workflow and ask for approval.

Tell the user the plan:
```
dk-pr-review will:
  1. Identify the target PR (from argument or current branch)
  2. Fetch PR metadata and full diff via gh CLI
  3. Analyze: code quality, security, test coverage, scope, performance
  4. Generate a structured audit report with severity ratings
  5. Offer to post as a GitHub review, save locally, or just view
```

Use `AskUserQuestion`:
- Question: "Ready to review this PR?"
- Options:
  - "Proceed" — start the workflow
  - "Clear context & proceed" — exit gracefully; tell the user: "Run `/clear` to reset this session, then re-run `/dk-pr-review`."
  - "Cancel" — exit silently

---

### 1. Identify the PR

Determine the PR to audit:
- If a number or URL was provided, use it directly
- If no argument, check for a PR on the current branch: `gh pr view --json number,url,title,state`
- If no PR found, inform the user and abort

### 2. Fetch PR Data

Gather comprehensive PR information:
```bash
gh pr view <number> --json number,url,title,state,body,author,baseRefName,headRefName,additions,deletions,changedFiles,reviewDecision,reviews,commits,files
```

Also fetch the diff:
```bash
gh pr diff <number>
```

### 3. Analyze the PR

Read the audit template at `${CLAUDE_PLUGIN_ROOT}/skills/dk-pr-review/templates/AUDIT_TEMPLATE.md` and evaluate these categories:

#### Code Quality
- Are there obvious bugs, logic errors, or edge cases?
- Is the code readable and well-structured?
- Are there code smells (duplication, long functions, deep nesting)?
- Are naming conventions consistent?
- Are there any TODO/FIXME/HACK comments that should be addressed?

#### Security
- Are there hardcoded secrets, tokens, or credentials?
- Is user input properly validated/sanitized?
- Are there SQL injection, XSS, or command injection risks?
- Are sensitive files included (.env, keys, credentials)?
- Are dependencies pinned to specific versions?

#### Test Coverage
- Are new features/changes covered by tests?
- Do tests cover edge cases and error paths?
- Are test descriptions clear?
- Is there a mix of unit and integration tests where appropriate?

#### Scope & Design
- Is the PR focused on a single concern?
- Is the diff size reasonable (flag if >500 lines)?
- Are there unrelated changes mixed in?
- Does the PR description adequately explain the changes?
- Are breaking changes documented?

#### Performance
- Are there potential performance issues (N+1 queries, unnecessary loops)?
- Are large files or datasets handled efficiently?
- Are there memory leaks or resource management issues?

### 4. Generate Audit Report

Generate a structured audit report following the template. Use these severity levels:
- **CRITICAL**: Must fix before merge (security vulnerabilities, data loss risks)
- **HIGH**: Should fix before merge (bugs, missing tests for critical paths)
- **MEDIUM**: Recommended to fix (code quality, minor bugs)
- **LOW**: Nice to have (style, naming, documentation)
- **INFO**: Observations and suggestions

### 5. Present Results

Show the audit report to the user with:
- Overall risk assessment (Low / Medium / High / Critical)
- Summary of findings by category
- Detailed findings with file references and line numbers
- Recommendations

### 6. Offer Actions

After presenting the report, use `AskUserQuestion` to ask:
- Question: "What would you like to do with this review?"
- Options:
  - **Publish to GitHub** — post the report as a GitHub PR review via `gh pr review <number> --body "<report>" [--approve|--request-changes|--comment]`
  - **Save locally** — write the report to a file
  - **Nothing** — no further action

If the user chooses to publish, ask a follow-up with `AskUserQuestion`:
- Question: "Submit as which review type?"
- Options:
  - **Comment** — post without approval decision (`--comment`)
  - **Approve** — approve the PR (`--approve`)
  - **Request changes** — block the PR (`--request-changes`)

## Important Rules
- Be thorough but fair -- acknowledge good patterns, not just problems
- Always provide specific file:line references for findings
- Don't nitpick style if it's consistent within the project
- Focus on substantive issues over cosmetic ones
- If the PR is well-done, say so
- Never auto-approve or auto-reject -- present findings and let the user decide
