---
name: dk-release
description: Interactive release workflow with automated checks and tasks
command: dk-release
aliases:
  - dkr
version: 2.0.0
user_invocable: true
tags:
  - git
  - release
  - github
---

# dk-release Skill

**Command:** `/dk-release [version]` | **Aliases:** `/dkr`

**Description:** Guide the user through the complete software release process with automated checks and tasks.

**Usage:**
- `/dk-release` - Start interactive release process (prompts for version)
- `/dk-release 1.2.3` - Start release process for specific version
- `/dk-release v1.2.3` - Start release process for specific version (with v prefix)

## Configuration

The skill uses `${CLAUDE_PLUGIN_ROOT}/skills/dk-release/release.yaml` for project-specific configuration:
- Default branch, versioning scheme (semver)
- Git branch and tag patterns (including `release/env-version` pattern)
- GitHub integration settings
- Required checks before release

## Workflow Steps

When the user triggers a release, follow these steps:

### 1. Load Configuration and Context
Read the following files:
- `${CLAUDE_PLUGIN_ROOT}/skills/dk-release/release.yaml` - Project configuration
- `${CLAUDE_PLUGIN_ROOT}/skills/dk-release/checklist.md` - Release checklist
- Get current git branch, latest tags, and repository state

### 2. Verify Milestone and Issues (if enabled)
- Run `pwsh -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/skills/dk-release/scripts/check-milestone.ps1" "<milestone-title>"` to check milestone status
- Check if there are open/in-progress issues in the target milestone
- If milestone has open issues, display them with links and ask user how to proceed
- Alert user if issues need requalification, reassignment, or closure
- Provide issue links for easy navigation

### 3. Verify Version Bumps
- Read `release.version_files` from `release.yaml` config
- Read each configured version file and intelligently extract the version number
- Get latest git tags using `git tag -l --sort=-v:refname | head -n 5`
- Compare the extracted versions against the latest git tags
- If version not bumped, propose to update version files

### 4. Pre-release Checklist
Use AskUserQuestion tool to ask about:
- Code quality checks (linting, formatting)
- Tests (unit, integration, property tests)
- Documentation updates
- Any project-specific checks from config

For each incomplete item, offer assistance:
- "Would you like me to run linting for you?"
- "Shall I run the test suite?"
- "Do you need help updating documentation?"

Optionally run CI checks via: `pwsh -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/ci-checks.ps1"`

### 5. Update Release Documentation
- Get commits since last tag: `git log <last-tag>..HEAD --oneline`
- Analyze commit messages and intelligently categorize changes (features, fixes, breaking changes, etc.)
- Generate CHANGELOG entry using `${CLAUDE_PLUGIN_ROOT}/skills/dk-release/templates/CHANGELOG_ENTRY.md` template
- Generate release notes using `${CLAUDE_PLUGIN_ROOT}/skills/dk-release/templates/RELEASE_NOTES.md` template
- Update README.md if version references need updating
- Show changes to user for approval

### 6. Create Release Branch and Tag
- Ensure working tree is clean (git status)
- Ensure main/default branch is up to date
- Run `pwsh -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/skills/dk-release/scripts/create-release.ps1" "<version>"`
  - This will create the branch and tag according to config patterns
- Push to remote: `git push -u origin <release-branch> && git push origin <tag>`

### 7. Verify CI/CD
- Check CI status via: `gh run list --limit 5`
- Get repository info: `gh repo view --json url,nameWithOwner`
- Provide links to:
  - GitHub Actions: `https://github.com/{owner}/{repo}/actions`
  - Releases page: `https://github.com/{owner}/{repo}/releases`
  - Create release: `gh release create <tag> --notes-file <release-notes.md>`
- Show command to monitor deployment status

## Branch Patterns

The skill supports these release branch patterns:
- `release/{version}` - Standard release branch (e.g., `release/1.2.3`)
- `release/{env}-{version}` - Environment-specific release (e.g., `release/prod-1.2.3`)
- Configurable via `git.release_branch_pattern` in release.yaml

## Templates

Templates in `${CLAUDE_PLUGIN_ROOT}/skills/dk-release/templates/`:
- `CHANGELOG_ENTRY.md`: Template for changelog entries
- `RELEASE_NOTES.md`: Template for release notes

## Error Handling

If any step fails:
1. Clearly explain what went wrong to the user
2. Provide specific remediation steps and guidance on how to fix it
3. Ask if user wants to retry or skip the step
4. Never proceed with release if critical checks fail

## Important Rules
- Always verify before making git operations
- Use `gh` CLI for GitHub API interactions when available
- Present generated content for user approval before creating/updating
- Provide clickable links for all GitHub resources
- Do NOT add `Co-Authored-By` -- Claude Code handles that automatically
