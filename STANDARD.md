# DevWS2 project standard

Local standard for repositories under `/home/systemadmin/_WS/DevWS2`. Each subfolder is an **independent git repo** on branch `main`; DevWS2 root has **no** git (only historical `.git-backup-*`).

## Goals

- One layout for **docs-only** and **coding** efforts (Laravel, WordPress, Python/React, container-based local dev environments, etc.).
- Human/AI boundaries (CRAFT) with lightweight files agents can read first (`AGENTS.md`, `README.md`).
- **Local-only git** by default; no remotes required.

## Structure tree

```
<project>/
├── README.md           # Purpose, Status, Stack, Quick start, Layout, Links
├── AGENTS.md           # Instructions for AI coding agents
├── CHANGELOG.md        # Dated decisions / progress
├── STANDARD.md         # Copy of this standard (from _project-template baseline)
├── .gitignore          # Base + commented stack snippets
├── .editorconfig       # Optional editor defaults
├── controls/           # Per-project command panel (config, runner, scripts/)
│   ├── controls.config.json
│   ├── controls.py
│   ├── controls.sh
│   └── scripts/
├── specs/              # Human — vision, domain, MVP, ADRs
│   ├── spec.md
│   └── _templates/
├── references/         # Human — OKF concept bundles
│   └── _templates/
├── prompts/            # Human — SKILL.md skills, prompts
│   └── _templates/
├── plans/              # AI — execution plans (status in frontmatter)
│   └── _templates/
└── build/              # AI — app root (runtime config, code) or .gitkeep
    └── .gitkeep        # placeholder when empty (docs-only)
```

Purpose, owner, and naming conventions for each CRAFT folder live in the project root `README.md` under **Layout** (`###` subsection per folder). Per-folder `README.md` files are optional and are not used in the baseline.

Canonical template repo: `/home/systemadmin/_WS/DevWS2/_project-template` (legacy `_template` is deprecated; not deleted until Michael approves).

## CRAFT ownership

| Folder | Owner | Content |
|--------|-------|---------|
| `specs/` | Human | What and why |
| `references/` | Human | External knowledge (OKF) |
| `prompts/` | Human | How agents should work |
| `plans/` | AI | How to get there (reviewed) |
| `build/` | AI | Shipped output (after `approved` plans) |

## Root README convention

Sections (in order):

1. **Purpose**
2. **Status**
3. **Stack**
4. **Quick start**
5. **Layout** (CRAFT table, one `###` subsection per CRAFT folder, and plan status)
6. **Links**

## File naming

| Location | Rule |
|----------|------|
| Dated notes / plans | `YYYY-MM-DD-kebab-title.md` |
| Stable names | `kebab-case.md` |
| OKF concept folders | `NN-kebab-topic/` + `index.md` |
| Agent skills | `prompts/<name>/SKILL.md` |

Templates live under `*/_templates/` in each CRAFT folder.

## `.gitignore`

- Always ignore `.env` and secrets; **track** `.env.example` (and `!**/.env.example` as needed).
- Uncomment stack blocks (Python, Node, Laravel, WordPress / container stack) when the project uses them.
- Never track nested `**/.git/`, `vendor/`, `node_modules/` when applicable.

## Git conventions

| Item | Value |
|------|--------|
| Branch | `main` |
| Remotes | None by default |
| Author | `mhaiprojects <150572495+mhaiprojects@users.noreply.github.com>` |
| Commit message | `YYYY-MM-DD HH:MM AEDT: <description>` |

No secrets in commits. No push unless explicitly requested outside this standard.

## Local runtime project naming (new projects)

When the dev environment uses a **named project** (Docker Compose project name, container orchestrator ID, etc.), **use** **`devws2-<kebab-project-slug>`** in runtime config under `build/` to reduce collisions across machines and legacy trees.

**Do not** rename local runtime projects in existing DevWS2 repos without a migration checklist (URLs, databases, global tool state, scripts with hard-coded names).

## Starting a new project

```bash
# Default target: /home/systemadmin/_WS/DevWS2/<name>
/home/systemadmin/_WS/DevWS2/_project-template/scripts/new-project.sh my-new-project

# Test / alternate root:
DEVWS2_ROOT=/tmp/devws2-std-test /home/systemadmin/_WS/DevWS2/_project-template/scripts/new-project.sh my-new-project
```

The script copies `build/_template/` from `_project-template`, substitutes placeholders, and creates a local-only git repo.

## Migrating an existing DevWS2 project

1. Compare repo to this tree (gap analysis in rollout plan on the template repo).
2. Add missing root files (`AGENTS.md`, `CHANGELOG.md`, `STANDARD.md`, `controls/`, expand `.gitignore`) without moving `build/` app roots.
3. Align the root `README.md` **Layout** sections (folder purposes, naming conventions) with this standard; per-folder `README.md` files are optional.
4. Move stray root-level agent docs to `AGENTS.md` or keep under `prompts/` with a link from root — prefer **one root `AGENTS.md`**.
5. Fix commit messages / `.gitignore` only with explicit human approval (may rewrite history).
6. Local runtime project rename: optional, high risk — document impacts first.

## Checklist (new or migrated project)

- [ ] Root `README.md` has all six sections
- [ ] `AGENTS.md`, `CHANGELOG.md`, `STANDARD.md`, `.gitignore` present
- [ ] `controls/` present (customize `controls.config.json` for the stack)
- [ ] Root `README.md` **Layout** has a section per CRAFT folder (purpose, owner, naming); per-folder `README.md` optional
- [ ] `specs/spec.md` filled for intent
- [ ] `build/` contains app + runtime config **or** `.gitkeep` for docs-only
- [ ] `.env.example` tracked; `.env` ignored
- [ ] `git status` clean; no remotes; commits use AEDT format
- [ ] Named local runtime project uses `devws2-*` prefix for **new** setups (when applicable)

## References

- OKF and CRAFT details: root `README.md` and `~/grok-bot-files/knowledge-base/2026-12-11-ai-agent-standards-reference.md` (read-only, when present).
- Stack-specific conventions: `~/grok-bot-files/knowledge-base/2026-12-15-ddev-conventions-for-devws2-projects.md` (read-only, when present).