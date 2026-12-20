# Requests log (append-only)

Format: `YYYY-MM-DD HH:MM AEDT | request summary | status: … | linked: …`

---

2026-12-20 07:03 AEDT | Build 2D Path of Exile 2 ARPG in Godot 4.7.2 on buspc with poe2wiki.net mechanics reference, 5x-revised plan (v1->v6), 3 leveling acts, primary focus on Endgame Mapping (Atlas, Waystones T1-15, Towers/Tablets, Breach/Ritual/Delirium/Expedition/Bosses), and headless automated tests | status: done | linked: plans/2026-12-20-poe2-2d-arpg-plan.md (v6), plans/2026-12-20-poe2-2d-arpg-stage5-review.md, merge slice/poe2-slice5-polish-stage45

2026-12-20 07:04 AEDT | Make frequent, small, atomic checkpoint commits as each useful feature is added and tested | status: done | linked: commits 695e362, 0890002, 2adf128 (+ stage5 closeout) on slice/poe2-slice5-polish-stage45

2026-12-20 07:16 AEDT | Maintain append-only specs/requests-log.md in DevWS2 projects | status: done | linked: specs/requests-log.md

2026-12-20 07:28 AEDT | Slice 1 core engine — combat math, ailments, gems, passives, data packs; headless tests green on branch slice/poe2-slice1-core-engine | status: done | linked: plans/2026-12-20-poe2-2d-arpg-plan.md §12.1

2026-12-20 07:56 AEDT | Slice 2 items + crafting — JSON item/currency packs, ItemInstance/EquipmentManager, flasks/charms, full PoE2 CraftingEngine (Chaos remove+add), LootGenerator/Inventory; 69 headless assertions on main after --no-ff merge | status: done | linked: plans/2026-12-20-poe2-2d-arpg-plan.md §5–6, branch slice/poe2-slice2-items-crafting

2026-12-20 08:12 AEDT | Slice 3 gameplay 3 acts — campaign_acts.json + monsters.json, CampaignManager/ProgressionSystem, procedural zone arenas (3 biomes), player combat controller, enemy packs/boss telegraphs, HUD/modals/class-select main flow; 105 headless assertions after --no-ff merge | status: done | linked: plans/2026-12-20-poe2-2d-arpg-plan.md §7, §9, branch slice/poe2-slice3-gameplay-3acts

2026-12-20 08:16 AEDT | Slice 4 endgame mapping — Waystones T1–15, Atlas graph/fog/tablets, Atlas passives, Map Device portals, Breach/Ritual/Delirium/Expedition mechanics, Citadel→Arbiter pinnacle, Atlas UI + endgame sandbox; 147 headless assertions on main after --no-ff merge | status: done | linked: plans/2026-12-20-poe2-2d-arpg-plan.md §8, branch slice/poe2-slice4-endgame-mapping

2026-12-20 08:22 AEDT | Slice 5 save/load persistence, Stage 4 integration E2E + full build smoke, play.sh + README, Stage 5 final review; 261 headless assertions; merge slice/poe2-slice5-polish-stage45 --no-ff to main | status: done | linked: plans/2026-12-20-poe2-2d-arpg-stage5-review.md, commits 695e362 (save/load), 0890002 (E2E/smoke), 2adf128 (launcher/docs), `./tests/run-tests.sh` TOTAL passed=261 failed=0

2026-12-20 10:10 AEDT | Michael (voice): make poe2-2d-arpg playable in the browser, create GitHub repo, push, deploy to GitHub Pages and provide the link; Phase 2 (missing classes + missing PoE features) queued next | status: in-progress | linked: build/export_presets.cfg, docs/, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-20 10:16 AEDT | Michael (voice) browser + GitHub Pages deploy — web export preset (single-threaded), docs/ build, repo mhaiprojects/poe2-2d-arpg, Pages live; headless WebGL verified (class select UI); Phase 2 (missing classes + PoE features) still queued | status: done | linked: commit 9de8d22, https://github.com/mhaiprojects/poe2-2d-arpg, https://mhaiprojects.github.io/poe2-2d-arpg/, `./tests/run-tests.sh` TOTAL passed=261 failed=0

