---
title: PoE2 2D ARPG — Complete Game Production Plan
status: development-stopped-2026-12-21 — Michael halted production loop 14:20 AEDT; not production-ready
date: 2026-12-21
supersedes: plans/2026-12-20-poe2-2d-arpg-plan.md (v6 mechanics remain authoritative for combat/economy)
version: v8-production
engine: Godot 4.7.2
---

# PoE2 2D ARPG — Complete game production plan (v8)

**Stop notice (21 Dec 2026 14:20 AEDT):** Michael stopped all further development on this track. The production loop ended at Session 14 / Iteration 21 (12:15 AEDT cap). Acceptance §5 is **not** met. Full idea/decision history from first build (20 Dec) through the stop is recorded in **§10**.

Michael’s request (21 Dec 2026 morning): ship **rich pixel art**, **complete maps**, and **full interactions** on the live GitHub Pages build, then iterate until production-ready. Mechanics and data packs are largely implemented (see `plans/2026-12-20-poe2-2d-arpg-plan.md` v6, `docs/full-feature-analysis.md`). This plan covers **graphics, world presentation, UX, mobile, deployment loop**, and **acceptance criteria**.

**Gap baseline (live vs complete):** `specs/poe2-live-gap-list-2026-12-21.md`  
**Art pipeline:** original assets only — extend `build/tools/generate_pixel_art.py` and hand-tune under `build/assets/pixel/`; no copyrighted PoE2 rips.

---

## 1. Production vision

Deliver a **shippable 2D PoE2-style ARPG** in the browser and desktop export where:

1. Every visible object uses finished pixel art (no debug rectangles, flat colour blocks, or obvious placeholder tiles).
2. Every campaign and endgame zone is a **scrollable** world larger than the viewport, with biome-appropriate terrain, walls, props, and POIs.
3. Maps (minimap, Tab overlay, campaign graph, Atlas) match terrain and read at a glance.
4. Desktop and mobile (landscape, portrait, tablet) fill the screen without destructive letterboxing; touch and keyboard/mouse parity.
5. `./tests/run-tests.sh` stays green; live `docs/index.pck` hash matches local export after each deploy.

---

## 2. Maps — scope & specification

### 2.1 Campaign zones (9)

From `build/data/campaign_acts.json` / `zone_map_layout.json`:

| Zone ID | Display name | Biome key | Area Lv | POIs (minimum) |
|---------|----------------|-----------|---------|----------------|
| `a1_clearfell` | Clearfell Approaches | `ogham_dark_gothic` | 2 | waypoint, vendor (gamble), shrine, strongbox, exit |
| `a1_cemetery` | Cemetery / Grelwood | `ogham_dark_gothic` | 7 | shrine, strongbox, exit |
| `a1_geonor_arena` | Count Geonor — Throne | `ogham_dark_gothic` | 10 | boss gate, exit |
| `a2_sands` | Shifting Sands | `vastiri_desert` | 19 | waypoint, vendor, shrine, exit |
| `a2_dreadnought` | Dreadnought Exterior | `vastiri_desert` | 25 | strongbox, exit |
| `a2_jamanra_arena` | Jamanra — Halani Gates | `vastiri_desert` | 32 | boss, exit |
| `a3_jungle` | Jungle Ruins | `vaal_jungle_ruins` | 35 | waypoint, shrine, exit |
| `a3_vaal_streets` | Vaal Flooded Streets | `vaal_jungle_ruins` | 42 | strongbox, water channels, exit |
| `a3_doryani_arena` | Doryani — Prototype Chamber | `vaal_jungle_ruins` | 48 | boss, map device transition |

**Per-zone requirements:**

- World size: **≥ 2.5× viewport** in each axis (desktop 1280×720 → min ~3200×2400 world units; align with existing 2560×1920 baseline and scale per zone).
- **Terrain layers:** grass/dirt/stone/path/water per biome + autotile edges (N/E/S/W/corners) — no visible repeating 32px grid seams at gameplay zoom.
- **Collision walls:** cliff/ruin/wall tile strips, not single grey `ColorRect`.
- **Props:** ≥ 8 decoration types per biome (trees, rocks, bones, fences, carts, pillars, water plants, vaal glyphs).
- **POI entities:** placed sprites (`poi_*.png` + biome variants), interact prompts, minimap icons.
- **Transitions:** exit zones trigger `CampaignManager` zone change with fade + optional loading splash art.
- **Exploration:** walked-area fog on **world coordinates**, synchronized with minimap and Tab map.

### 2.2 Endgame maps

- **Sandbox / Map Device:** procedural atlas maps T1–T15 (`waystones.json`) — each run uses a **map layout seed** with biome from map base type (forest/desert/vaal/citadel).
- **Mechanic overlays:** breach fissure art, ritual circles, delirium fog shader tint, expedition detonator markers (reuse pixel icons + tints).
- **Map bosses & pinnacle:** arena sub-rooms with boss-specific backdrops.

### 2.3 Map UI

| Surface | Behaviour | Art |
|---------|-----------|-----|
| Corner minimap | Rotates/follows player; fog; POI dots | Terrain-tinted backing, pixel icons |
| Tab area map | Pan/zoom; fog; legend | Zone **preview basemap** (static PNG per zone) + live fog overlay |
| Campaign tab | Act graph | Illustrated nodes + connections from `zone_map_layout.json` |
| Atlas UI | Endgame graph | Node tiles, citadel art, tablet icons |

---

## 3. Pixel art — asset inventory

**Conventions:** 32px base tile; character sprites 48×64 (or 64×64 for bosses); UI icons 32×32; portraits 128×160 class select / 64×64 HUD; nearest-neighbour; sheets horizontal strips.

**State column:** `live-missing` = not on Pages export; `stub` = file exists but placeholder quality; `partial` = usable but not production; `done` = acceptance-ready.

### 3.1 Player — 12 classes

| Object | Variants | Size | Anim frames | Path pattern | State |
|--------|----------|------|-------------|--------------|-------|
| Player body | druid, duelist, huntress, marauder, mercenary, monk, ranger, shadow, sorceress, templar, warrior, witch | 48×64 | idle 4, walk 4, attack 4, cast 4, hit 2, death 6 | `pixel/player_{class}.png`, `pixel/player_{class}_sheet.png` | partial (no cast/hit/death sheets) |
| Class portrait | 12 | 128×160 | 1 | `pixel/portrait_{class}.png` | partial (procedural) |
| Weapon overlays | per weapon tag | 16×16 | 1 | `pixel/weapon_{tag}.png` | stub (missing) |

### 3.2 Enemies

