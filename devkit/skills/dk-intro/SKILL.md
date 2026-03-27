---
name: dk-intro
description: Interactive paginated tour of the DevKit framework. Run entirely inline — no sub-agents. Use when the user wants an overview, intro, presentation, or tour of DevKit. Trigger phrases: "what is devkit", "show me devkit", "intro", "give me an overview", "/intro".
command: dk-intro
aliases:
  - dki
user_invocable: true
tags:
  - intro
  - onboarding
---

# dk-intro Skill

**Command:** `/dk-intro` | **Aliases:** `/dki`

## Rules

- **Never spawn a sub-agent.** Handle all interaction inline.
- Never dump all pages at once — always paginate.
- Always offer navigation after each page via `AskUserQuestion`.
- Keep page content exactly as written — do not summarize or rewrite.

---

## Step 0: Present Plan

Before starting, present what this skill will do and ask for approval.

Tell the user the plan:
```
DevKit Tour — 8 interactive pages:
  1. Welcome
  2. Smart Commits (/dk-commit)
  3. Pull Requests (/dk-pr)
  4. PR Review (/dk-pr-review)
  5. Releases (/dk-release)
  6. Setup & Personalization (/dk-setup)
  7. Extend DevKit (/dk-add-skill)
  8. Getting Started
```

Use `AskUserQuestion`:
- Question: "Ready to start the DevKit tour?"
- Options:
  - "Start tour" — proceed to Page 1
  - "Clear context & start" — exit gracefully; tell the user: "Run `/clear` to reset this session, then re-run `/dk-intro`."
  - "Cancel" — exit silently

---

## The Tour

Run as a paginated interactive tour. Track `currentPage` (1–8) in your context. Start at 1.

### After each page: offer navigation via `AskUserQuestion`

- "Next →" (if not on last page)
- "← Back" (if not on first page)
- "Exit tour" (always)

---

### PAGE 1/8 — Welcome

```
🚀 DEVKIT — GUIDED TOUR
========================

Welcome to Quadratic-Labs' DevKit!

AI coding assistants have changed how we develop — but getting the most
out of them takes the right workflows, habits, and guardrails.

DevKit is a Claude Code plugin that gives you:
  • Smart, safe git workflows  (commits, PRs, releases)
  • Opinionated defaults that prevent common mistakes
  • Personalized behavior based on your experience level
  • A scaffold for building your own custom skills

This tour covers 8 topics. Use the buttons below to navigate.
────────────────────────────────────────────────────────────
```

---

### PAGE 2/8 — Smart Commits

```
📝 SMART COMMITS  (/dk-commit | alias: /dkc)
=============================================

What it does:
  Runs safety checks before every commit to prevent common mistakes.

Safety checks:
  ✓ Are you on a protected branch? (blocks commits to main/master)
  ✓ Are there staged changes?
  ✓ Do staged files match sensitive file patterns?
  ✓ Is the commit message meaningful?

Workflow:
  1. Run /dk-commit
  2. Pre-checks run automatically
  3. Review the commit summary
  4. Confirm or cancel

Why it matters:
  Avoids "oops" commits to main, force-pushes after forgetting to branch,
  and accidental inclusion of secrets or large binaries.
────────────────────────────────────────────────────────────
```

---

### PAGE 3/8 — Pull Requests

```
🔀 PULL REQUESTS  (/dk-pr | alias: /dkpr)
==========================================

What it does:
  Creates or updates PRs with auto-generated titles and descriptions.

Features:
  • Analyzes your commits to write a meaningful PR summary
  • Checks for WIP commits before submitting
  • Verifies branch is pushed to remote
  • Follows your project's PR template (if one exists)

Workflow:
  1. Run /dk-pr
  2. Pre-checks run (WIP commits? Branch pushed?)
  3. PR title + body drafted from your commit history
  4. Review and confirm

Why it matters:
  Consistent PR descriptions make code review faster and easier.
  No more "fix stuff" PR descriptions.
────────────────────────────────────────────────────────────
```

---

### PAGE 4/8 — PR Review