2026-12-20 10:56 AEDT | Phase 2 complete — 12 classes / 24+ Ascendancies, Ascendancy Trials, weapon swap (X), uncut gems & Spirit, runes/charms/crafting, 5 pinnacle bosses, procedural SFX + mute; web export refreshed to docs/; headless + Playwright smoke (class select 12-up, Act 1 arena centered @ 1280×720, 0 console errors); GitHub Pages updated | status: done | linked: https://mhaiprojects.github.io/poe2-2d-arpg/, `./tests/run-tests.sh` TOTAL passed=303 failed=0

2026-12-20 13:19 AEDT | Michael: 2d poe2 clone status? Make sure there's a development loop that adds and tests new features based on poe2 game site and wiki info | status: done | linked: specs/poe2-feature-backlog.md, Feature Loop Iteration 1 commits 961051a..d25ce3d

2026-12-20 13:29 AEDT | Feature Loop Iteration 1 — researched pathofexile2.com (content.json, fullrelease routes) + poe2wiki (local references/poe2-wiki); added ES recharge, PoE2 stun (light/heavy), gambling vendor + gold, shrines/strongboxes; tests 303→317; pushed Pages | status: done | linked: commits 961051a, ade1c06, 9ededcd, bd51e1b, e13e75b, d25ce3d, `./tests/run-tests.sh` TOTAL passed=317 failed=0, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-20 13:22 AEDT | Michael: Ensure it has quality graphics pixel art and mobile-friendly too with all needed mobile controls. It needs to be a high quality 2d game complete. | status: in-progress | linked: specs/poe2-graphics-mobile-audit.md, build/assets/pixel/, build/scenes/ui/mobile_touch_hud.gd, commit TBD

2026-12-20 13:23 AEDT | Michael: Don't forget a quality map. Like the real game. | status: in-progress | linked: build/src/world/zone_map_registry.gd, build/scenes/ui/zone_map_overlay.gd, toggle_zone_map [Tab], specs/poe2-feature-backlog.md § In-game map, commit TBD

2026-12-20 13:40 AEDT | Feature Loop Iteration 2 — graphics/mobile audit; original pixel PNGs + nearest filter; campaign minimap + Tab overlay with fog/POIs; mobile touch HUD + ?touch=1; tests 317→335; Pages export | status: in-progress | linked: specs/poe2-graphics-mobile-audit.md, `./tests/run-tests.sh` TOTAL passed=335 failed=0, commit TBD

2026-12-20 13:46 AEDT | Iteration 2 commit linkage — b3e9292 audit/backlog, c1a2061 pixel art, 8957fd6 zone map, 0ebe871 mobile HUD, 5bbd955 tests, 63151de docs+requests | status: see items above | linked: https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-20 14:07 AEDT | Feature Loop Iteration 3 — terrain area map + Tab/web shell; 32px class sprites + 48px portraits; mobile expand stretch + touch HUD map-hide; inventory/passives/gems/pause panels + life sync from session sheet; tests 335→351; commits 5ce9179 dc0e245 ec6ae9e fd34ac1 (panels/tests — message truncated by hook) 393e9a1 docs; Playwright local captures did not pass class-select→gameplay (canvas coords); pushed Pages pending | status: partial — art/map UX improved but not “complete”; screenshot automation still stuck at class select | linked: build/src/world/zone_map_drawing.gd, `./tests/run-tests.sh` TOTAL passed=351 failed=0

2026-12-20 14:07 AEDT | Michael (13:22): quality pixel art + mobile complete | status: partial | notes: 32px original sprites/portraits replace 16px blobs; touch HUD overlap reduced; portrait expand stretch — Playwright pillarboxing may persist on some viewports; not final art quality | linked: dc0e245 ec6ae9e

2026-12-20 14:07 AEDT | Michael (13:23): quality map like real PoE2 | status: partial | notes: terrain fog map + legend + POI icons; Tab + web preventDefault; campaign graph secondary tab; wiki sources in specs/poe2-feature-backlog.md | linked: 5ce9179, https://www.poe2wiki.net/wiki/Act_1 , https://pathofexile2.com

