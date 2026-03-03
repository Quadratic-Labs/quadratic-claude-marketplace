---
name: dk-scaffold
description: Language-agnostic project scaffolding with CLAUDE.md generation
command: dk-scaffold
aliases:
  - dksc
version: 3.0.0
user_invocable: true
tags:
  - scaffold
  - setup
  - project
---

# dk-scaffold Skill v3

**Command:** `/dk-scaffold` | **Aliases:** `/dksc`

**Description:** Scaffold a new project or add structure to an existing one. Conducts a structured discovery phase, synthesizes a concrete plan for approval, then generates all files dynamically from gathered context — no static templates.

---

## Your Task

Follow these 7 phases in order. Save state after each answer so progress survives session interruption.

---

## Phase 1 — Discovery

Conduct 5 question rounds using `AskUserQuestion`. After **each** answer, append/update `.claude/scaffold-context.json` so context persists if the session is interrupted. Create the file if it does not exist.

### Step 1.1 — Project Description

Ask:
> "What is this project? Describe its purpose, what it does, and who uses it."

- Use a free-text prompt (the user will select "Other" and type their answer)
- Options: `["Describe the project (type below)"]`
- Save result as `description` in `.claude/scaffold-context.json`

### Step 1.2 — Programming Languages

Ask:
> "What programming language(s) will this project use? (comma-separated, e.g. \"Python, TypeScript\")"

- Options: `["Enter languages"]` — user types in Other
- Parse the answer into a list; lowercase, trim whitespace
- Save as `languages` (array) in `.claude/scaffold-context.json`

### Step 1.3 — Project Layout

Ask:
> "What is the overall project layout?"

Options (single-select):
- **Single package** — one language, one deployable unit
- **Monorepo** — multiple apps or services in one repo (`apps/`, `libs/`, `services/`)
- **Layered / Clean Architecture** — explicit `domain/`, `application/`, `infrastructure/` layers
- **Custom** — I'll describe it myself

Save result as `layout` in `.claude/scaffold-context.json`.

### Step 1.4 — Tools & Stack

Dynamically compose options based on the languages from Step 1.2. Always include the base options; add language-specific options when those languages are mentioned.

**Always shown:**
- Git + GitHub
- Docker
- GitHub Actions CI
- Make / just / Taskfile (task runner)

**If Python in languages:**
- FastAPI
- Django
- SQLAlchemy + Alembic
- Pydantic
- Pytest
- Ruff (linter/formatter)
- uv (package manager)
- Celery

**If TypeScript or JavaScript in languages:**
- React / Next.js
- Express / Fastify
- Prisma
- Vitest / Jest
- ESLint + Prettier

**If Rust in languages:**
- Tokio
- Axum / Actix-web
- SQLx
- Clap
- Serde

**If Go in languages:**
- Gin / Echo
- sqlx / GORM
- Testify

**Databases (always shown):**
- PostgreSQL
- SQLite
- MySQL
- MongoDB
- Redis
- Elasticsearch

Ask (multi-select):
> "Which tools and technologies will this project use? Select all that apply."

Save selected items split into two keys:
- `tools` — non-database selections
- `databases` — database selections (PostgreSQL, SQLite, MySQL, MongoDB, Redis, Elasticsearch)

### Step 1.5 — Additional Context

Ask:
> "Any additional context? (deployment target, team size, constraints, external APIs) — or skip."

Options: `["Skip"]` + user can type via Other.

Save as `additional_context` in `.claude/scaffold-context.json` (empty string if skipped).

---

## Phase 2 — Plan

1. Read `.claude/scaffold-context.json`
2. Synthesize a concrete list of everything that will be created:
   - Directory structure (adapted to layout + language conventions)
   - Package manifest(s)
   - Config files (.gitignore, docker-compose.yml, CI workflow, task runner file)
   - CLAUDE.md
   - Skill stubs to propose
   - MCPs to recommend
3. Call `EnterPlanMode` — write the plan clearly
4. Call `ExitPlanMode` to request user approval before proceeding

---

## Phase 3 — Generate Project Structure

**Generate all file content dynamically. Never use static templates. Never copy placeholder text.**

Before writing any file: check if it already exists. If it does, ask for explicit confirmation before overwriting.

### Package Manifests

Generate from scratch using current best practices for the discovered stack:

**Python** → `pyproject.toml`
- Build backend: `hatchling` or `uv` (prefer `uv` if uv is in tools)
- Dependencies: populate `[project.dependencies]` from selected tools (FastAPI → `fastapi`, SQLAlchemy → `sqlalchemy`, Alembic → `alembic`, Pydantic → `pydantic`, Celery → `celery`, etc.)
- Dev dependencies: pytest, ruff (if selected)
- Include `[tool.ruff]` section if Ruff selected (line-length = 88, target-version = current stable Python)
- Include `[tool.pytest.ini_options]` section

**TypeScript/JavaScript** → `package.json`
- Populate `"scripts"`: `dev`, `build`, `test`, `lint`
- Populate `"dependencies"` and `"devDependencies"` from selected tools
- Include TypeScript config pointer if TypeScript selected

**Rust** → `Cargo.toml`
- Populate `[dependencies]` from selected tools (tokio with features, axum, serde, clap, sqlx, etc.)
- Set correct edition (2021)

**Go** → `go.mod`
- Use correct module path (ask user or infer from directory name)
- Set current stable Go version

**Java** → `pom.xml` with Spring Boot parent if relevant
**C#** → `.csproj` with correct SDK and target framework
**Ruby** → `Gemfile` with correct Ruby version and selected gems
**PHP** → `composer.json` with correct PHP version and selected packages

### Directory Structure

Adapt to layout choice:

**Single package:**
```
src/
tests/
```

**Monorepo:**
```
apps/
libs/
services/
infra/          (if Docker selected)
```

**Layered / Clean Architecture:**
```
src/
  domain/
  application/
  infrastructure/
tests/
```