| Object | Variants | Size | Anim frames | Path | State |
|--------|----------|------|-------------|------|-------|
| Melee brute | normal/magic/rare tint | 48×64 | idle/walk/attack 4 each | `enemy_melee*.png` | partial |
| Ranged skirmisher | tint | 48×64 | 4/4/4 | `enemy_ranged*.png` | partial |
| Caster hexer | tint | 48×64 | 4/4/4 | `enemy_caster*.png` | partial |
| Beast | — | 48×64 | 4/4/4 | `enemy_beast*.png` | partial |
| Generic boss | — | 64×64 | 4 | `enemy_boss*.png` | partial |
| Count Geonor | unique | 96×96 | idle/attack/special | `enemy_boss_geonor*.png` | stub |
| Jamanra | unique | 96×96 | … | `enemy_boss_jamanra*.png` | stub |
| Doryani | unique | 96×96 | … | `enemy_boss_doryani*.png` | stub |
| Map bosses | 5+ | 96×96 | … | `enemy_map_boss_*.png` | stub |
| Pinnacle (5) | breach/ritual/expedition/delirium/arbiter | 96–128 | … | `enemy_pinnacle_*.png` | stub |

### 3.3 Terrain tilesets (per biome)

| Biome | Tiles | Autotile set | Paths | State |
|-------|-------|--------------|-------|-------|
| `ogham_dark_gothic` | grass, dirt, stone, mud, water | 47-tile blob or 16-tile wang | cobble, root | partial — single tiles only |
| `vastiri_desert` | sand, rock, bone, oasis water | same | dune path | stub — uses desert floor PNG only |
| `vaal_jungle_ruins` | jungle floor, flooded, brick, moss | same | vaal stone | stub |
| `endgame_forest` | darker ogham variant | same | — | stub |
| `citadel` | ash, ember, monolith | same | — | stub |
| Walls / cliffs | per biome | 8-edge strip | — | partial `tile_wall.png` |

Files: `pixel/tile_{name}.png`, `pixel/tile_floor_{biome}.png`, future `pixel/tileset_{biome}_atlas.png`.

### 3.4 Props & POIs

| Object | Variants | Size | Path | State |
|--------|----------|------|------|-------|
| Rock, bush | 3 sizes each | 32–48 | `prop_rock.png`, `prop_bush.png` | partial |
| Trees, fence, cart, shrine pedestal, strongbox closed/open, waypoint brazier, vendor stall | per biome | 32–64 | `prop_{type}_{biome}.png` | stub |
| POI map icons | waypoint, vendor, shrine, strongbox, boss, exit | 24×24 | `poi_*.png` | partial |

### 3.5 Items & loot

| Object | Variants | Size | Path | State |
|--------|----------|------|------|-------|
| Ground loot generic | rarity ring | 24×24 | `loot_drop.png` + tint | partial |
| Weapon/armor/ring/flask | 4 types | 32×32 | `loot_*.png` | partial |
| Currency | orb tiers, shards, scrolls | 24×24 | `currency_*.png` | stub |
| Gems | skill/support icons per `gems.json` top N | 32×32 | `gem_{id}.png` | stub |
| Inventory icons | cover `base_items.json` slots | 32×32 | `inv_{base_id}.png` | stub |
| Uniques | named uniques subset | 32×32 | `unique_*.png` | stub |

### 3.6 VFX & UI

| Object | Notes | Path | State |
|--------|-------|------|-------|
| Telegraph rings / cones / beams | boss skills | `effect_telegraph_*.png` | partial (1 ring) |
| Projectiles | fire/cold/lightning/chaos/phys | `proj_*.png` | stub |
| Ailment overlays | ignite, chill, shock, poison | `fx_ailment_*.png` | stub |
| HUD orbs, flask rack, skill bar gems | PoE-like layout | `ui_orb_*.png`, `ui_skill_slot.png` | stub |
| Panel chrome | 9-slice | `ui_pixel_border.png`, `ui_panel_corner.png` | partial |
| Bitmap font | brownstone or custom 8×8 | `fonts/poe2_bitmap_*.png` | stub |
| Mobile controls | joystick, buttons | in-scene + `ui_touch_*.png` | partial |

**Inventory maintenance:** regenerate baselines with `python3 build/tools/generate_pixel_art.py`; commit PNG + `.import`; run Godot reimport in export step.

---

## 4. Interactions — complete specification

### 4.1 Movement & camera

| Input | Desktop | Mobile | Implementation notes |
|-------|---------|--------|----------------------|
| WASD / arrows | move | — | `player.gd` |
| Mouse LMB hold | move to cursor | — | add/verify |
| Click/tap ground | — | tap-to-walk | `TouchWorldNav` (iter8) |
| Drag | — | camera pan | `TouchWorldNav` |
| Middle mouse / wheel | pan / zoom | pinch zoom | extend camera script |
| Camera follow | smooth follow player | same | `follow_camera.gd` |

### 4.2 Combat

- LMB/RMB skills, Q/E/R, flasks 1–2, dodge roll, weapon swap X — already mapped; require **animated feedback** (attack anim sync, hit flash, death despawn).
- Damage numbers, crit colour, block/evade text optional.
- Telegraph rendering for boss AOEs tied to `telegraph_aoe.gd` + pixel rings.

### 4.3 Loot & inventory

- Ground labels with filter colours; pickup radius; I inventory, paper doll equip, gold display.
- Icons per item instance from `ItemInstance` base id + rarity frame.

### 4.4 Progression UI

- Gems panel (socketing), passive tree pan/zoom, ascendancy trial UI, crafting bench, vendors — all panels use shared `UiPixelTheme`.

### 4.5 Map

- Tab toggle; minimap click opens map; campaign/area tabs; legend; close on Tab/Esc; mobile Map button + Close Map.

### 4.6 Meta flow

- Class select → play; Endgame sandbox; pause/settings (audio, touch toggle); save/load persistence.

### 4.7 Mobile layouts

| Viewport | Layout rules |
|----------|----------------|
| 1280×720 desktop | HUD scale 1.0; no side black bars — expand world to fill |
| 844×390 landscape | touch HUD corners; larger skill buttons |
| 390×844 portrait | full-height world (`EXPAND` + fix 2770 canvas bug); HUD stacked; readable fonts ≥ 14px |
| 1024×768 tablet | hybrid scaling |

**Shortcuts:** document in HUD help line; tests in `test_class_select_viewport.gd` + iter8 mobile tests.

---

## 5. Production-ready acceptance criteria (checklist)