2026-12-20 14:45 AEDT | Feature Loop Iteration 4 — web grey gameplay fixed (MultiMesh floor + stretch keep + disable desktop VRAM compression; root cause was Endgame Sandbox map modal + Iter3 expand HUD skew, not missing web GL); class select footer Play/Sandbox at 1280x720; scripts/capture_screens.mjs + `?autostart=` for reliable gameplay shots; map terrain edge outlines; 48px sprites + inventory grid; tests 351→361 (+1 viewport suite); commits f13ca6d fe0ad8b 82b98cd 242cccb 760f5f4 11ef1b8 3f60c6a; pushed Pages | status: partial — web arena renders on Playwright; canvas Pick/Play still flaky (autostart fallback); map still grid-based not full PoE2 organic; enemy circles remain; mobile portrait map toggle weak; art not final | linked: `./tests/run-tests.sh` TOTAL passed=361 + viewport passed=1

2026-12-20 14:45 AEDT | Michael (13:22): quality pixel art and mobile-complete | status: partial | notes: 48px outlined class sprites + bag/equip grid; touch HUD present; portrait letterboxing on web; need animation sheets + richer tiles | linked: 242cccb

2026-12-20 14:45 AEDT | Michael (13:23): quality map like real PoE2 | status: partial | notes: per-cell coastline edges + legend/POI icons; explored patch still rectangular until more exploration; sources in specs/poe2-feature-backlog.md Iteration 4 | linked: 82b98cd, https://www.poe2wiki.net/wiki/Act_1 , https://pathofexile2.com/play

2026-12-20 14:53 AEDT | Feature Loop Iteration 5 — real-click capture + `__POE2_SCREEN` probe (autostart removed); pixel sliver fix + humanoid enemies (was red circle `enemy_melee.png` sprites); seeded organic map corridors + fog edges; portrait expand via ViewportLayout; touch Map uses Button rect; inventory/passive/gem visuals; tests 361→379 (+1 viewport); commits 5288f75 a0f84bb a4753a6 86a1794 29dc7ce c609feb aee98ac + web/spawn fixes + docs | status: partial — portrait still letterboxed in shots; map blocky not PoE2 tile mesh; touch Map coords wrong on expand (use `__POE2_CMD` for web); desktop grey bars remain | linked: `./tests/run-tests.sh` TOTAL passed=379 + viewport passed=1

2026-12-20 14:53 AEDT | Michael (13:22): quality pixel art and mobile-complete | status: partial | notes: 48px humanoids regen; portrait fill on web; touch HUD relayout; animation sheets still missing | linked: a0f84bb, 86a1794

2026-12-20 14:53 AEDT | Michael (13:23): quality map like real PoE2 | status: partial | notes: seeded cross corridors + fog on explored edges; still grid-backed not 1:1 PoE2 tile art | linked: a4753a6, https://www.poe2wiki.net/wiki/Act_1 , https://pathofexile2.com/play2026-12-20 15:53 AEDT | Feature Loop Iteration 6 — animated pixel sheets (12 classes idle/walk/attack), enemy caster/beast, item loot shapes, brick/crack floors; map from walked cells + fog + legend; touch Map normalized cx/cy + Close Map + HUD hide; capture real Tab/tap (no __POE2_CMD); web EXPAND + 64px portraits; tests 379→394; commits b73772d..2410822; pushed Pages | status: partial — portrait web still letterboxed (viewport 1280×2770); map grid-backed not full PoE2 silhouette; sprites improved but still chunky at scale | linked: ./tests/run-tests.sh TOTAL passed=394, /tmp/poe2-iter6-shots/
2026-12-20 15:53 AEDT | Michael (13:22): quality pixel art and mobile-complete | status: partial | notes: AnimatedSprite2D sheets + distinct enemies + item loot; touch Close Map; portrait class cards larger; portrait gameplay strip remains on web | linked: b73772d, 5d9172e
2026-12-20 15:53 AEDT | Michael (13:23): quality map like real PoE2 | status: partial | notes: spawn-only fog map from movement; larger legend/labels; minimap same renderer; not 1:1 PoE2 hand-drawn tiles | linked: 6a14329, https://www.poe2wiki.net/wiki/Act_1
2026-12-20 16:06 AEDT | Michael (15:55): consolidated full feature analysis | status: in-progress | notes: docs/full-feature-analysis.md written as lossless merge of references/poe2-wiki/ (69 pages + manifest), references/poe2-mechanics-digest.md, plans/2026-12-20-poe2-2d-arpg-plan.md, plans/2026-12-20-poe2-2d-arpg-stage5-review.md, specs/poe2-feature-backlog.md, build/data/ (19 files); web export files in docs/ unchanged; local commit only, no push | linked: pending commit