```
🔍 PR REVIEW  (/dk-pr-review | alias: /dkrev)
===============================================

What it does:
  Audits any pull request for code quality, security, test coverage,
  scope, and performance — then lets you publish findings to GitHub.

Analysis categories:
  • Code Quality  — bugs, smells, readability, naming
  • Security      — secrets, injection risks, unvalidated input
  • Test Coverage — new code covered? edge cases tested?
  • Scope         — focused PR? reasonable diff size? clear description?
  • Performance   — N+1 queries, memory leaks, resource handling

Workflow:
  1. Run /dk-pr-review (or /dk-pr-review 123 for a specific PR)
  2. PR metadata and diff fetched via gh CLI
  3. Structured audit report generated with severity ratings
  4. Choose: publish to GitHub as a review, save locally, or just view

Severity levels: CRITICAL / HIGH / MEDIUM / LOW / INFO

Why it matters:
  Catches issues before they land on main — and posts them directly
  to the PR so reviewers have full context.
────────────────────────────────────────────────────────────
```

---

### PAGE 5/8 — Releases

```
🏷️  RELEASES  (/dk-release | alias: /dkr)
==========================================

What it does:
  Manages version bumps, changelog generation, and GitHub releases.

Features:
  • Semver version bump (major / minor / patch)
  • Auto-generates changelog from commits since last release
  • Creates GitHub release with release notes
  • Milestone check (warns if open issues remain)

Workflow:
  1. Run /dk-release
  2. Select version bump type
  3. Review generated changelog
  4. Confirm → GitHub release created

Why it matters:
  Consistent releases with proper changelogs build trust with users
  and make rollbacks easier to track.
────────────────────────────────────────────────────────────
```

---

### PAGE 6/8 — Setup & Personalization

```
⚙️  SETUP  (/dk-setup | alias: /dks)
======================================

What it does:
  Onboards you and adjusts DevKit's verbosity to your experience level.

Experience levels:
  • Beginner     — Detailed explanations, guided steps, extra context
  • Intermediate — Balanced guidance, brief summaries
  • Advanced     — Minimal output, fast execution, no hand-holding

First run:
  DevKit detects your git history to suggest a level.
  You confirm or override. Preferences saved to ~/.devkit/config.yaml

Run again anytime to:
  → View or change your level
  → Reset preferences
  → See all available skills

Why it matters:
  The same tool should feel natural for a junior and a senior dev.
────────────────────────────────────────────────────────────
```

---

### PAGE 7/8 — Extend DevKit

```
🔧 EXTEND DEVKIT  (/dk-add-skill)
===================================

What it does:
  Scaffold new custom skills with the correct file structure and metadata.

Creates:
  • SKILL.md  — instructions for Claude
  • (optional) scripts/, references/, assets/

Best practices enforced:
  ✓ Lowercase-hyphenated skill names
  ✓ Descriptive third-person descriptions with trigger keywords
  ✓ Instructions under 500 lines (split to references/ if longer)
  ✗ No README, CHANGELOG, or docs unless needed

Why it matters:
  DevKit is a framework — your team's workflows should live in custom
  skills too. /dk-add-skill gives you a fast, correct starting point.
────────────────────────────────────────────────────────────
```

---

### PAGE 8/8 — Getting Started

```
✅ GETTING STARTED
===================

Essential commands:
  /dk-setup      — Run this first. Set your experience level.
  /dk-commit     — Your daily commit workflow.
  /dk-pr         — When you're ready to open a PR.
  /dk-pr-review  — Audit a PR before it lands.
  /dk-release    — When you're ready to ship.
  /dk-add-skill  — Build your own custom skills.

Get help anytime:
  /devkit:help   — Troubleshoot issues or ask feature questions.

Contribute:
  → Reviews, ideas, bugs, or PRs are welcome at:
    github.com/Quadratic-Labs/quadratic-claude-marketplace

════════════════════════════════════════════════════════════
  Thanks for taking the tour! Type /dk-setup to get started.
════════════════════════════════════════════════════════════
```