1. **Live deploy:** `git push origin main`; `docs/index.pck` sha256 on GitHub equals local export; `capture_screens.mjs` on live URL saved under `/tmp/poe2-live-after-<date>/`.
2. **No placeholders:** Automated grep/visual QA — no `ColorRect` player/enemy draw paths in gameplay; screenshot review signed off for desktop + 3 mobile layouts.
3. **Player:** All 12 classes show animated idle/walk/attack on **web** (AnimatedSprite2D or canvas atlas); cast/hit/death present.
4. **Enemies:** Distinct sprites per archetype; campaign bosses recognizable; pinnacle bosses have unique art.
5. **Terrain:** All 9 campaign zones use biome tilesets with autotiling; grid seams not visible at 1:1 pixel scale in gameplay screenshot.
6. **World scale:** Scrolled gameplay screenshot shows area outside initial viewport for every campaign zone.
7. **POIs:** Waypoint/shrine/strongbox/vendor/exit visible in-world and on map.
8. **Loot/items:** Every equipment slot type has inventory icon; ground loot uses icon not square.
9. **UI:** Life/mana orbs or approved PoE-style gauges; skill bar shows gem icons; inventory uses 9-slice frames.
10. **Maps:** Tab map shows zone basemap + fog; minimap matches; campaign graph illustrated.
11. **Endgame:** Atlas map device zone renders map terrain; T15 run completable visually distinct.
12. **Mobile:** Portrait gameplay fills ≥ 85% vertical space; no 2770px canvas bug; touch map close works.
13. **Performance:** Web stable 30+ FPS on Playwright throttle profile; no runaway MultiMesh counts.
14. **Tests:** `./tests/run-tests.sh` → `TOTAL passed≥413 failed=0`, viewport suite passes.
15. **Legal:** All art from repo generator or hand-authored; no external PoE2 asset files.

---

## 6. Gap list summary (from live build)

See `specs/poe2-live-gap-list-2026-12-21.md`. **Immediate:** push Iteration 8+ export (DEP-01), eliminate rectangle player/enemies on live (GFX-*), fix portrait letterboxing (MOB-*).

---

## 7. Iteration roadmap (production loop)

Each iteration: implement scope → tests → local web export → `capture_screens.mjs` → honest PNG review → commit(s) with env git identity → push when Michael authorizes → append `requests-log.md`.

### Iteration 9 — Deploy & parity (export what exists + critical live fixes)

**Scope:**

- Export Godot web to `docs/`; push `main`; verify live `.pck` hash.
- Ensure web uses animated sheets where possible (fix AtlasTexture web path).
- Portrait web shell: cap internal height to device aspect (fix 2770).
- Re-capture live screenshots; close DEP-01.

**Exit:** Live gameplay shows iter8-style terrain + humanoids (not green/red rects); MOB-04 fixed or mitigated; tests 413 green; live hash match.

### Iteration 10 — Terrain autotile & seamless zones

**Scope:**

- Generate biome autotile atlases; update `procedural_arena` / terrain renderer; reduce seam visibility.
- Per-zone generator seeds and size from `campaign_acts.json` biome field.
- Wall/cliff strips per biome.

**Exit:** MAP-02 resolved in screenshots; headless tests for terrain cell counts; no new test failures.

### Iteration 11 — Map art overhaul

**Scope:**

- Static zone basemap PNGs (9) + fog overlay on world coords; illustrated campaign graph.
- POI sprites on map; minimap cleanup (no overlapping text).

**Exit:** UI-MAP-01/02 closed; Tab map matches zone shape; legend complete.

### Iteration 12 — Character & enemy polish

**Scope:**

- extend `generate_pixel_art.py`: cast/hit/death sheets; boss uniques; biome enemy tints.
- Class select: full portrait cards + frames.

**Exit:** GFX-PLR-03, GFX-ENY-02, GFX-CLS-01 closed; web animations verified.

### Iteration 13 — Items, loot, UI chrome

**Scope:**

- Currency/gem/base item icon set (prioritize top 40 bases + all currency types).
- HUD orbs, skill bar gems, inventory 9-slice; bitmap font.

**Exit:** UI-01/02/04, GFX-Loot-02/03 closed.

### Iteration 14 — Props, POIs, transitions

**Scope:**

- Biome prop library; in-world POI entities; zone transition fades + exit portals.

**Exit:** GFX-POI-01, MAP-07 closed.

### Iteration 15 — VFX, telegraphs, ailments

**Scope:**

- Projectile/ailment pixel VFX; boss telegraph variety; damage number font.

**Exit:** FX-01/02/03 closed.

### Iteration 16 — Endgame map visuals

**Scope:**

- Map instance biomes; mechanic overlays; pinnacle boss sprites; citadel tileset.

**Exit:** MAP-06, GFX-ENY-03 closed.

### Iteration 17 — Mobile polish, scroll camera & art density

**Scope:**

- **Camera:** `zone_arena` always uses `maxf(zoom_x, zoom_y)` so desktop/tablet scroll the world (closes MAP-01/05 regression).
- **Touch HUD:** Web wide landscape (≥1024×580, aspect >1.15) hides touch chrome unless `?touch=1`; HUD top margin when touch active.
- **Art:** Seamless tile-periodic floor noise (no 8px grid); class portraits upscale to fill card art area; player/enemy on-screen scale bump.
- **HUD:** Portrait font scale ≥14px; hide desktop help line when touch HUD visible.
- Safe areas; joystick relayout; `capture_screens.mjs` matrix on local export.

**Exit:** MOB-01/02 partial pass on screenshots; MAP-01 scroll on desktop; GFX-CLS-01 portraits fill cards; acceptance #12 closer; tests +7 iter17.

### Iteration 18 — Production hardening

**Scope:**

- Performance pass; live verification automation in CI script; final acceptance checklist §5 all checked.

**Exit:** Michael sign-off; requests-log `done`; plan `status: ready` for human `approved`.

### Iteration 19 — Illustration silhouettes, floor lattice, portrait viewport, map fog

**Scope:**

- Class/cape/quiver/horn silhouette flair in `generate_pixel_art.py`; richer melee weapons/greaves; enemy brute horn band + shield mass.
- Three-octave seamless floor noise; softer autotile edge width; per-tile MultiMesh scale jitter (MAP-02).
- Web portrait `CONTENT_SCALE_ASPECT_KEEP_HEIGHT` + `PORTRAIT_WEB_DESIGN` (MOB-01).
- `ZoneExplorationGrid.fog_strength_at` + 4×4 subcell fog on Tab map (UI-MAP-03).
- Player/enemy on-screen scale 2.78 / 2.68.

**Exit:** Screenshots show distinct class silhouettes at crop zoom; portrait `viewport_h` ≤ 1320; tests +7 iter19; export + live hash verify.

### Iteration 20 — 80px illustration pass, macro floor underlay, capture stability

**Scope:**

- `HUMANOID_FRAME = 80` with `_draw_illustration_detail` (fingers, buckles, cheek shading, weapon hilts); portrait source enlarged.
- 128px `tile_floor_*_macro.png` underlay + `FLOOR_TILE_OVERLAP` 1.08 and per-tile position jitter (MAP-02 lattice break).
- Player/enemy scale 2.5 / 2.42 to preserve on-screen size; `capture_screens.mjs` panel flow try/catch + longer panel key waits.

**Exit:** Gameplay crop shows denser humanoids; floor lattice less visible; portrait + full viewport matrix shots; tests +8 iter20; export + live hash verify.

### Iteration 21 — 256px feathered macro, interior detail cull, stride-gap silhouettes

**Scope:**

