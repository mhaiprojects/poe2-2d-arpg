# Agent instructions — poe2 2d arpg

Instructions for AI coding agents working in this DevWS2 CRAFT project. Humans may override anything here; agents should follow unless the user gives conflicting directions.

## Scope and safety

- Work inside this project repo unless the user directs otherwise.
- **Never commit secrets**: `.env`, keys, tokens, database dumps with real data, `wp-config.php` with salts, etc. Track `.env.example` only.
- **No git push or remote changes** unless the user explicitly requests it (DevWS2 projects are local-first by default).
- Do not rewrite human-owned CRAFT folders (`specs/`, `references/`, `prompts/`) without human approval.

## CRAFT ownership

| Folder | Owner | Agent behaviour |
|--------|-------|-----------------|
| `specs/` | Human | Read for intent; propose edits only when asked |
| `references/` | Human | Read OKF concepts via each folder's `index.md` |
| `prompts/` | Human | Read skills (`SKILL.md`); do not replace without approval |
| `plans/` | AI (human reviews) | Draft plans; use `status: draft` → `ready`; never set `approved` |
| `build/` | AI (after approval) | Implement only from plans with `status: approved` |

See [STANDARD.md](STANDARD.md) for layout, naming, and git conventions.

## Plan status

- `draft` — work in progress
- `ready` — human review requested
- `approved` — **human only**; build may proceed

## Build / runtime

- Application code and runtime tooling (container dev config, `composer.json`, etc.) live under **`build/`** when this is a coding project.
- For docs-only projects, `build/` may stay empty (`.gitkeep`) or hold generated output.
- Prefer existing stack conventions inside `build/`; do not move app roots in ways that break local runtime tooling paths without explicit user approval.

## Git (local)

- Branch: `main`
- Author: `mhaiprojects <150572495+mhaiprojects@users.noreply.github.com>`
- Commit message format: `YYYY-MM-DD HH:MM AEDT: <short description>`

## File naming

- Dated notes: `YYYY-MM-DD-kebab-title.md`
- Stable names: `kebab-case.md` or existing stack conventions inside `build/`

## Skills

Load human-authored skills from `prompts/` subfolders with `SKILL.md` when the task matches their description.