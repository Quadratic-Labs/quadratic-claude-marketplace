---
name: anchors
description: understand code structure through parsing code anchors
command: anchors
aliases:
  - at
  - anchors-lint
user_invocable: true
tags:
  - explore
  - plan
  - navigate
---

# anchors Skill

This skill has two modes depending on the command used:

| Command         | Purpose                                              |
|-----------------|------------------------------------------------------|
| `/anchors` `/at`| Parse anchor structure and navigate the codebase     |
| `/anchors-lint` | Lint anchor metadata for errors and warnings         |

Jump to the relevant section below.

---

## Proactive Use — Anchors Before Exploration

**Before using Glob, Grep, Read, or any explore agent to navigate the codebase, ALWAYS run the anchors parser first.** This applies even when the user has not explicitly invoked `/anchors`.

Decision flow:

1. Run the parser (see Step 1 in the Workflow section below).
2. If anchors are found, use their metadata to answer the query or navigate precisely.
3. Fall back to Glob / Grep / Read **only** when:
   - No anchors are found in the output, OR
   - The specific information you need (e.g. a raw symbol, line-level detail) is not captured in any anchor metadata.

Do not load files speculatively. Anchor metadata resolves most structural questions without touching source code.

---

## Anchor Syntax

Anchors are `region … endregion` blocks whose name **starts with `@`**, with an
optional YAML header. Any single-line comment style is supported: `#`, `//`, `--`.

Region blocks whose name does **not** start with `@` are ignored by the parser
and may be used freely for editor folding.

```python
# region @auth.module
# ---
# role: api
# intent: handles JWT authentication and session lifecycle
# description: >
#   Validates tokens, issues sessions, and manages token refresh.
#   Used by all protected endpoints.
# rules:
#   - MUST validate token expiry before granting access
#   - MUST NOT store raw passwords
# dependencies:
#   - @user.repository
#   - @token.store
# aliases:
#   - auth
#   - login
# triggers:
#   - how does login work
#   - where is token validated
# ---

... code ...

# ---
# endregion
```

The YAML block is **optional**. A bare `# region @name / # endregion` pair is
still a valid anchor — it simply has no metadata.

Plain regions (no `@`) are **not** anchors:

```python
# region helpers   ← folding only, invisible to the parser
...
# endregion
```

---

## Workflow

### 1. Parse Anchors

Before running the parser, tell the user:

> **Running the anchors parser** — a read-only PowerShell script that scans your project files for `@anchor` region blocks and returns their names, locations, and metadata as JSON. It reads files only and makes no changes to your code.

Then run:

```
pwsh .claude/skills/anchors/parser.ps1 [-Path <dir>] [-Extensions <ext1,ext2,...>]
```

The script writes JSON to stdout. **Read the JSON directly from the Bash tool output — do NOT redirect to a file or run a secondary parsing command.**

| Flag           | Default                              | Purpose                          |
|----------------|--------------------------------------|----------------------------------|
| `-Path`        | `.`                                  | Root directory to scan           |
| `-Extensions`  | `py,ps1,ts,js,cs,go,java,rb,rs`      | Comma-separated file extensions  |

The JSON output has two top-level keys:

```jsonc
{
  "anchors": [
    {
      "anchor": "AuthModule",
      "file":   "/abs/path/to/auth.py",
      "start":  12,           // 1-based line number of the # region line
      "end":    87,           // 1-based line number of the # endregion line
      "metadata": {
        "role": "api",
        "intent": "handles JWT authentication and session lifecycle",
        "aliases": ["auth", "login"],
        "dependencies": ["UserRepository", "TokenStore"],
        "rules": ["MUST validate token expiry ..."],
        "triggers": ["how does login work"]
      }
    }
  ],
  "errors": [
    {
      "file":      "/abs/path/to/broken.py",
      "anchor":    "BrokenRegion",
      "startLine": 42,
      "error":     "Missing endregion for anchor 'BrokenRegion'"
    }
  ]
}
```

### 2. Handle Parser Errors

If `errors` is non-empty **before doing anything else**:

1. Show the user a table: file path, anchor name, line, error message.
2. Ask: *"These anchor blocks are malformed. Would you like me to fix them?"*
3. If yes — use `file` + `startLine` to Read the relevant lines, then propose
   a corrected region block. Common issues and fixes:

   | Error message                          | Likely cause & fix                                      |
   |----------------------------------------|---------------------------------------------------------|
   | `Unclosed YAML block`                  | Missing closing `# ---` line — add it after the YAML   |
   | `Missing endregion`                    | Add `# endregion` at the correct closing brace/line     |
   | `YAML parse error`                     | Indentation or colon issue in the YAML — show diff      |

### 3. Understand the Structure

