# PoE2 2D ARPG — live build gap list (21 Dec 2026)

**Compared against:** GitHub Pages build at `https://mhaiprojects.github.io/poe2-2d-arpg/` (serves `docs/index.pck` sha256 `662b61d0…`, Iteration 6 export ~20 Dec 15:49 AEDT).  
**Local ahead (not live):** `main` @ `79a169b` includes Iteration 8 (terrain scroll, touch nav, textured map cells) — gaps below note **Live** vs **Local iter8** where they differ.  
**Evidence screenshots (live):** `/tmp/poe2-live-before-20261221/`  
**Evidence screenshots (local iter8):** `/tmp/poe2-iter8-shots/` (`/tmp/poe2-iter8-web`)

**Severity:** `critical` = blocks “production ready” / obvious placeholders; `high` = major polish or UX; `medium` = completeness vs PoE2 fidelity; `low` = nice-to-have.

---

## 1. Deployment & regression

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| DEP-01 | Iteration 8 map/terrain/sprites never exported to `docs/` or pushed — players only see Iteration 6 art | critical | `docs/index.pck` hash matches origin, not local export | Live only |
| DEP-02 | No automated live verification that Pages `.pck` matches local web export after each iteration | high | requests-log Iter 6 pushed, Iter 8 `no push` | process |

---

## 2. World maps & zones

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| MAP-01 | Entire campaign arena fits in one viewport — no scrolling world, black margins on desktop | critical | `desktop-1280x720-gameplay.png` (live) | Live |
| MAP-02 | Floor is repeating 32px tile grid with visible seams, not seamless biome tilesets | critical | `desktop-1280x720-gameplay.png` (live); `desktop-1280x720-gameplay.png` (iter8 still shows grid blocks) | Both |
| MAP-03 | Walls are flat grey brick strips / blocks — no cliff faces, ruins, or zone-specific architecture | high | live gameplay + map screenshots | Both |
| MAP-04 | No distinct per-zone layout art (9 zones share procedural blob); missing paths, water features, props density per wiki zones | high | live single-zone arena; `campaign_acts.json` 9 zones | Both |
| MAP-05 | Zone size not “larger than viewport” on live (iter8 improves locally to 2560×1920 + camera, still not live) | critical | live gameplay vs iter8 scrolled shot | Live / partial local |
| MAP-06 | Endgame map instances (T1–15) lack dedicated terrain tilesets and silhouette per map mod | high | plan scope; no map-specific art in `build/assets/pixel/` | Both |
| MAP-07 | Transitions between zones invisible or abstract (no exit portals, zone gates, loading vignettes) | medium | POI squares only on map | Both |
| MAP-08 | Campaign world map (graph) is abstract nodes — not illustrated atlas/campaign cartography | medium | `desktop-1280x720-map.png` Campaign tab | Both |

---

## 3. Minimap & area map (Tab)

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| UI-MAP-01 | Area map is exploration grid cells, not hand-drawn / terrain-matching zone silhouette like PoE2 | critical | `desktop-1280x720-map.png` (live); iter8 map still rectangular explored patch on grid | Both |
| UI-MAP-02 | POIs shown as flat coloured squares with tiny labels — not icon sprites at map scale | high | live + iter8 `-map.png` | Both |
| UI-MAP-03 | Fog of war is hard cell fill (live) / soft cell fog (iter8) — not continuous terrain reveal | high | map screenshots | Both |
| UI-MAP-04 | Minimap duplicates grid aesthetic; cluttered overlapping text (“Waypoint”, “Exit”) | high | gameplay shots top-right | Both |
| UI-MAP-05 | Atlas / endgame map UI not visually paired with campaign map quality | medium | backlog | Both |

---

## 4. Characters & enemies (gameplay sprites)

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| GFX-PLR-01 | Player is flat green rectangle with outline (not humanoid pixel art) | critical | `desktop-1280x720-gameplay.png`, `mobile-port-390x844-gameplay.png` (live) | Live |
| GFX-PLR-02 | Local iter8 uses chunky 48px procedural humanoids — readable but not “rich pixel art” or animated on web | high | iter8 gameplay; `player.gd` web `Sprite2D` static fallback | Local |
| GFX-PLR-03 | Missing animation states: cast, hit, death; walk/attack sheets exist but web may not play | high | asset `*_sheet.png`; code web branch | Local |
| GFX-ENY-01 | Enemies are flat red rectangles (live) or small red humanoids (iter8) — no biome-specific monsters | critical / high | live gameplay | Live / Local |
| GFX-ENY-02 | Campaign bosses (`count_geonor`, `jamanra`, `doryani`) reuse generic `enemy_boss` — no unique silhouettes | high | `monsters.json` vs single `enemy_boss.png` | Both |
| GFX-ENY-03 | Pinnacle bosses (5) have no dedicated sprites | high | `pinnacle_bosses.json` | Both |
| GFX-ENY-04 | Rarity visual distinction (magic/rare) weak at gameplay zoom | medium | live coloured squares | Both |

---