2026-12-20 15:38 AEDT | Michael cancelled Feature Loop Iteration 7 (playability iteration); work never started | status: cancelled | linked: —

2026-12-20 15:54 AEDT | Feature Loop Iteration 8 — MAP OVERHAUL: 2560×1920 organic terrain tiles, camera scroll/pan, touch tap-walk + drag-pan, textured minimap/overlay fog, portrait Close Map fix, sprite/loot fixes; tests 394→413 (+1 viewport); local web /tmp/poe2-iter8-web; shots /tmp/poe2-iter8-shots; no push | status: partial | notes: web portrait canvas still 1280×2770 expand; terrain/map still grid-backed at cell scale; pixel humanoids read chunky in Playwright | linked: commits TBD, ./tests/run-tests.sh TOTAL passed=413 failed=0, viewport passed=1

2026-12-20 16:23 AEDT | Iteration 8 commit linkage — c4cb09a terrain/arena, a986138 touch/pan, 9c37a10 map/sprites/loot, 6ed4d8a tests+capture+log | status: partial | linked: /tmp/poe2-iter8-shots/, /tmp/modir-live/modir-poe2-iter8-report.md

2026-12-21 08:57 AEDT | Michael: complete live graphics & maps; rich pixel art for all game objects; update plan for complete game (graphics & interactions); production loop until production-ready; complete & push | status: in-progress | linked: specs/poe2-live-gap-list-2026-12-21.md (pending), plans/2026-12-21-poe2-complete-game-production-plan.md (pending)

2026-12-21 09:06 AEDT | Production loop Session 1 — live gap list vs Iter6 Pages export; v7 complete-game plan (maps, asset inventory, interactions, acceptance criteria, iterations 9–18); v6 plan revision pointer | status: in-progress | linked: commit 192f63a, plans/2026-12-21-poe2-complete-game-production-plan.md, specs/poe2-live-gap-list-2026-12-21.md, `./tests/run-tests.sh` TOTAL passed=413 failed=0

2026-12-21 09:07 AEDT | Production loop Session 2 — Iteration 9 start (deploy iter8 + web sprites + portrait viewport) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 9

2026-12-21 09:20 AEDT | Production loop Session 2 / Iteration 9 — web AnimatedSprite2D parity (player/enemy); web portrait content_scale_size 720×1280; tests 413→417; export docs/index.pck sha256 a95be629…; pushed main 7ee0d4c; live .pck hash verified; shots /tmp/poe2-prod-shots/s2 + s2-live | status: partial | notes: DEP-01 closed; green/red rectangle sprites gone live; MOB-04 mitigated (portrait probe 720×1558 not 2770); MAP-02/UI-MAP-01/GFX-CLS-01/grid seams and class card flat blocks remain | linked: commits 0e3f4ca 7ee0d4c, `./tests/run-tests.sh` TOTAL passed=417 failed=0, viewport passed=1, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-21 09:30 AEDT | Production loop Session 3 — Iteration 10 start (terrain autotile atlases, seamless floors, per-zone arena sizes, biome walls) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 10

2026-12-21 09:42 AEDT | Production loop Session 3 / Iteration 10 — 16-tile autotile atlases + renderer; seamless floor gen (no per-tile ink borders); biome floor/wall mapping; boss/large zone arena sizes; tests 417→425; export docs/index.pck sha256 26394a42…; pushed main 7090e12; live .pck hash verified (~90s); local shots /tmp/poe2-prod-shots/s3; live Playwright capture timed out (canvas) — hash confirms deploy | status: partial | notes: MAP-02 improved (softer edges) but 32px tile repetition still visible on paths/brick; UI-MAP-01/GFX-CLS-01 etc. unchanged | linked: commits b636390 7090e12, `./tests/run-tests.sh` TOTAL passed=425 failed=0, viewport passed=1, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-21 09:48 AEDT | Production loop Session 4 — Iteration 11 start (zone basemap art, character/enemy polish, class card portraits, desktop touch HUD guard) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 11–12

