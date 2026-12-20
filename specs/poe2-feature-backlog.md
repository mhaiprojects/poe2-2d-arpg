# PoE2 feature backlog (2D clone vs live game)

**Goal:** High-quality, complete 2D PoE2-style ARPG — gameplay parity, pixel art, mobile controls, and in-zone map (wiki/site driven).

**Development loop:** Research [pathofexile2.com](https://pathofexile2.com) (+ `internal-api/content.json` when SPA-only) and [poe2wiki.net](https://www.poe2wiki.net) (local mirror: `references/poe2-wiki/`) → update this table → implement → headless tests → export `docs/` and push `main` when green.

## Gameplay (wiki / site)

| Feature | Source URL(s) | Clone status | Priority | Iteration | Done (commit) |
|---------|---------------|--------------|----------|-----------|---------------|
| Light + Heavy Stun / poise / stagger | https://www.poe2wiki.net/wiki/Stun | **done** | P1 | 1 | 9ededcd |
| Energy Shield recharge delay + rate | https://www.poe2wiki.net/wiki/Energy_Shield | **done** | P1 | 1 | ade1c06 |
| Gambling vendor (Finn/Risu/Alva-style) | https://www.poe2wiki.net/wiki/Vendor | **done** | P2 | 1 | bd51e1b |
| Shrines (zone buff pickups) | PoE encounter corpus; ARPG staple | **done** | P2 | 1 | e13e75b |
| Strongboxes (extra loot chests) | Wiki breach/delve adj.; 2D loot spike | **done** | P2 | 1 | e13e75b |
| Waypoints / wells (checkpoint heal) | https://www.poe2wiki.net/wiki/Act_1 (waypoint maps) | missing | P2 | 3 | |
| Power / Frenzy / Endurance charges | Passive/skill corpus | missing | P2 | 3 | |
| Guard skills (Raise Shield, bone offering-style) | `block.json`, skill tables | missing | P2 | 3 | |
| Minions / spectres / tame beast | `vendor.json`, spirit | partial (spirit only) | P2 | 3 | |
| Totems | Skill corpus | missing | P3 | 4 | |
| Jewel sockets on passive tree | `passive_skill_tree.json` | missing | P2 | 3 | |
| Hideout + decoration Map Device | `map_device.json` | partial (device UI only) | P3 | 4 | |
| Vendor recipes (gold/chance) | Crafting/vendor pages | missing | P3 | 4 | |
| Rogue exiles | Endgame encounter family | missing | P3 | 4 | |
| Abyss / Beyond / Ultimatum / etc. | Official leagues / news | missing | P3 | 4+ | |
| Acts 4–6 + epilogue zones | https://pathofexile2.com | missing (3 acts only) | P1 | 3 | |
| Expedition logbooks (Atlas islands) | `expedition.json` | partial (mechanic stub) | P2 | 3 | |

## Graphics / pixel art

| Feature | Source URL(s) | Clone status | Priority | Iteration | Done (commit) |
|---------|---------------|--------------|----------|-----------|---------------|
| Pixel grid + nearest-neighbour + shared palette | ARPG best practice; PoE2 dark fantasy tone (original art only) | **done** | P0 | 2 | TBD |
| Player / enemy / boss sprites (replace circles) | Original procedural PNG generator | **done** | P0 | 2 | TBD |
| Biome floor/wall/props tiles | Act biomes on wiki | **done** (3 tile sets) | P1 | 2 | TBD |
| Loot / telegraph / POI icons | In-game map POI language (wiki waypoint icons as reference) | **done** | P1 | 2 | TBD |
| Class-select portraits (12) | https://pathofexile2.com/play | **done** | P2 | 3 | dc0e245 |
| Animated walk/attack sheets | — | missing | P3 | 4 | |
| Bitmap UI font + full 9-slice HUD | PoE UI tone (original) | partial (panel style) | P2 | 3 | |

## UI / UX

| Feature | Source URL(s) | Clone status | Priority | Iteration | Done (commit) |
|---------|---------------|--------------|----------|-----------|---------------|
| Pixel-styled modal/HUD theme | — | **partial** | P1 | 2 | TBD |
| Responsive panel layout portrait | Mobile UX | **done** (expand stretch + portrait grid) | P2 | 3 | ec6ae9e |

## Mobile controls

| Feature | Source URL(s) | Clone status | Priority | Iteration | Done (commit) |
|---------|---------------|--------------|----------|-----------|---------------|
| Touch detect + `?touch=1` debug | Web/mobile export | **done** | P0 | 2 | TBD |
| Virtual joystick + skill/flask/panel buttons | Mobile ARPG norms | **done** | P0 | 2 | TBD |
| Map button on touch HUD | PoE map access | **done** | P1 | 2 | TBD |
| ≥44px touch targets | Apple HIG / Material | **done** | P1 | 2 | TBD |

## In-game map (campaign areas)

| Feature | Source URL(s) | Clone status | Priority | Iteration | Done (commit) |
|---------|---------------|--------------|----------|-----------|---------------|
| Corner minimap terrain + fog | PoE2 act maps (filled walkable regions, fogged unseen) — https://www.poe2wiki.net/wiki/Act_1 | **done** | P0 | 3 | 5ce9179 |
| Full overlay **Tab** toggle (desktop + web) | PoE Tab tradition; custom HTML shell `preventDefault` on Tab | **done** | P0 | 3 | 5ce9179 |
| Explored vs unexplored + wall margin | Wiki act map screenshots; original grid renderer | **done** | P0 | 3 | 5ce9179 |
| Terrain **edge outline** (walkable silhouette, not convex blob) | [Act 1 maps](https://www.poe2wiki.net/wiki/Act_1) — filled regions with clear coastlines | **done** | P0 | 4 | TBD |
| POIs with pixel icons + legend | Wiki waypoint/boss markers; https://www.poe2wiki.net/wiki/Waypoint | **done** | P1 | 3 | 5ce9179 |
| Campaign graph (secondary tab) | Act 1–3 zone lists — https://pathofexile2.com | **done** | P1 | 3 | 5ce9179 |

**Map research URLs (Iteration 4)**

- https://pathofexile2.com/play — in-zone map UX (explored fill, POI readability)
- https://www.poe2wiki.net/wiki/Act_1 — terrain-shaped area map reference (Clearfell)
- https://www.poe2wiki.net/wiki/Waypoint — waypoint / travel marker icon vocabulary

**Map research URLs (Iteration 3)**

- https://pathofexile2.com — campaign structure; in-act maps vs Atlas endgame (site news / play flow)
- https://www.poe2wiki.net/wiki/Act_1 — Clearfell / Mud Burrow style overworld maps with explored fill
- https://www.poe2wiki.net/wiki/Act_2 — multi-route drylands map layout reference
- https://www.poe2wiki.net/wiki/Act_3 — present/past zone map variants
- https://www.poe2wiki.net/wiki/Waypoint — waypoint icon language on area maps
- Local mirror: `references/poe2-wiki/act_*.json` (map captions)

**Already in clone (do not re-queue):** 12 classes, 24 ascendancies, trials, weapon swap, gems/spirit/uncut, runes/charms, crafting, Atlas/waystones, tablets, mechanics, save/load, web export, GitHub Pages.

**Iteration 3 suggestion:** Waypoints/wells + charge stacks + class portraits + Acts 4–6 stub zones + bitmap font.

**Map research URLs (Iteration 5)**

- https://www.poe2wiki.net/wiki/Act_1 — organic corridor/room silhouettes on area maps (Clearfell)
- https://www.poe2wiki.net/wiki/Waypoint — waypoint glyph scale on overlay maps
- https://pathofexile2.com/play — in-zone full-screen map overlay and fog-of-war edges

**Graphics research URLs (Iteration 5)**

- https://pathofexile2.com/play — twelve-class silhouettes (original art only; reference proportions)
- https://www.poe2wiki.net/wiki/Character — class roster for portrait coverage checklist

**Iteration 6 (2026-12-20)**

| Area | Change | Source |
|------|--------|--------|
| Animated class sheets (idle/walk/attack) | `generate_pixel_art.py` → `player_*_sheet.png` + `AnimatedSprite2D` | https://pathofexile2.com/play |
| Distinct enemy sprites (melee/ranged/caster/beast/boss) | `enemy_*_sheet.png` | https://www.poe2wiki.net/wiki/Monster |
| Item-shaped ground loot | `loot_weapon/armor/ring/flask.png` | PoE loot readability (original silhouettes) |
| Textured floors (brick/crack, not checkerboard) | `tile_floor_desert.png`, `tile_floor_ogham.png` | https://www.poe2wiki.net/wiki/Act_1 |
| Map from walked cells only + fog edges + legend | `seed_spawn_only`, `zone_map_drawing.gd` | https://www.poe2wiki.net/wiki/Act_1 |
| Touch Map normalized `cx/cy` probe + HUD hide | `main.gd` `__POE2_SCREEN`, `ZoneMapLayer` | Mobile web QA |
| Capture: real Tab / touch Map (no `__POE2_CMD`) | `scripts/capture_screens.mjs` | CI/screenshot honesty |
| Web `EXPAND` viewport + 64px portraits | `viewport_layout.gd`, `class_select.gd` | Michael 13:22 mobile-complete bar |