- `MACRO_TILE_RENDER = 256` with `_feather_macro_alpha` radial edge fade on biome macro washes; denser overlapping macro placement (`FLOOR_MACRO_RENDER_PX`).
- `FLOOR_DETAIL_INTERIOR_SKIP`: skip 64px autotile instances where neighbor mask is 0 (macro-only interior; edges retain transition tiles).
- Humanoid hip stride gap + Geonor boss oversized blade/cape silhouette in generator.
- Playwright capture: SwiftShader + `--disable-dev-shm-usage` / `--no-sandbox` for headless node runs.

**Exit:** MAP-02 lattice markedly softer in gameplay crop; GFX-PLR-01/GFX-ENY-01 show separated legs at zoom; tests +7 iter21; export + live hash verify; viewport screenshot matrix attempted.

---

## 8. Revision log

| Version | Date | Summary |
|---------|------|---------|
| v7-production | 2026-12-21 | Complete-game graphics/maps/interactions plan; supersedes v6 for presentation layer; links gap list and iterations 9–18 |
| v8-production | 2026-12-21 14:20 AEDT | Michael stopped development; appended §10 full development decisions & ideas log (slices 1–5, feature loop 1–8, production loop sessions 1–14 / iterations 9–21); status not production-ready |

---

## 9. References

- Mechanics plan: `plans/2026-12-20-poe2-2d-arpg-plan.md` (v6)
- Feature backlog: `specs/poe2-feature-backlog.md`
- Graphics audit: `specs/poe2-graphics-mobile-audit.md`
- Full analysis: `docs/full-feature-analysis.md`
- Data: `build/data/*.json`
- Capture: `scripts/capture_screens.mjs`, `POE2_SHOTS_DIR`

---

## 10. Development decisions and ideas log (full history)

Chronological record of **decisions and ideas** during poe2-2d-arpg development, **20 Dec 2026** (initial build) through **21 Dec 2026 12:15 AEDT** (production loop Iteration 21) and **14:20 AEDT** (Michael stop). Each entry: **date/time AEDT** (if known), **decision**, **reason / source request**, **evidence**. Nothing below is invented; see **§10.12** for expected items not found in sources.

### 10.1 Engine, architecture and process decisions

1. **2026-12-20 07:03 AEDT** — **Godot 4.7.2** on `buspc`; offline `references/poe2-wiki/` (73 pages) as mechanics corpus; MSF-153 scope. **Reason:** Michael build request + DevWS2 CRAFT bootstrap. **Evidence:** `specs/requests-log.md` row 07:03; `173fe6c`; `plans/2026-12-20-poe2-2d-arpg-plan.md` v1 `de74034`.
2. **2026-12-20 07:04 AEDT** — **Frequent atomic checkpoint commits** per feature/test gate. **Reason:** Michael explicit process rule. **Evidence:** `specs/requests-log.md` 07:04; slice branch SHAs through `2adf128`.
3. **2026-12-20 07:16 AEDT** — **Append-only `specs/requests-log.md`** for all Michael/modir requests. **Reason:** DevWS2 convention. **Evidence:** `specs/requests-log.md` 07:16; `9a9d960`.
4. **2026-12-20 07:14–07:16 AEDT** — **Five revision audits** on mechanics plan → **v6** (math, schema, pacing, Godot UI, testability). **Reason:** Stage 2 plan quality gates before vertical slices. **Evidence:** `plans/2026-12-20-poe2-2d-arpg-plan.md` §13; commits `4d18a4f`…`bcf9877`.
5. **2026-12-20 07:18–07:28 AEDT** — **Five vertical slices** on branches, `--no-ff` merge to `main`: (1) core combat, (2) items/crafting, (3) three-act gameplay, (4) endgame mapping, (5) save/load + Stage 5 review. **Reason:** v6 slice plan. **Evidence:** `specs/requests-log.md` rows Slice 1–5; `plans/2026-12-20-poe2-2d-arpg-stage5-review.md`.
6. **2026-12-20** — **Headless test harness** `./tests/run-tests.sh` → Godot `run_all_tests.gd`; cumulative assertion gates (69→261 by Stage 5). **Reason:** v6 §11 testability audit. **Evidence:** `plans/2026-12-20-poe2-2d-arpg-stage5-review.md` §2; `2adf128`.
7. **2026-12-20** — **Data-driven JSON packs** under `build/data/` loaded via `DataRegistry` autoload. **Reason:** v6 Rev2 schema audit. **Evidence:** `plans/2026-12-20-poe2-2d-arpg-plan.md` §10; `7b95ba3`.
8. **2026-12-20 10:14 AEDT** — **Web export** preset single-threaded GLFW; shipped static site under **`docs/`** for **GitHub Pages** (`mhaiprojects/poe2-2d-arpg`). **Reason:** Michael voice browser deploy. **Evidence:** `9de8d22`; `specs/requests-log.md` 10:16.
9. **2026-12-20 13:19 AEDT** — **Wiki-driven feature loop** with backlog doc `specs/poe2-feature-backlog.md` citing pathofexile2.com + poe2wiki. **Reason:** Michael dev-loop request. **Evidence:** `961051a`; `specs/requests-log.md` 13:19.
10. **2026-12-20 15:38 AEDT** — **Feature Loop Iteration 7 cancelled** by Michael; never started. **Reason:** Michael cancel. **Evidence:** `specs/requests-log.md` 15:38; `/tmp/modir-live/modir-poe2-loop-iter8-1797743273.prompt.txt`.
11. **2026-12-20 16:06 AEDT** — **`docs/full-feature-analysis.md`** as lossless merge of wiki digest + v6 plan + backlog (docs-only commit, no web export change in that step). **Reason:** Michael consolidated analysis. **Evidence:** `d601c8f`; `specs/requests-log.md` 16:06.
12. **2026-12-21 09:06 AEDT** — **v7 production plan** (this document, iterations 9–18+) superseding v6 for **presentation** only; combat/economy stays v6. **Reason:** Michael complete-game graphics/maps request. **Evidence:** `192f63a`; `plans/2026-12-20-poe2-2d-arpg-plan.md` revision pointer.
13. **2026-12-21 09:06 AEDT** — **`specs/poe2-live-gap-list-2026-12-21.md`** baseline vs live Iter6 export. **Reason:** production loop Session 1. **Evidence:** `192f63a`.
14. **2026-12-21** — **Production loop supervisor** (`run-modir-poe2-prodloop-20261221.sh`), session cap **14**, push when Michael authorizes, **live `.pck` sha256 verification** after each deploy. **Reason:** v7 §7; `/tmp/modir-live/poe2-prod-prompt-loop.txt`. **Evidence:** `specs/requests-log.md` production rows; `/tmp/modir-live/poe2-prod-loop-state.md`.
15. **2026-12-21 11:20 AEDT** — **`tests/verify-live-pck.sh`** automated live hash check (introduced Iteration 18). **Reason:** close DEP-02 gap. **Evidence:** `6fc8944`; `modir-poe2-prod-s11-report.md`.
16. **2026-12-20** — **Original art only**: procedural `build/tools/generate_pixel_art.py` + repo PNGs; **no copyrighted PoE2 rips**. **Reason:** v7 §3; gap list legal row. **Evidence:** plan §1; acceptance §5 #15; `poe2-prod-loop-state.md`.
17. **2026-12-21 14:20 AEDT** — **Stop all further production/game work**; document decisions in plan v8. **Reason:** Michael request (this revision). **Evidence:** `specs/requests-log.md` 2026-12-21 14:20 AEDT row; plan v8 §10.