Apply language conventions on top (e.g. Python: `src/<package_name>/`, Go: `cmd/`, `internal/`, Rust: `src/`, C#: keep project name as root).

### Other Generated Files

**`.gitignore`** — generate fresh, covering:
- All selected languages (language-specific build artifacts, caches)
- Selected tools (Docker, IDE files, etc.)
- OS artifacts (`.DS_Store`, `Thumbs.db`, etc.)
- Always: `.env`, `.env.*`

**`docker-compose.yml`** — if Docker AND any database selected:
- Service per selected database with correct image + version tag
- Use named volumes
- Include healthchecks
- Include a placeholder app service

**`.github/workflows/ci.yml`** — if GitHub Actions selected:
- Trigger on push/PR to main
- Checkout, setup language toolchain, install deps, lint, test
- Matrix if multiple languages

**Task runner file** — per selection:
- `Makefile` — if Make selected
- `justfile` — if just selected
- `Taskfile.yml` — if Taskfile selected
- Include targets: `install`, `dev`, `test`, `lint`, `build`, `clean`

**Alembic** — if Alembic selected:
- `alembic.ini` with correct `script_location`
- `migrations/env.py` stub with SQLAlchemy import pattern

---

## Phase 4 — Generate CLAUDE.md

Generate a project-specific CLAUDE.md with this structure:

```markdown
# <Project Name>

<Description paragraph — 2–4 sentences describing the project, purpose, and audience.>

> **Note:** This is a living document. Update it as the project evolves — commands, structure, and conventions should always reflect the current state of the repo.

## Commands

<!-- Use actual commands, not generic ones -->
<!-- e.g. `uv run pytest` not just `pytest` -->
- **Install deps:** `<actual command>`
- **Dev server:** `<actual command>`
- **Tests:** `<actual command>`
- **Lint/format:** `<actual command>`
- **Build:** `<actual command>`

## Project Structure

<Directory tree with a one-line comment per top-level entry explaining its purpose>

## Stack

<Bullet list of key technologies: language + version, framework, database, etc.>

## Architecture Notes

<1–3 paragraphs on architecture decisions, layer responsibilities, data flow. Only what's non-obvious.>

## Coding Conventions

<Bullet list of conventions specific to this project — naming, formatting, error handling, testing patterns>

## Environment

- Copy `.env.example` to `.env` and fill in values before running
- Key variables: `<list the important env vars by name>`
- <Any other setup guidance>
```

Key rules:
- Use **actual commands** for the chosen toolchain (e.g. `uv run pytest`, `cargo test`, `go test ./...`)
- Be **specific to this project**, never generic filler
- Keep it **concise** — Claude reads this every session; bloat slows everything down
- Generate `.env.example` with all referenced environment variable names (values empty or clearly fake)

---

## Phase 5 — Propose Skills

Analyze the selected stack. For each domain that would pollute CLAUDE.md if documented inline, propose a dedicated skill and explain why isolation helps.

Use this mapping:

| If selected → Propose skill | Contents |
|-----------------------------|----------|
| SQLAlchemy → `sqlalchemy` | Session management patterns, query best practices, Alembic migration workflow (create, upgrade, downgrade, history) |
| Django ORM → `django-orm` | QuerySet patterns, `.select_related`/`.prefetch_related`, migration commands, admin |
| Prisma → `prisma` | Schema editing workflow, `prisma migrate dev/deploy`, client usage patterns |
| Docker + any database → `docker` | Build, run, compose up/down, exec into container, log tailing, volume management |
| GitHub Actions → `ci` | Workflow syntax, secrets management, debugging failed runs, triggering manual runs |
| Redis → `redis` | Key naming patterns, TTL management, cache invalidation, pub/sub debugging |
| Celery → `celery` | Task definition patterns, worker startup, beat scheduler, Flower monitoring |
| OAuth or JWT in description/tools → `auth` | Token flow, middleware patterns, testing auth in dev without real provider |
| Elasticsearch → `elasticsearch` | Index management, query DSL patterns, mapping updates, reindex workflow |

For each skill the user confirms: create a stub at `skills/<name>/SKILL.md` with:

```markdown
---
name: <skill-name>
description: <one-line description>
command: <skill-name>
version: 1.0.0
user_invocable: true
tags:
  - <relevant tag>
---

# <Skill Name> Skill

> Stub — expand with project-specific patterns as the project grows.

## Purpose

<Why this skill exists and when to invoke it>

## Key Commands

<!-- Add actual commands as you learn the project -->

## Patterns

<!-- Add patterns, recipes, and gotchas as they emerge -->
```

Ask the user which skills to create now (multi-select, including "None").

---

## Phase 6 — Run dk-setup

Invoke `/dk-setup` to configure DevKit preferences and script permissions for the newly scaffolded project.

---

## Phase 7 — Recommend MCPs

Present each applicable MCP with a concrete value proposition. Only recommend MCPs relevant to the user's chosen stack.

| If stack includes → Recommend | Why it helps | Install |
|-------------------------------|-------------|---------|
| PostgreSQL → `@anthropic-ai/mcp-server-postgres` | Query the DB, inspect schema, debug migrations directly in chat — no need to switch to a DB client | `npx @anthropic-ai/mcp-server-postgres <connection-string>` |
| SQLite → `@anthropic-ai/mcp-server-sqlite` | Same as postgres MCP but for SQLite files — read/write data and inspect schema inline | `npx @anthropic-ai/mcp-server-sqlite <path-to-db>` |
| GitHub repo → `@anthropic-ai/mcp-server-github` | Read issues, PRs, CI status, and review comments without leaving chat | `npx @anthropic-ai/mcp-server-github` |
| Redis → Redis MCP | Inspect live keys, debug TTL expiry, monitor pub/sub channels | varies |
| Docker / K8s → Docker/K8s MCP | Inspect running containers, exec commands, read logs, check cluster state | varies |
| Elasticsearch → ES MCP | Run search queries, inspect index mappings, debug aggregations | varies |
| Slack integration → `@anthropic-ai/mcp-server-slack` | Pull channel history for context when debugging incidents or triaging issues | `npx @anthropic-ai/mcp-server-slack` |
| File-heavy project → `@anthropic-ai/mcp-server-filesystem` | Faster, more reliable file access for large codebases | `npx @anthropic-ai/mcp-server-filesystem <root-path>` |

Ask (multi-select):
> "Which MCP servers would you like to configure? I'll write them to `.mcp.json`."

For each selected MCP: write or update `.mcp.json` with the server entry. Ask for any required config values (connection strings, tokens) before writing. Never commit secrets — add any provided secrets to `.env` and reference them as env vars in `.mcp.json`.

---

## Important Rules

- **Generate all content dynamically** — no static templates, no placeholder text, no copy-paste boilerplate
- **Never overwrite existing files** without explicit user confirmation
- **Save discovery answers to `.claude/scaffold-context.json` incrementally** — after each question round, not just at the end
- **Frame CLAUDE.md explicitly as a living document** — the note at the top is required
- **Explain the *why* behind every proposal** — skills and MCPs should come with a concrete value proposition
- **Keep generated files minimal and idiomatic** — follow current best practices for each tool, avoid cruft
- **Adapt to existing structure** — detect what already exists and build on it; do not re-scaffold what is already there
- **Use actual versions** — when generating package manifests, use current stable versions of dependencies, not `*` or `latest`
