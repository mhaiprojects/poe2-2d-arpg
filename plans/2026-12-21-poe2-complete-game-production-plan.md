---
title: PoE2 2D ARPG — Complete Game Production Plan
status: draft
date: 2026-12-21
supersedes: plans/2026-12-20-poe2-2d-arpg-plan.md (v6 mechanics remain authoritative for combat/economy)
version: v7-production
engine: Godot 4.7.2
---

# PoE2 2D ARPG — Complete game production plan (v7)

Michael’s request (21 Dec 2026): ship **rich pixel art**, **complete maps**, and **full interactions** on the live GitHub Pages build, then iterate until production-ready. Mechanics and data packs are largely implemented (see `plans/2026-12-20-poe2-2d-arpg-plan.md` v6, `docs/full-feature-analysis.md`). This plan covers **graphics, world presentation, UX, mobile, deployment loop**, and **acceptance criteria**.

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

---

## 9. References

- Mechanics plan: `plans/2026-12-20-poe2-2d-arpg-plan.md` (v6)
- Feature backlog: `specs/poe2-feature-backlog.md`
- Graphics audit: `specs/poe2-graphics-mobile-audit.md`
- Full analysis: `docs/full-feature-analysis.md`
- Data: `build/data/*.json`
- Capture: `scripts/capture_screens.mjs`, `POE2_SHOTS_DIR`