### 10.2 Mechanics and systems decisions

1. **2026-12-20 Slice 1** — **PoE2 hit pipeline**: conversion graph with >100% normalization, increased floor 0.01, armour D=0 guard, resist −200..90%, entropy evasion, ailment thresholds, heavy stun. **Reason:** v6 Rev1 math audit. **Evidence:** `plans/2026-12-20-poe2-2d-arpg-plan.md` §2.9; `5de93b2`, `2f65059`.
2. **2026-12-20 Slice 1** — **Gems + Spirit** reserve; active/support gems in JSON; `TestGems`. **Reason:** v6 §3. **Evidence:** `8af7a37`; stage5 review matrix.
3. **2026-12-20 Slice 1** — **46-node passive tree + ascendancy** data hooks (expanded in Phase 2). **Reason:** v6 §5. **Evidence:** `513e53b`.
4. **2026-12-20 Slice 2** — **ItemInstance**, equipment slots, **PoE2 Chaos remove+add crafting**, flasks/charms runtime. **Reason:** v6 §5–6. **Evidence:** `specs/requests-log.md` 07:56; `18c51c7`.
5. **2026-12-20 Slice 3** — **9 campaign zones**, 3 biomes, `CampaignManager`/`ProgressionSystem`, boss telegraphs, procedural arenas. **Reason:** v6 §7, §9. **Evidence:** `6a18e9b`; `ff5c9d8`.
6. **2026-12-20 Slice 4** — **Endgame primary focus**: Waystones T1–15, Atlas graph/fog, tablets, Map Device, Breach/Ritual/Delirium/Expedition, Citadel→Arbiter. **Reason:** Michael original scope + v6 §8. **Evidence:** `5d27912`; `2f11c0f`…`3d60701`.
7. **2026-12-20 Slice 5** — **JSON save/load** `user://save_slot_0.json`, Continue/Pause UI, E2E + scene smoke (93 scenes). **Reason:** v6 slice 5. **Evidence:** `695e362`, `0890002`; stage5 review.
8. **2026-12-20 13:27 AEDT** — **ES recharge delay/tick** (Iter1 wiki parity). **Reason:** feature loop backlog. **Evidence:** `ade1c06`; `specs/requests-log.md` 13:29.
9. **2026-12-20 13:27 AEDT** — **Light + heavy stun** meter rules (Iter1). **Reason:** wiki PoE2 stun. **Evidence:** `9ededcd`.
10. **2026-12-20 13:27 AEDT** — **Gambling vendor + gold** economy hook; **shrines/strongboxes** world data. **Reason:** Iter1 research. **Evidence:** `bd51e1b`, `e13e75b`.
11. **2026-12-20 10:36–10:56 AEDT** — **Phase 2**: Ascendancy Trials, weapon swap (X), uncut gems, runes/charms polish, **5 pinnacle bosses**, procedural SFX + mute. **Reason:** Michael Phase 2 after browser. **Evidence:** `58a7fc6`, `4ea1aca`, `5c4b9e5`; tests 303; `specs/requests-log.md` 10:56.
12. **2026-12-20 07:56 AEDT** — **Geonor's Fury** unique `base_id` → `rusted_hatchet` (data fix). **Reason:** schema consistency. **Evidence:** `10142c7`.

### 10.3 Class roster decisions

1. **2026-12-20 Slice 1** — Initial **classes JSON** + attributes for combat dummy/player. **Evidence:** `513e53b`; v6 plan.
2. **2026-12-20 10:36 AEDT** — Expand to **12 classes** and **24+ ascendancies** in data + class-select UI (Phase 2 Session 1). **Reason:** Michael Phase 2 queue. **Evidence:** `58a7fc6`; `specs/requests-log.md` 10:56.
3. **2026-12-20 13:58 AEDT** — **32px class body sprites** + portraits in generator (Iter3). **Evidence:** `dc0e245`.
4. **2026-12-20 14:41 AEDT** — **48px** outlined class sprites + inventory grid (Iter4). **Evidence:** `242cccb`.
5. **2026-12-20 15:27 AEDT** — **AnimatedSprite2D sheets** idle/walk/attack per class (Iter6). **Evidence:** `b73772d`.
6. **2026-12-21 09:49 AEDT** — **128×160 class portraits** on cards; shaded humanoid regen (Iter11). **Evidence:** `2e9c815`, `8dae2f1`.
7. **2026-12-21 10:18 AEDT** — **Larger class cards** + archetype flair in portraits (Iter14). **Evidence:** `f27a1ca`, `5d5dd03`.
8. **2026-12-21 11:28 AEDT** — **Silhouette flair** per class (cloaks, quivers, horns) in generator (Iter19). **Evidence:** `16633ef`; `modir-poe2-prod-s12-report.md`.

### 10.4 Graphics and art decisions

