# PoE2 feature backlog (2D clone vs live game)

**Development loop:** Research [pathofexile2.com](https://pathofexile2.com) (+ `internal-api/content.json` when pages are SPA-only) and [poe2wiki.net](https://www.poe2wiki.net) (local mirror: `references/poe2-wiki/` when live wiki is bot-gated) → update this table → implement 2–4 items in `build/` → add headless tests → `./tests/run-tests.sh` → export `docs/` and push `main` when green.

| Feature | Source URL(s) | Clone status | Priority | Iteration | Done (commit) |
|---------|---------------|--------------|----------|-----------|---------------|
| Light + Heavy Stun / poise / stagger | https://www.poe2wiki.net/wiki/Stun | partial → **done iter1** | P1 | 1 | (iter1) |
| Energy Shield recharge delay + rate | https://www.poe2wiki.net/wiki/Energy_Shield | missing → **done iter1** | P1 | 1 | (iter1) |
| Gambling vendor (Finn/Risu/Alva-style) | https://www.poe2wiki.net/wiki/Vendor | missing → **done iter1** | P2 | 1 | (iter1) |
| Shrines (zone buff pickups) | PoE1/PoE2 encounter corpus; ARPG staple | missing → **done iter1** | P2 | 1 | (iter1) |
| Strongboxes (extra loot chests) | Wiki breach/delve adj.; 2D loot spike | missing → **done iter1** | P2 | 1 | (iter1) |
| Waypoints / wells (checkpoint heal) | Act maps on wiki (`act_*.json`) | missing | P2 | 2 | |
| Power / Frenzy / Endurance charges | Passive/skill corpus | missing | P2 | 2 | |
| Guard skills (Raise Shield, bone offering-style) | `block.json`, skill tables | missing | P2 | 2 | |
| Minions / spectres / tame beast | `vendor.json`, spirit | partial (spirit only) | P2 | 2 | |
| Totems | Skill corpus | missing | P3 | 3 | |
| Jewel sockets on passive tree | `passive_skill_tree.json` | missing | P2 | 2 | |
| Hideout + decoration Map Device | `map_device.json` | partial (device UI only) | P3 | 3 | |
| Vendor recipes (gold/chance) | Crafting/vendor pages | missing | P3 | 3 | |
| Rogue exiles | Endgame encounter family | missing | P3 | 3 | |
| Abyss / Beyond / Ultimatum / etc. | Official leagues / news | missing | P3 | 3+ | |
| Acts 4–6 + epilogue zones | `pathofexile2.com` full release campaign | missing (3 acts only) | P1 | 2 | |
| Expedition logbooks (Atlas islands) | `expedition.json` | partial (mechanic stub) | P2 | 2 | |

**Already in clone (do not re-queue):** 12 classes, 24 ascendancies, trials, weapon swap, gems/spirit/uncut, runes/soul cores, flasks/charms, keystones, uniques, crafting currencies/essences/omens/vaal, salvage/disenchant, Atlas/waystones T1–15, tablets, atlas passives, Breach/Ritual/Delirium/Expedition, Citadel/Arbiter + 5 pinnacles, save/load, procedural SFX, GitHub Pages web build.

**Iteration 2 suggestion:** Waypoints/wells + charge stacks + guard-skill stub + passive jewels (pick 3–4).