From the `anchors` array, build and display a structural overview **without
loading any code**:

- Group anchors by `file` and by `role`
- List anchor names and their `aliases`
- Show the `intent` for each (one-line summary)
- Highlight the dependency graph (`dependencies` fields)

Anchor metadata alone often resolves the query — do not load code prematurely.

### 4. Targeted Code Loading

Load code **only** for the anchors relevant to the user's query.

Use `start` and `end` line numbers for precise navigation:

- **Read** `file` from line `start` to `end`
- **Grep** within the `start`–`end` range for specific symbols

When following `dependencies`, resolve each value to anchors using this order:

1. **Exact match** — dependency value equals `anchor` name (e.g. `models.run` → anchor `models.run`)
2. **Prefix match** — dependency value is a namespace prefix; match all anchors whose name starts with `<value>.` (e.g. `types` → anchors `types.std`, `types.time`)

Load all resolved anchors transitively (their dependencies too) until no new anchors are added.

### 5. Natural Querying

Match user queries against anchor metadata:

| Query form                             | Match strategy                           |
|----------------------------------------|------------------------------------------|
| "Show me the auth region"              | Anchor name or `aliases`                 |
| "Find all API regions"                 | Filter by `role: api`                    |
| "What depends on UserRepository?"      | Search `dependencies` edges              |
| "How does login work?"                 | Match against `triggers` phrases         |

### 6. Efficiency

- Cache the parsed JSON for the duration of the session.
- Re-run the parser only if you detect file changes.
- Lead with metadata; load code only when metadata is insufficient.

---

## Metadata Field Reference

### `role`
Architectural classification. Examples: `datatype`, `computation`, `core`,
`api`, `util`, `adapter`, `orchestration`.
Enables filtering by architectural layer.

### `intent`
One-line purpose statement. Used for semantic retrieval and prompt routing.

### `description`
Expanded explanation optimised for LLM contextual grounding (not a docstring).

### `rules`
Machine-enforceable expectations using modal language:
**MUST**, **MUST NOT**, **SHOULD**, **CANNOT**, **MAY**.

### `dependencies`
Explicit region-level dependency list. Enables deterministic context expansion
and impact analysis during refactors.

### `aliases`
Short alternative names for the region. Enables natural language references
("show me auth" → anchor with `aliases: [auth, login]`).

### `triggers`
Trigger phrases that map natural language queries to this region.

---

## `/anchors-lint` — Lint Workflow

### 1. Run the Linter

Before running the linter, tell the user:

> **Running the anchors linter** — a read-only PowerShell script that parses your project's `@anchor` region blocks and checks them for structural issues (duplicate names, unresolved dependencies, dependency cycles, missing intent). It reads files only and makes no changes to your code.

Then run:

```
pwsh .claude/skills/anchors/lint.ps1 [-Path <dir>] [-Extensions <ext1,ext2,...>]
```

The linter invokes `parser.ps1` internally then performs semantic validation.
The JSON output shape:

```jsonc
{
  "summary": { "anchors": 14, "errors": 2, "warnings": 3 },
  "issues": [
    {
      "severity":  "error",
      "rule":      "unresolved-dependency",
      "anchor":    "models.run",
      "file":      "/abs/path/to/models.py",
      "startLine": 18,
      "message":   "Dependency 'nonexistent' does not match any anchor"
    }
  ]
}
```

### 2. Rules

| Severity  | Rule                   | Description                                                  |
|-----------|------------------------|--------------------------------------------------------------|
| `error`   | `duplicate-anchor`     | Two anchors share the same name                              |
| `error`   | `unresolved-dependency`| A `dependencies` value matches no anchor (exact or prefix)   |
| `error`   | `dependency-cycle`     | A cycle exists in the dependency graph                       |
| `warning` | `missing-intent`       | An anchor has no `intent` field                              |

### 3. Present Issues to the User

Display a grouped summary:

```
2 errors, 3 warnings across 14 anchors

Errors:
  • unresolved-dependency  models.run      models.py:18   Dependency 'nonexistent' ...
  • dependency-cycle       models.job      models.py:222  Cycle: models.job → ...

Warnings:
  • missing-intent         Logger          logger.py:33   No 'intent' field
```

### 4. Offer to Fix

Ask: *"Would you like me to fix these issues?"*

For each fixable issue, use `file` + `startLine` to Read the anchor block and
propose a targeted edit:

| Rule                    | Fix strategy                                              |
|-------------------------|-----------------------------------------------------------|
| `missing-intent`        | Add `intent:` line to the YAML block                     |
| `unresolved-dependency` | Correct the typo, add the missing anchor, or remove the dep |
| `duplicate-anchor`      | Rename one of the duplicates                              |
| `dependency-cycle`      | Remove or redirect one edge to break the cycle            |