1. **2026-12-20 13:40 AEDT** — Introduce **`build/tools/generate_pixel_art.py`** + `build/assets/pixel/`; nearest-neighbour filter (`default_texture_filter=0`). **Reason:** Michael quality pixel art. **Evidence:** `c1a2061`, `b3e9292`; `specs/poe2-graphics-mobile-audit.md`.
2. **2026-12-20** — **Legal rule**: all gameplay art from generator/hand-edit in repo. **Evidence:** v7 §1; plan acceptance #15.
3. **2026-12-20 13:58 AEDT** — **16px → 32px** class tiles + biome floor PNGs (Iter3). **Evidence:** `dc0e245`; requests-log Iter3.
4. **2026-12-20 14:41 AEDT** — **48px** humanoid scale + outlines (Iter4). **Evidence:** `242cccb`.
5. **2026-12-20 14:52 AEDT** — Fix **player sliver** + replace red-circle melee with **humanoid enemy PNGs** (Iter5). **Evidence:** `a0f84bb`; iter5 prompt facts.
6. **2026-12-20 15:27 AEDT** — **Enemy caster/beast** sheets; brick/crack floors; loot shape icons (Iter6). **Evidence:** `b73772d`.
7. **2026-12-20 16:23 AEDT** — **48px procedural humanoids** on web static fallback (Iter8); chunky but not flat rects. **Evidence:** `9c37a10`; iter8 report.
8. **2026-12-21 09:19 AEDT** — **Web AnimatedSprite2D** parity (remove static rectangle fallback) (Iter9). **Evidence:** `0e3f4ca`; s2 report.
9. **2026-12-21 09:40 AEDT** — **16-tile autotile atlases** + seamless floor gen without ink borders (Iter10). **Evidence:** `b636390`.
10. **2026-12-21 09:49 AEDT** — **9 zone basemap PNGs** for Tab/minimap underlay (Iter11). **Evidence:** `2e9c815`.
11. **2026-12-21 10:03 AEDT** — **48×64 → animation rows** cast/hit/death; **unique boss** Geonor/Jamanra/Doryani sprites; **64px** floor cohesion (Iter12). **Evidence:** `c50458e`.
12. **2026-12-21 10:11 AEDT** — **15 currency + 20 gem + 40 inv** icons; HUD orbs + skill gem bar (Iter13). **Evidence:** `5a71cbc`.
13. **2026-12-21 10:18 AEDT** — Biome **props**, **48px world POI** sprites, zone **fade** (Iter14). **Evidence:** `f27a1ca`.
14. **2026-12-21 10:26 AEDT** — **Elemental projectiles**, telegraph cone/beam, ailment overlays, bitmap damage numbers (Iter15). **Evidence:** `7e13560`, `3b398cb`.
15. **2026-12-21 10:31 AEDT** — **5 pinnacle boss** sprites + **citadel** tileset; cohesive ogham palette (Iter16). **Evidence:** `ab2c6ed`.
16. **2026-12-21 11:07 AEDT** — Player/enemy on-screen **scale bumps** 2.65/2.55; seamless periodic floor noise (Iter17). **Evidence:** `648ffc8`.
17. **2026-12-21 11:20 AEDT** — **72px humanoid regen** (`HUMANOID_FRAME`), 2-octave floor noise, tile rotation jitter (Iter18). **Evidence:** `6fc8944`.
18. **2026-12-21 11:28 AEDT** — **80px** frame target in Iter20 prep; Iter19 silhouette pass at prior frame. **Evidence:** iter19/20 commits.
19. **2026-12-21 11:28 AEDT** — **3-octave** floor noise + per-tile MultiMesh scale jitter (Iter19). **Evidence:** `16633ef`; s12 report notes **diagonal 64px repetition** still obvious.
20. **2026-12-21 11:56 AEDT** — **`HUMANOID_FRAME = 80`** + illustration detail layer; **128px macro floor** underlay + 1.08 overlap (Iter20). **Evidence:** `0ecff2e`, `f39b77a`.
21. **2026-12-21 12:13 AEDT** — **`MACRO_TILE_RENDER = 256`** feathered macro wash; **interior autotile cull** (mask 0); stride-gap humanoids + Geonor blade polish (Iter21). **Evidence:** `04f3b6f`; s14 report.

### 10.5 Maps and world decisions

1. **2026-12-20 13:40 AEDT** — **Corner minimap + Tab overlay** with fog and POIs (`ZoneMapRegistry`). **Evidence:** `8957fd6`.
2. **2026-12-20 13:58 AEDT** — **Terrain-shaped** explored cells on map (Iter3). **Evidence:** `5ce9179`.
3. **2026-12-20 14:41 AEDT** — **Coastline edges** on grid map (Iter4). **Evidence:** `82b98cd`.
4. **2026-12-20 14:52 AEDT** — **Seeded organic corridors** + fog on explored edges (Iter5). **Evidence:** `a4753a6`.
5. **2026-12-20 15:27 AEDT** — Map from **walked cells** only + legend (Iter6). **Evidence:** `6a14329`.
6. **2026-12-20 16:23 AEDT** — **2560×1920** arena, organic oval terrain, **follow/scroll camera**, textured soft fog (Iter8). **Evidence:** `c4cb09a`, `9c37a10`; iter8 report.
7. **2026-12-21 09:40 AEDT** — Boss/large zone **arena sizes** from campaign data (Iter10). **Evidence:** `b636390`.
8. **2026-12-21 09:49 AEDT** — Static **zone basemap** layer under fog (Iter11). **Evidence:** `8dae2f1`.
9. **2026-12-21 11:07 AEDT** — **`maxf(zoom_x, zoom_y)`** camera so desktop scrolls world (Iter17). **Evidence:** `648ffc8`; s10 report.
10. **2026-12-21 11:28 AEDT** — **`fog_strength_at`** subcell fog on Tab map (Iter19). **Evidence:** `16633ef`; UI-MAP-03 partial in state file.
11. **2026-12-21** — Endgame maps use **citadel_ashen** biome tiles when in atlas instances (Iter16). **Evidence:** `ab2c6ed`; requests-log s9.
12. **2026-12-21 12:13 AEDT** — Macro floor dominates interior; **edge brick lattice** remains on cliffs (Iter21). **Evidence:** s14 report; `poe2-prod-loop-state.md` MAP-02 partial.

### 10.6 Interactions, UI and mobile decisions

1. **2026-12-20 13:40 AEDT** — **`MobileInput` autoload**, virtual joystick, on-screen buttons, web **`?touch=1`**. **Evidence:** `0ebe871`.
2. **2026-12-20 15:27 AEDT** — Touch **Map** normalized coords; **Close Map** button; hide HUD under map (Iter6). **Evidence:** `5d9172e`, `5998597`.
3. **2026-12-20 16:23 AEDT** — **`TouchWorldNav`**: tap-to-walk, drag camera pan; HUD touch hit-test (Iter8). **Evidence:** `a986138`.
4. **2026-12-20 15:27 AEDT** — Web **EXPAND** stretch + larger portrait class-select (Iter6). **Evidence:** `c4bde93`.
5. **2026-12-21 09:19 AEDT** — Web portrait **`content_scale_size` 720×1280** to fix **2770px** canvas height (MOB-04 mitigation). **Evidence:** `0e3f4ca`; s2 report (`viewport_h=1558`).
6. **2026-12-21 09:49 AEDT** — **Desktop touch HUD hidden** unless narrow viewport or `?touch=1` (Iter11). **Evidence:** `8dae2f1`.
7. **2026-12-21 10:31 AEDT** — Reinforce guard: web desktop **1280×720** touch HUD off unless `?touch=1` (Iter16). **Evidence:** `ab2c6ed`; s14 live probe `touch_hud=false`.
8. **2026-12-21 11:07 AEDT** — HUD top margin when touch active; hide desktop help line under touch HUD (Iter17). **Evidence:** `648ffc8`.
9. **2026-12-21 11:20 AEDT** — Portrait camera zoom **0.96** for tighter fill (Iter18). **Evidence:** s11 report.
10. **2026-12-21 11:31 AEDT** — Web portrait **`CONTENT_SCALE_ASPECT_KEEP_HEIGHT`** + `PORTRAIT_WEB_DESIGN` (Iter19). **Evidence:** `16633ef`.
11. **2026-12-20 14:41 AEDT** — Class select **Play/Sandbox** footer fit 1280×720 (Iter4). **Evidence:** `fe0ad8b`.
12. **2026-12-20 14:41 AEDT** — **`capture_screens.mjs`** + `?autostart=` (later removed Iter5); **`__POE2_SCREEN`** probe (Iter5+). **Evidence:** `760f5f4`, `5288f75`.

