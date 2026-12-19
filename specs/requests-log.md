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