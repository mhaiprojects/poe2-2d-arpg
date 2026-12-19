---
name: example-skill
description: Demonstrates Agent Skills progressive disclosure for MHAI workspaces. Use when onboarding a new CRAFT folder or validating that skills load only the context they need.
---

# Example skill

## When to use

- Bootstrapping or auditing a DevWS2-style workspace
- Teaching agents which CRAFT folders are human-owned vs AI-owned

## Workflow

1. Read [specs/spec.md](../../specs/spec.md) for vision, domain, and MVP (do not edit without approval).
2. Load OKF concepts via [references/](../../README.md#references) `index.md` front doors; pull full concept files only when relevant.
3. Draft or update plans in [plans/](../../README.md#plans); set `status: ready` when requesting human review.
4. Produce output in [build/](../../README.md#build) only after a plan is `status: approved`.

## References (load only when needed)

- Root standard: [README.md](../../README.md) — CRAFT table and plan status rules
- OKF example bundle: [references/00-example-concept/](../../references/00-example-concept/index.md)
- Plan template: [plans/00-sample-plan.md](../../plans/00-sample-plan.md)