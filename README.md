# poe2-2d-arpg

2D action RPG inspired by **Path of Exile 2** mechanics, built with **Godot 4.7.2**. Game code lives under `build/`; design references under `references/poe2-wiki/` and `plans/`.

## Play in browser (GitHub Pages)

**Live:** [https://mhaiprojects.github.io/poe2-2d-arpg/](https://mhaiprojects.github.io/poe2-2d-arpg/)

### Phase 2 highlights

- **12 classes** with **24+ Ascendancies** (class select grid + ascendancy flow)
- **Ascendancy Trials** (`T` in-game), **weapon swap** (`X`), **Uncut gems** and **Spirit**
- **Runes**, **charms**, expanded **crafting** data; **5 pinnacle bosses**
- **Procedural SFX** with **Mute** toggle in the HUD

Rebuild the web export from the repo root:

```bash
cd build && godot --headless --export-release "Web" ../docs/index.html
```

Output lands in `docs/` (GitHub Pages serves `/docs` on `main`). Saves use `user://` (IndexedDB in the browser).

## Quick launch (buspc / local)

```bash
./scripts/play.sh
```

Requires Godot 4.7.2 at `/usr/bin/godot` (override with `GODOT=/path/to/godot ./scripts/play.sh`).

Alternative:

```bash
/usr/bin/godot --path build
```

## Controls

| Action | Key |
|--------|-----|
| Move | W A S D |
| Primary skill | Left mouse |
| Secondary skill | Right mouse |
| Skills 1 / 2 / Ultimate | Q / E / R |
| Dodge | Space |
| Flasks | 1 / 2 |
| Inventory | I |
| Gems | G |
| Crafting bench | C |
| Passive tree | P |
| Map device / Atlas | M |
| Pause / Save menu | Esc |

Class select: pick a starter class, **Continue** (if `user://save_slot_0.json` exists), or **Endgame Sandbox** for Map Device testing.

## Tests

From the repo root:

```bash
./tests/run-tests.sh
```

Headless Godot runs `build/tests/run_all_tests.gd` (math, crafting, 3-act campaign, atlas/endgame, save/load, integration E2E, and full `build/` script/scene smoke).

Personal testing (one command: tests + local browser preview, plus live-page status and final test results): [specs/how-to-test.md](specs/how-to-test.md). Run ./scripts/test-local.sh from the repo root.

## Architecture (high level)

```
build/
  data/           JSON packs (items, gems, campaign, atlas, endgame)
  src/
    combat/       Deterministic damage, ailments, RNG
    campaign/     Acts 1–3 progression, zones, bosses
    crafting/     PoE2 crafting bench (incl. Chaos remove+add)
    endgame/      Atlas graph, waystones T1–15, map device, mechanics
    items/        Item instances, equipment, inventory
    player/       PlayerSession aggregate + save payload
    autoload/     GameState, SaveManager, DataRegistry, CombatBus
  scenes/         main loop, UI modals, zone arenas, player/enemies
  tests/          Headless regression suites
```

**Save/load:** `SaveManager` writes `user://save_slot_0.json` (character, campaign, gear, gems, passives, atlas, stash, RNG seed). Pause menu **Save Game** or autosave on opening pause (60s throttle during combat).

**Plans & specs:** `plans/2026-12-20-poe2-2d-arpg-plan.md` (v6), `specs/spec.md`, `specs/requests-log.md`.

## CRAFT layout

| Folder | Role |
|--------|------|
| `specs/` | Human-owned vision and request log |
| `references/` | Offline poe2wiki extracts |
| `plans/` | Implementation plans and stage reviews |
| `build/` | Shipped Godot project |
| `scripts/` | `play.sh`, wiki fetch helpers |

See [STANDARD.md](STANDARD.md) and [AGENTS.md](AGENTS.md) for DevWS2 conventions.