2026-12-21 09:56 AEDT | Production loop Session 4 / Iteration 11 — 9× zone basemap PNGs + Tab/minimap basemap layer; 128×160 class portraits (cover cards); shaded humanoid player/enemy regen; web desktop touch HUD only on narrow/?touch=1; tests 425→432; export docs/index.pck sha256 e41cc3a0…; pushed main cbcc6ac; live .pck hash verified (~60s); local shots /tmp/poe2-prod-shots/s4 (Playwright #canvas timeout; MCP manual shots) | status: partial | notes: GFX-PLR-01/ENY-01 improved (limbs/weapons) but not full cast/boss uniques; MAP-02 tile grid still visible in gameplay; UI-MAP-01 partial (basemap not full fog sync); HUD orbs/UI chrome open | linked: commits 2e9c815 8dae2f1 cbcc6ac, `./tests/run-tests.sh` TOTAL passed=432 failed=0, viewport passed=1, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-21 10:02 AEDT | Production loop Session 5 — Iteration 12 start (cast/hit/death sheets, campaign boss uniques, 64px terrain cohesion) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 12

2026-12-21 10:05 AEDT | Production loop Session 5 / Iteration 12 — 6-row player sheets (cast/hit/death), unique boss sprites Geonor/Jamanra/Doryani, 64px floor tiles + organic autotile blend, tests 432→439; export docs/index.pck sha256 76ea6952…; pushed main 4429046; live .pck hash verified (~90s); Playwright capture #canvas/WebGL blocked locally | status: partial | notes: GFX-PLR-03 partial (cast/hit/death rows); GFX-ENY-02 partial (campaign bosses); MAP-02 improved (64px + softer palette) but humanoids still chunky; UI orbs open | linked: commits c50458e 4429046, `./tests/run-tests.sh` TOTAL passed=439 failed=0, viewport passed=1, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-21 10:06 AEDT | Production loop Session 6 — Iteration 13 start (currency/gem icons, HUD orbs, skill gem bar, inventory slots, bitmap font) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 13

2026-12-21 10:12 AEDT | Production loop Session 6 / Iteration 13 — 15 currency + 20 gem + 40 inv icons; HUD life/mana orbs + skill gem bar; inventory pixel slots; tests 439→448; export docs/index.pck sha256 6e89130f…; pushed main f73b4d9; live .pck hash verified (~60s); Playwright #canvas timeout (no local/live shots) | status: partial | notes: UI-01/02/04 improved (orbs/gems/slots); GFX-Loot-02 partial; GFX-PLR-01/GFX-ENY-01/GFX-CLS-01/MAP-02 still open | linked: commits 5a71cbc 84a8655 f73b4d9, `./tests/run-tests.sh` TOTAL passed=448 failed=0, viewport passed=1, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-21 10:14 AEDT | Production loop Session 7 — Iteration 14 start (biome props, in-world POIs, zone fade, richer humanoids/portraits, terrain cohesion) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 14

2026-12-21 10:19 AEDT | Production loop Session 7 / Iteration 14 — biome prop library + 48px world POI sprites + zone transition fade; archetype enemy drawers + larger portraits/class cards; softer 64px stone autotile; tests 448→456; export docs/index.pck sha256 e13bce44…; pushed main 384aa2e; live .pck hash verified (~30s); Playwright/MCP #canvas unsupported (no gameplay PNG review) | status: partial | notes: GFX-POI-01/MAP-07 improved; MAP-02 partial (stone brick grid removed); GFX-PLR-01/GFX-ENY-01 still read rectangular at sprite zoom; GFX-CLS-01 improved (larger card art) but not live-shot; UI-MAP-03 open | linked: commits f27a1ca 5d5dd03 384aa2e, `./tests/run-tests.sh` TOTAL passed=456 failed=0, viewport passed=1, https://mhaiprojects.github.io/poe2-2d-arpg/

2026-12-21 10:23 AEDT | Production loop Session 8 — Iteration 15 start (chunky-limb humanoid regen, elemental projectiles, telegraph cone/beam, ailment overlays, bitmap damage numbers, softer terrain noise) | status: in-progress | linked: plans/2026-12-21-poe2-complete-game-production-plan.md § Iteration 15
