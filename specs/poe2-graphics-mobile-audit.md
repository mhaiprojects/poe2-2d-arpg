# PoE2 2D clone — graphics & mobile audit (Iteration 2 baseline)

**Audited:** 2026-12-20 ~13:32 AEDT @ commit `4f99d57` (pre–Iteration 2 visuals).  
**Post-iter2 note:** pixel-art + map + mobile implemented in `build/`; this document records the **before** state and remaining gaps.

## Summary (baseline)

| Area | Baseline | Issues |
|------|----------|--------|
| Art pipeline | No gameplay PNGs under `build/`; only `docs/` export icons | Everything drawn with `_draw()` primitives |
| Style consistency | Biome palette JSON only | No fixed pixel grid, mixed circle sizes, no outlines |
| Map | `game_hud.tscn` `Minimap` = opaque `ColorRect` | No fog-of-war, POIs, or Tab overlay |
| Mobile | `project.godot` keyboard/mouse inputs only | No touch actions, no virtual controls, no `?touch=1` |
| Viewport | 1280×720, `canvas_items` + `keep` | Portrait untested; HUD anchored desktop-first |

## Per-category inventory (baseline)

| Category | Implementation | Pixel art? | Notes |
|----------|----------------|------------|-------|
| Player / classes | `player.gd` `draw_circle` + aim line; class select text cards | No | 12 classes, no portraits |
| Enemies | `campaign_enemy.gd` colored circles by rarity | No | Boss = larger circle |
| Bosses | Same as enemies + `telegraph_aoe.gd` circles | No | Telegraph primitive ring |
| Environment | `procedural_arena_renderer.gd` rects/circles per biome | No | 1200×900 procedural blobs |
| Items / loot | `ground_loot_label.gd` arc + text | No | |
| Effects | Projectiles/hitboxes programmatic; floating numbers | No | |
| UI / HUD / menus | Default Godot theme, `ColorRect` panels | No | Dense desktop key hints |
| Fonts | `ThemeDB.fallback_font` everywhere | No | No bitmap font |

### Scale / palette / outline (baseline)

- Player radius 12px vs enemy 14px vs boss 22px — inconsistent silhouette read at 1280×720 zoom.
- Rarity colors on enemies do not match loot/UI gold/magic/rare tones.
- No shared outline or nearest-neighbour policy in `project.godot`.

## Mobile support (baseline)

| Setting | Value |
|---------|--------|
| Viewport | 1280×720 |
| Stretch | `canvas_items`, aspect `keep` |
| Touch input map | None |
| Orientation | No dedicated layout; class grid 4 columns |
| Panels | Fixed pixel offsets; risk of clipping on 390×844 portrait |
| Debug override | None |

## Iteration 2 deliverables (implemented in repo)

- Original pixel PNGs: `build/assets/pixel/` via `build/tools/generate_pixel_art.py`
- Nearest filter: `textures/canvas_textures/default_texture_filter=0`
- Campaign-style map: `ZoneMapRegistry`, corner minimap, **Tab** overlay (`toggle_zone_map`)
- Mobile: `MobileInput` autoload, `MobileTouchHud`, virtual joystick, `?touch=1` on web
- Tests: `test_feature_loop_iter2.gd` (+8 → **335** total)

## Remaining graphics / mobile gaps

- Class-select portraits per class (still text cards)
- Full bitmap UI font; 9-slice panels on all modals
- Animated sprite sheets (walk/attack)
- TileMap collision art for walls (collision still rectangle)
- Safe-area notches / iOS PWA meta
- Acts 4–6 zone art variants