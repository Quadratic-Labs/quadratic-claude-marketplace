---
name: dk-setup
description: DevKit onboarding and personalization
command: dk-setup
aliases:
  - dks
user_invocable: true
tags:
  - setup
  - onboarding
---

# dk-setup Skill

**Command:** `/dk-setup` | **Aliases:** `/dks`

## Overview

This skill handles user onboarding and preference management for devkit.

## When Invoked

### Step 0: Present Plan

Before doing anything, present the workflow and ask for approval.

Tell the user the plan:
```
dk-setup will:
  1. Check your DevKit config (first run vs returning user)
  2. Ask for your experience level (first run only)
  3. Save preferences to ~/.devkit/config.yaml
  4. Configure script permissions in .claude/settings.local.json
  5. Show available DevKit commands
```

Use `AskUserQuestion`:
- Question: "Ready to run DevKit setup?"
- Options:
  - "Proceed" — start the workflow
  - "Clear context & proceed" — exit gracefully; tell the user: "Run `/clear` to reset this session, then re-run `/dk-setup`."
  - "Cancel" — exit silently

---

### Step 1: Check User Status

Run the check script:
```
pwsh -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/skills/dk-setup/scripts/check-user.ps1"
```

Parse the output sections:
- `---STATUS---`: first_run (true/false), config_path
- `---GIT_USER---`: name, email, commit_estimate
- `---CONFIG---`: existing config if any

### Step 2: Route by Status

**If `first_run: true`** -> First-Time Setup
**If `first_run: false`** -> Returning User Menu

---

## First-Time Setup

### Ask Experience Level
Use AskUserQuestion:

Question: "What's your development experience level?"

| Option | Description |
|--------|-------------|
| Beginner | New to dev, prefer detailed explanations |
| Intermediate | Comfortable with basics, balanced guidance |
| Advanced | Experienced, prefer minimal output |

### Save Preferences
Run:
```
pwsh -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/skills/dk-setup/scripts/save-user.ps1" -Level <level> -Name "<name>"
```

### Configure Script Permissions
Inform the user: "Configuring the project so skill scripts run without permission prompts..."

Run:
```
pwsh -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/skills/dk-setup/scripts/configure-permissions.ps1"
```

Parse output sections:
- `---RESULT---`: settings_path, status (`updated` or `already_configured`), added (list of entries added)
- `---ERROR---`: message

On `status: updated` — tell the user which entries were added to `.claude/settings.local.json`.
On `status: already_configured` — note that permissions were already in place.
On error — warn the user but continue setup; they can run `/dk-setup` again to retry.

### Confirm & Show Skills
Explain what their level means, then show:
```
Available devkit commands:
  /dk-commit   (dkc)  - Smart commits with safety checks
  /dk-pr       (dkpr) - PR creation with auto-generated descriptions
  /dk-audit    (dka)  - Audit a pull request
  /dk-release  (dkr)  - Release workflow with changelog
  /dk-setup    (dks)  - This setup (run again to change)
  /dk-scaffold (dksc) - Project scaffolding
```

---

## Configure Script Permissions

This step adds one `permissions.allow` entry per known skill script to `.claude/settings.local.json`,
so each script is approved automatically without prompting the user.

Each entry uses the pattern `Bash(pwsh *skills/<path>.ps1*)`, which matches `pwsh` followed by
any flags, the stable relative path of the script, and any optional trailing arguments. This is
scoped to the specific script file rather than allowing all `pwsh` invocations.

Current entries managed:
- `Bash(pwsh *skills/dk-setup/scripts/check-user.ps1*)`
- `Bash(pwsh *skills/dk-setup/scripts/save-user.ps1*)`
- `Bash(pwsh *skills/dk-setup/scripts/configure-permissions.ps1*)`
- `Bash(pwsh *skills/dk-commit/scripts/pre-checks.ps1*)`
- `Bash(pwsh *skills/dk-pr/scripts/pre-checks.ps1*)`
- `Bash(pwsh *skills/dk-release/scripts/check-milestone.ps1*)`
- `Bash(pwsh *skills/dk-release/scripts/create-release.ps1*)`
- `Bash(pwsh *skills/anchors/lint.ps1*)`
- `Bash(pwsh *skills/anchors/parser.ps1*)`

The script walks up from `$PWD` to find the nearest `.claude` directory, reads or creates
`settings.local.json`, merges any missing entries, and writes it back.

---

## Returning User Menu

### Show Current Settings
Display level and preferences from config.

### Offer Options
Use AskUserQuestion:

| Option | Action |
|--------|--------|
| View my settings | Show full config |
| Change level | Re-run level selection |
| Reset preferences | Delete config, re-onboard |
| Show skills | List available skills |
| Configure permissions | Re-run permission setup for skill scripts |

### Change Level
1. Ask new level
2. Run save-user.ps1 with new level
3. Confirm

### Configure Permissions
Run configure-permissions.ps1 (same as in First-Time Setup) and report the result.

### Reset
1. Confirm deletion
2. Delete config file
3. Re-run first-time setup

---

## Error Handling
- Config not writable -> warn, continue
- Script fails -> ask directly, save manually

## Important Rules
- Adapt explanations to user level
- Don't overwhelm beginners
- Keep it brief for advanced users
- No sub-agent spawning -- handle everything directly