### 10.7 Loop, deployment and process decisions

1. **2026-12-20 10:56 AEDT** — **Push Pages** after Phase 2; Playwright smoke class-select 12-up. **Evidence:** `5c4b9e5`; requests-log.
2. **2026-12-20 15:49 AEDT** — Feature loop iterations **export `docs/`** on push through Iter6. **Evidence:** `2410822`.
3. **2026-12-20 16:23 AEDT** — **Iter8 intentionally not pushed** until production loop (DEP-01 documented). **Evidence:** iter8 report; gap list DEP-01.
4. **2026-12-21 09:19 AEDT** — **Iteration 9 deploy** closes DEP-01 (live gets iter8+9). **Evidence:** `7ee0d4c`; s2 report.
5. **2026-12-21** — Each production session: implement → tests → export → **honest PNG review** → commit → push → **`verify-live-pck.sh`** → append requests-log. **Evidence:** v7 §7; all `modir-poe2-prod-s*-report.md`.
6. **2026-12-21** — **Screenshot evidence** paths `/tmp/poe2-prod-shots/sN` and `sN-live`. **Evidence:** requests-log production rows.
7. **2026-12-21** — **Playwright `#canvas` timeout** recurring; MCP Playwright used for s10–s14 when node script fails. **Evidence:** s9–s14 reports; loop state “capture_screens.mjs probe never satisfies wait”.
8. **2026-12-21 12:13 AEDT** — Iter21: SwiftShader / `--disable-dev-shm-usage` / `--no-sandbox` for headless capture attempts. **Evidence:** plan § Iteration 21; `04f3b6f`.
9. **2026-12-21** — Production loop status **CONTINUE** through Session 14; **not** Michael sign-off. **Evidence:** `poe2-prod-status.txt`; s14 report.
10. **2026-12-21 12:15 AEDT** — Session **14 cap** reached with Iteration **21** complete; loop idle until Michael stop. **Evidence:** `poe2-prod-loop-state.md`; requests-log 12:15 row.

### 10.8 Reviewer findings and course corrections (chronological)

1. **~2026-12-20 (post-Iter4)** — Live **grey gameplay** was Atlas modal / HUD stretch skew, not dead WebGL; fix stretch + MultiMesh floor. **Evidence:** `/tmp/modir-live/modir-poe2-loop-iter4-1797737111.log`.
2. **~2026-12-20 (post-Iter4)** — **Touch Map** did not open on mobile viewports (wrong probe coords). **Evidence:** iter5 prompt facts; `86a1794`.
3. **~2026-12-20 (post-Iter4)** — **Green/red rectangle** player/enemies on live. **Evidence:** iter5/6 prompts; gap list GFX-PLR-01.
4. **~2026-12-20 (post-Iter5)** — **Portrait letterboxing** / thin gameplay strip; **2770** internal height on web. **Evidence:** iter6 requests-log; iter8 report.
5. **2026-12-21 ~09:30 AEDT** — **Review addendum** (Michael): rectangle **sheet assets** still not “rich pixel art”; **noisy contrasting terrain** + grid lines; **touch HUD on desktop**; **class cards** tiny figure + flat color block; **do not pass acceptance on code alone** — zoom gameplay PNGs. **Evidence:** `/tmp/modir-live/poe2-prod-review-addendum.md`; embedded in s2–s14 prompts.
6. **2026-12-21 09:20 AEDT (s2)** — After Iter9 deploy: DEP-01 closed; humanoids on live; **GFX-PLR-01/ENY-01 still open** per addendum; grid + class cards remain. **Evidence:** `modir-poe2-prod-s2-report.md`.
7. **2026-12-21 09:42 AEDT (s3)** — Autotile helped; **32px repetition** still visible. **Evidence:** requests-log Iter10.
8. **2026-12-21 10:26 AEDT (s8)** — Limbs visible in PNG review; **chunky at high zoom** — partial only. **Evidence:** s8 report.
9. **2026-12-21 11:34 AEDT (s12 / Iter19)** — **Diagonal 64px tile repetition** obvious on gameplay floor (MAP-02 partial). **Evidence:** `modir-poe2-prod-s12-report.md`.
10. **2026-12-21 11:57 AEDT (s13 / Iter20)** — Macro wash helps; **still-visible repeating diagonal/tiling**. **Evidence:** `modir-poe2-prod-s13-report.md`.
11. **2026-12-21 12:15 AEDT (s14 / Iter21)** — Interior macro soft; **cliff brick lattice** remains; enemies “red vertical blocks” at gameplay zoom. **Evidence:** `modir-poe2-prod-s14-report.md`.

### 10.9 Iteration-by-iteration decision table

| Iteration | Session / phase | What was decided/changed | Key commits | Outcome (judged) | Reviewer verdict |
|-----------|-----------------|---------------------------|-------------|------------------|------------------|
| Slice 1–5 | 20 Dec build | Mechanics vertical slice v6 | `9a9d960`…`a01b88b` | **done** (261 tests) | stage5 review shipped |
| Phase 2 | 20 Dec | 12 classes, trials, pinnacles, audio | `58a7fc6`…`5c4b9e5` | **done** (303 tests) | requests-log |
| FL 1 | 20 Dec 13:27 | ES, stun, vendor, shrines | `961051a`…`d25ce3d` | **done** | backlog updated |
| FL 2 | 20 Dec 13:40 | Pixel art, map, mobile HUD | `b3e9292`…`63151de` | **partial** | audit baseline |
| FL 3 | 20 Dec 13:58 | 32px sprites, terrain map, panels | `5ce9179`…`393e9a1` | **partial** | canvas coords flaky |
| FL 4 | 20 Dec 14:41 | Web grey fix, 48px, capture script | `f13ca6d`…`3f60c6a` | **partial** | iter4 log |
| FL 5 | 20 Dec 14:52 | Humanoids, organic map, expand | `5288f75`…`62019cf` | **partial** | iter5 summary |
| FL 6 | 20 Dec 15:27 | Anim sheets, walked map, Close Map | `b73772d`…`2410822` | **partial** | 2770 viewport |
| FL 7 | — | **Cancelled** | — | **cancelled** | Michael 15:38 |
| FL 8 | 20 Dec 16:23 | 2560×1920, touch nav, map textures | `c4cb09a`…`6ed4d8a` | **partial** | not pushed until Iter9 |
| PL 9 | S2 09:19 | Web anims, portrait 720×1280, deploy | `0e3f4ca`, `7ee0d4c` | **partial** | addendum: still rectangles |
| PL 10 | S3 09:40 | Autotile atlases, seamless floors | `b636390`, `7090e12` | **partial** | grid still visible |
| PL 11 | S4 09:49 | Basemaps, portraits, touch guard | `2e9c815`…`cbcc6ac` | **partial** | MAP-02/UI-MAP open |
| PL 12 | S5 10:03 | Cast/hit/death, bosses, 64px terrain | `c50458e`, `4429046` | **partial** | chunky humanoids |
| PL 13 | S6 10:11 | HUD orbs, icons, gem bar | `5a71cbc`, `f73b4d9` | **partial** | GFX gaps remain |
| PL 14 | S7 10:18 | Props, POIs, zone fade | `f27a1ca`, `384aa2e` | **partial** | blocky at zoom |
| PL 15 | S8 10:26 | VFX, telegraphs, damage font | `7e13560`, `21c0ebc` | **partial** | partial GFX |
| PL 16 | S9 10:31 | Pinnacle art, citadel, palette | `ab2c6ed`, `ff4efca` | **partial** | open GFX-PLR/ENY |
| PL 17 | S10 11:07 | Scroll camera, floor noise, scales | `648ffc8`, `4479771` | **partial** | s10 shots OK |
| PL 18 | S11 11:20 | 72px humanoids, fog gradient, verify script | `6fc8944`, `8b62037` | **partial** | tile lattice |
| PL 19 | S12 11:28 | Silhouettes, 3-octave noise, KEEP_HEIGHT | `16633ef`, `c97c164` | **partial** | **diagonal floor stripes** |
| PL 20 | S13 11:56 | 80px + macro 128px underlay | `0ecff2e`, `ef21596` | **partial** | diagonal tiling |
| PL 21 | S14 12:13 | 256px macro feather, interior cull | `04f3b6f`, `cf199e6` | **partial** | CONTINUE; not ready |
| **Stop** | 21 Dec 14:20 | Michael halts work; plan v8 log | (this doc) | **stopped** | not production-ready |