## 5. Class select & portraits

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| GFX-CLS-01 | Class cards: stick-figure + large flat colour rectangle — no portrait illustrations | critical | `desktop-1280x720-class-select.png` (live) | Live |
| GFX-CLS-02 | 64px portraits exist in repo but live build predates them; cards lack ornate frames / ascendancy preview art | high | live class select vs `build/assets/pixel/portrait_*.png` | Live gap |
| GFX-CLS-03 | Right panel “Select a class” — no lore art, stat visuals, or equipment preview | medium | class select screenshot | Both |

---

## 6. Loot, items, props

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| GFX-Loot-01 | Ground loot = tiny flat cyan/yellow/green/orange squares | critical | live gameplay | Live |
| GFX-Loot-02 | Only 5 loot icon types in assets (`loot_weapon/armor/ring/flask/drop`) — not per `base_items.json` base types | high | `build/assets/pixel/loot_*.png` | Both |
| GFX-Loot-03 | No currency stack art, gem icons, flask types, unique item art on ground or in UI | high | inventory/gems shots | Both |
| GFX-Prop-01 | Props limited to `prop_rock`, `prop_bush` — no trees, fences, carts, cemetery pieces, desert rocks, vaal statues | high | asset inventory | Both |
| GFX-POI-01 | Waypoints/shrines/strongboxes/vendors not visible as world sprites at gameplay scale (map icons only) | high | gameplay shots | Both |

---

## 7. UI / HUD / panels

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| UI-01 | Life/mana shown as text only — no orb sprites, es overlay, or PoE-style flasks bar art | high | gameplay HUD | Both |
| UI-02 | Inventory panel: empty grid squares, no item icons, no paper doll silhouette | high | `desktop-1280x720-inventory.png` (live) | Live |
| UI-03 | Passives / gems / crafting panels lack decorative pixel frames and iconography | medium | `-passives.png`, `-gems.png` (live captures) | Both |
| UI-04 | Skill bar uses text labels — no gem socket art, support links, cooldown overlays | high | gameplay HUD | Both |
| UI-05 | No bitmap UI font; default theme typography | medium | all screenshots | Both |
| UI-06 | `ui_pixel_border.png` / `ui_panel_corner.png` exist but panels still mostly flat `ColorRect` | medium | assets vs inventory shot | Both |

---

## 8. Effects & combat feedback

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| FX-01 | Skill projectiles / hits mostly programmatic — no pixel VFX library per element | high | audit history | Both |
| FX-02 | Single `effect_telegraph_ring.png` — boss mechanics need varied telegraphs | medium | assets | Both |
| FX-03 | Ailment overlays (ignite, chill, poison) not visible on sprites | medium | — | Both |
| FX-04 | Damage numbers lack pixel font / crit styling | low | — | Both |

---

## 9. Mobile & web layout

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| MOB-01 | Portrait: gameplay in thin horizontal strip, ~70% black letterboxing | critical | `mobile-port-390x844-gameplay.png` (live) | Live |
| MOB-02 | HUD and menu text illegibly small on portrait | high | same | Live |
| MOB-03 | Touch HUD present but map toggle coords were historically wrong; iter8 claims Close Map fix — not on live | high | live portrait map shots | Live / fixed local |
| MOB-04 | Web internal viewport height 1280×2770 on portrait expand — canvas sizing bug | high | iter8 report | Local |
| MOB-05 | Tablet/desktop not using safe-area / notches meta for PWA | low | audit | Both |

---

## 10. Interactions (functional gaps vs complete game)

| ID | Gap | Severity | Evidence | Live / Local |
|----|-----|----------|----------|--------------|
| INT-01 | Click-to-move / tap-to-walk not on live; iter8 adds `TouchWorldNav` locally | high | live keyboard-only hints | Live |
| INT-02 | Camera pan/zoom — iter8 adds drag-pan; live fixed arena | high | live scrolled shot shows no scroll | Live |
| INT-03 | Loot filter visuals / label styling minimal | medium | tiny squares | Both |
| INT-04 | Zone transition UX (loading, waypoints travel) not surfaced graphically | medium | — | Both |

---

## 11. Summary counts (live build)

| Category | Critical | High | Medium | Low |
|----------|----------|------|--------|-----|
| Deployment | 1 | 1 | 0 | 0 |
| World maps | 2 | 4 | 2 | 0 |
| Area/minimap | 1 | 3 | 1 | 0 |
| Sprites | 2 | 5 | 1 | 0 |
| Class select | 1 | 1 | 1 | 0 |
| Loot/items | 1 | 3 | 0 | 0 |
| UI | 0 | 4 | 2 | 0 |
| Mobile | 1 | 3 | 0 | 1 |
| **Total (unique)** | **9** | **24** | **7** | **1** |

**Top blockers for “graphics complete on live”:** DEP-01, MAP-01/02/05, GFX-PLR-01, GFX-ENY-01, GFX-CLS-01, GFX-Loot-01, UI-MAP-01, MOB-01.

**Next engineering action:** Iteration 9 — export push + deploy verification, then close MAP/GFX/MOB criticals per `plans/2026-12-21-poe2-complete-game-production-plan.md`.