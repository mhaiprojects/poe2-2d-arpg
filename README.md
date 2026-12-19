# poe2-2d-arpg

## Purpose

DevWS2 CRAFT project workspace for a **2D action RPG inspired by Path of Exile 2** mechanics (damage, crafting, atlas/endgame loops). Combines human-owned specs, references, and prompts with AI-authored plans and shipped code under `build/`. For the full DevWS2 standard see [STANDARD.md](STANDARD.md).

**Runtime target:** [Godot 4.7.2](https://godotengine.org/) (application root will live in `build/` once a plan is approved).

**Mechanics reference:** offline poe2wiki.net snapshots in [references/poe2-wiki/](references/poe2-wiki/) and the synthesized [references/poe2-mechanics-digest.md](references/poe2-mechanics-digest.md). Re-download with `python3 scripts/fetch_poe2_wiki.py`.

Broader MHAI patterns (CRAFT, OKF, Agent Skills): read-only reference at `~/grok-bot-files/knowledge-base/2026-12-11-ai-agent-standards-reference.md` when available.

## Status

- **Lifecycle:** draft / active (update as appropriate)
- **Last reviewed:** 2026-12-20
- **Build:** see [build/](#build) — empty until an approved plan ships code or artifacts

## Stack

- **Engine:** Godot 4.7.2 (2D)
- **Repo layout:** DevWS2 CRAFT — `specs/`, `references/`, `prompts/`, `plans/`, `build/`, `controls/`
- **Data pipeline:** `scripts/fetch_poe2_wiki.py` → `references/poe2-wiki/*.json`

## Quick start

**Docs-only**

1. Edit [specs/spec.md](specs/spec.md) (vision, domain, MVP).
2. Add OKF material under [references/](#references).
3. Agents draft [plans/](#plans); human sets `status: approved` before significant [build/](#build) work.

**Coding project**

1. Place the application root under [build/](#build) (include runtime / stack config inside `build/`).
2. Copy/env from `.env.example` inside `build/` — never commit `.env`.
3. Follow stack quick start in `references/` or [build/](#build).
4. Customize [controls/controls.config.json](controls/controls.config.json) and `controls/scripts/` for your stack.

**New project from template:** `/home/systemadmin/_WS/DevWS2/_project-template/scripts/new-project.sh <kebab-name>` (template-only script; not copied into child projects).

## Layout

CRAFT folders (names are fixed):

| Folder | Owner | Role |
|--------|-------|------|
| [specs/](#specs) | Human | Vision, domain, MVP |
| [references/](#references) | Human | OKF knowledge bundles |
| [prompts/](#prompts) | Human | Skills and operational prompts |
| [plans/](#plans) | AI | Execution plans (`status` in frontmatter) |
| [build/](#build) | AI | Shipped code and artifacts (after approval) |

Root files: `README.md` (this file), [AGENTS.md](AGENTS.md), [CHANGELOG.md](CHANGELOG.md), [STANDARD.md](STANDARD.md), `.gitignore`, optional `.editorconfig`, [controls/](#controls).

### specs/

**Human-owned.** Vision, domain, MVP, and structural decisions for this project.

**What goes here**

- **`spec.md`** — primary product/effort specification (vision, domain, MVP, success criteria).
- **ADRs** — architecture/decision records (`YYYY-MM-DD-kebab-decision.md` or `adr-kebab-topic.md`).
- **Feature specs** — `YYYY-MM-DD-kebab-title.md` when a dated snapshot is useful.

**File naming**

| Kind | Convention |
|------|------------|
| Primary spec | `spec.md` |
| Dated documents | `YYYY-MM-DD-kebab-title.md` |
| Stable references | `kebab-title.md` |

**Templates**

Copy from [specs/_templates/](specs/_templates/):

- [spec-template.md](specs/_templates/spec-template.md)
- [adr-template.md](specs/_templates/adr-template.md)

Agents: read these files for intent. Do not rewrite without human approval.

### references/

**Human-owned.** Inputs from the world — documentation, research, policies, and packaged knowledge.

**What goes here**

- **Concept folders** — one folder per topic bundle (e.g. `00-stack-and-runtime/`, `10-api-contracts/`).
- **`index.md`** — front door listing every concept file in that folder.
- **Concept files** — one `.md` per concept with YAML frontmatter and markdown body.

**File naming**

| Kind | Convention |
|------|------------|
| Concept folders | `NN-kebab-topic/` (numeric prefix for sort order) |
| Concept files | `kebab-concept.md` |
| Dated snapshots | `YYYY-MM-DD-kebab-title.md` |

**OKF trust signals (frontmatter)**

| Field | Role |
|-------|------|
| `title` | Human-readable name |
| `tags` | Discovery labels |
| `provenance` | Source / author / link |
| `freshness` | Last verified or review-by date |
| `lifecycle` | `draft` \| `active` \| `deprecated` |

Example bundle: [references/00-example-concept/](references/00-example-concept/index.md). Template: [references/_templates/reference-note-template.md](references/_templates/reference-note-template.md).

### prompts/

**Human-owned.** Skills, jobs, checklists, and QA instructions for agents and humans.

**What goes here**

- **Agent Skills** — subfolders with `SKILL.md` (progressive disclosure).
- **Prompts / checklists** — `kebab-title.md` or `YYYY-MM-DD-kebab-title.md`.
- **Project agent notes** — optional copies; canonical root agent file is [AGENTS.md](AGENTS.md).

**File naming**

| Kind | Convention |
|------|------------|
| Skills | `prompts/<skill-name>/SKILL.md` |
| One-off prompts | `kebab-title.md` or dated `YYYY-MM-DD-kebab-title.md` |

Template: [prompts/_templates/prompt-template.md](prompts/_templates/prompt-template.md). Example skill: [prompts/example-skill/SKILL.md](prompts/example-skill/SKILL.md).

### plans/

**AI-owned** (human-reviewed). Ordered steps from current state to an end state.

**What goes here**

- Execution plans with YAML frontmatter `status`: `draft` | `ready` | `approved`.
- Only **humans** set `approved`. After approval, implement in [build/](#build).

**File naming**

| Kind | Convention |
|------|------------|
| Dated plans | `YYYY-MM-DD-kebab-title.md` (preferred) |
| Stable plan series | `kebab-title.md` when date is in frontmatter only |

**Status promotion**

| Status | Who | Meaning |
|--------|-----|---------|
| `draft` | AI | Work in progress |
| `ready` | AI | Human review requested |
| `approved` | Human | Build may proceed |

Templates: [plans/_templates/plan-template.md](plans/_templates/plan-template.md). Sample: [plans/00-sample-plan.md](plans/00-sample-plan.md).

### build/

**AI-owned** (after human plan approval). Application root and shipped artifacts.

**What goes here**

**Coding projects**

- Full app tree at `build/` root (e.g. Laravel `artisan`, WordPress site dir, or `backend/` + `frontend/` monorepo).
- Runtime config: container dev environment dirs, `docker-compose*.yml`, `package.json`, `composer.json`, etc. **inside `build/`**, not at CRAFT repo root.
- Track `.env.example`; never commit `.env`.

**Docs-only projects**

- Leave empty with `.gitkeep`, or place generated output here (site export, PDFs, etc.).

**Local runtime naming (new projects)**

If your stack uses a named local runtime project, use prefix **`devws2-<kebab-project-slug>`** in the appropriate config under `build/` to avoid collisions with legacy trees. Do not rename existing DevWS2 runtime configs without an explicit migration plan.

**Rules**

- Produce substantial build changes only from [plans/](#plans) with `status: approved`.
- Keep traceability to the approving plan in commit messages or local notes.

### controls/

Per-project command panel: a JSON config, placeholder scripts, and a small Python runner.

**Layout**

| Path | Role |
| --- | --- |
| `controls.config.json` | Command definitions (one entry per line) |
| `controls.py` | Runner (`list`, `validate`, run by name) |
| `controls.sh` | Thin wrapper that invokes `controls.py` |
| `scripts/` | Executable `.sh` files for longer or multi-step commands |

**Config fields**

Each command is a JSON key (lowercase kebab-case) mapping to an object with:

- **`script`** or **`run`** (exactly one): either a filename under `scripts/`, or a one-line inline command string.
- **`description`**: short human-readable summary (required).
- **`confirm`** (optional): if `true`, the runner asks before executing (risky commands only).

No other fields are allowed.

**One-line rule and line length**

Every command entry must live on **one line** in `controls.config.json`, and **each line** must be at most **200 characters**. Put long or multi-step commands in `controls/scripts/*.sh` and reference them with `script`.

**Usage**

From the project root:

```bash
./controls/controls.sh validate
./controls/controls.sh list
./controls/controls.sh start
```

Confirmation for `confirm: true` commands: answer the prompt, or pass `--yes`.

**Execution model**

The runner builds an argument vector and invokes `subprocess` with **no shell** — inline `run` values are split with `shlex` only.

**Pending**

Standard exit codes, dashboard, native Windows, uncommitted-changes guard, and template doc updates are not implemented yet. See `/home/systemadmin/grok-bot-files/knowledge-base/2026-12-15-control-panel-standard-v2.md`.

### Plan status

| Status | Meaning |
|--------|---------|
| `draft` | AI work in progress |
| `ready` | Human review requested |
| `approved` | Human approved — build may proceed |

Only humans set `approved`.

## Links

- [STANDARD.md](STANDARD.md) — DevWS2 structure, naming, git, local runtime naming for new projects
- [AGENTS.md](AGENTS.md) — instructions for AI agents
- [specs/spec.md](specs/spec.md) — project specification