*FL = Feature Loop (20 Dec); PL = Production Loop (21 Dec).*

### 10.10 Current state and remaining gaps when work stopped

Source of truth for deploy/tests: `/tmp/modir-live/poe2-prod-loop-state.md` (updated ~12:15 AEDT). **Local/main:** `cf199e6`; **live pck:** `e0d8e29e…`; **tests:** 513 passed, 0 failed.

| Gap / topic | Status at stop | Source |
|-------------|----------------|--------|
| **Blocky / voxel-like humanoids** (GFX-PLR-01, GFX-ENY-01) | **partial** — limbs visible, not illustration-grade | s14 report; loop state; review addendum |
| **Crude class cards** (GFX-CLS-01) | **partial** — portraits fill card height but block-pixel figures | s14 report; addendum |
| **Area map not PoE2 hand-drawn** (UI-MAP-01) | **open/partial** — grid/basemap + subcell fog | gap list; loop state UI-MAP-03 |
| **Small / cell-based area map feel** | **partial** — improved fog/basemap but not full silhouette | requests-log Iter19–21 notes |
| **Mobile touch HUD on desktop** | **pass** at 1280×720 after Iter16–17 guards | s14 live probe; `touch_hud=false` |
| **MAP-02 floor seams / lattice** | **partial** — macro wash + interior cull; cliff edges linger | s14 report; s12 diagonal stripes |
| **Playwright capture matrix** | **blocked** — node `capture_screens.mjs` wasm timeout | loop state |
| **Mobile portrait live matrix** | **not shot** at Session 14 | loop state § acceptance #12 |
| **Michael production sign-off** | **not obtained** | s14 CONTINUE; this stop |
| **Desktop opening zoom** (initial camera feel) | *not documented in sources* — see §10.12 | — |

### 10.11 Deferred / not done items

From gap list (`specs/poe2-live-gap-list-2026-12-21.md`), loop state, v7 acceptance §5, and stage5 “future” items — still open when work stopped:

- **GFX-PLR-03** full cast/hit/death verified on web for all 12 classes at gameplay zoom.
- **GFX-ENY-02/03** campaign + pinnacle bosses readable at zoom (unique silhouettes).
- **GFX-Loot-02/03** per-base icons, full currency/gem coverage.
- **GFX-Prop-01** full biome prop library (trees, carts, vaal statues, etc.).
- **MAP-03/04/06/08** zone-specific architecture, illustrated campaign graph, per-tier map art.
- **UI-01–06** full PoE-style orbs, 9-slice on all panels, bitmap font everywhere.
- **FX-01–04** complete elemental VFX library and ailment overlays on sprites.
- **MOB-01/02** portrait gameplay fill and font scale — partially mitigated, not acceptance-passed on live matrix.
- **INT-03/04** loot filter polish, graphical zone transitions.
- **Iteration 22+** roadmap in loop state (anti-alias torsos, floor shader blur, capture probe fix, boss silhouettes, mobile portrait live matrix) — **not started** (stop).
- **Plan Iteration 18 “Michael sign-off / status ready”** — superseded by continued iterations 19–21 and final stop.

### 10.12 Decisions that could not be sourced

The following were **expected** in prompts or folklore but **no evidence** was found in git messages, `specs/requests-log.md`, plans, gap list, `/tmp/modir-live/poe2-prod-*`, or modir reports (do not treat as decided):

- **“Desktop opening zoom”** as a named bug or decision — only mentioned as an example in `/tmp/modir-live/poe2-plan-v8-decisions-prompt.txt`, not in game reports or gap list.
- **Exact pixel timeline 48×64 player frame** as a committed constant before Iter12 (sizes documented in v7 inventory and commits, but no single “decision memo” before code).
- **Iteration 19 vs 20** formal reviewer sign-off separate from session reports (no additional addendum files beyond `poe2-prod-review-addendum.md` ~09:30 AEDT).
- **Performance criterion §5 #13** (30+ FPS throttle) — not measured in any sourced log.
- **Full viewport screenshot matrix** completion for iterations 13–14 on **live** portrait/tablet (desktop live only verified in s14).
- **Whether production supervisor process formally terminated** at 14:20 AEDT in `poe2-prod-supervisor.log` (Michael stop recorded via this plan + requests-log only).


---

## 11. Reported issues (queued for later)

### FPS and lag — game runs very slow (reported 22 Dec 2026 15:27 AEDT)

- **Reported by:** Michael HAI, 22 Dec 2026 3:27 PM AEDT (voice call).
- **Report (verbatim):** "There is an FPS and lag issue. The game runs very slow. Just document for now, we'll fix later."
- **Symptom:** Severe FPS drop / lag — the game runs very slow.
- **Status:** Documented / queued — to investigate and fix later. No fix attempted yet; no profiling or diagnosis done.
- **Baseline commit:** `fbd0a9c9a88561db69607b7f949231b61a3b3762` (HEAD before this note was added).
- **Related criterion:** §5 #13 Performance (web stable 30+ FPS on Playwright throttle profile), which §10.12 notes was never measured.
