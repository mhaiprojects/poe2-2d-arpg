---
title: 2D Path of Exile 2 ARPG — Architecture & Implementation Plan
status: draft
date: 2026-12-20
msf: MSF-153
stage: 2
version: v6
engine: Godot 4.7.2
---

## Revision log (presentation superseded)

| Date | Change |
|------|--------|
| 2026-12-21 | **v7 production plan** — complete-game graphics, maps, interactions, acceptance criteria, iterations 9–18: `plans/2026-12-21-poe2-complete-game-production-plan.md`. Combat/economy sections in **this** v6 document remain authoritative for implementation. |

# 2D Path of Exile 2 ARPG — Godot 4.7.2 Plan (v6)

This document is the executable architecture for **poe2-2d-arpg**: a top-down 2D action RPG that implements Path of Exile 2 combat, economy, campaign, and endgame mapping mechanics in a deterministic simulation layer, with procedural vector visuals and zero paid external assets. Mechanics are grounded in `references/poe2-mechanics-digest.md` and the offline `references/poe2-wiki/` corpus (73 pages, `manifest.json`).

---

## 1. Vision, Scope & Design Pillars

### 1.1 Vision

Deliver a **playable vertical slice** that feels like PoE2 in 2D: dense loot, readable combat, spirit-managed buffs, full crafting bench fidelity (including PoE2 Chaos Orb remove-one/add-one), a **three-act leveling campaign** (Level 1 → 45–50), and an **endgame-first mapping loop** (Waystones T1–15, Atlas node graph, five map mechanics, Citadel → Arbiter pinnacle progression).

### 1.2 Scope boundaries

| In scope | Out of scope (post-MVP) |
|----------|-------------------------|
| 3 starter classes + Ascendancy pick after Act 2 | Acts 4–6 full zones |
| 9 campaign zones (3 per act) | Trade / multiplayer |
| Deterministic combat engine (hits, DoT, ailments) | Voice acting, licensed art |
| Gems: active + support + spirit persistent | Full 26+ ascendancies |
| Equipment through uniques, runes, flasks, charms | Trial of Sekhemas full sim |
| Full crafting bench + essences + omens | Live wiki patch chasing |
| Atlas procedural graph, Map Device, tablets | Real-money shop |
| Breach, Ritual, Delirium, Expedition, map bosses | Expedition logbook islands |

### 1.3 Design pillars

1. **Wiki-faithful math** — Conversion scales on final type only; armour `DR = A/(A+10×D)`; PoE2 Chaos on rares removes then adds one mod. Every combat and crafting formula in this plan links back to a named wiki JSON file in `references/poe2-wiki/manifest.json` so implementation reviews can diff behavior against offline extracts without network calls during CI.
2. **Endgame is the product** — Campaign exists to teach systems and hand off cleanly to the Map Device (Epilogue transition).
3. **Determinism for tests** — Fixed RNG seeds for hit entropy, loot, and map generation; headless `godot --headless` regression suite.
4. **Procedural 2D identity** — `CanvasItem._draw()`, palettes, and simple shaders only; no external sprite packs.
5. **Data-driven** — All affixes, gems, monsters, atlas templates under `build/data/` as JSON validated at load.

---

## 2. Deterministic PoE2 Combat & Damage Engine

### 2.1 Module layout (`build/src/combat/`)

| File | Responsibility |
|------|----------------|
| `damage_types.gd` | Enum: PHYSICAL, FIRE, COLD, LIGHTNING, CHAOS |
| `damage_packet.gd` | Per-type base + added flat arrays |
| `conversion_resolver.gd` | Inherent → regular/gain conversion graph |
| `modifier_buckets.gd` | Increased (additive), More (multiplicative per source) |
| `hit_resolver.gd` | Full pipeline orchestration |
| `dot_resolver.gd` | Ignite/bleed/poison ticks (no conversion on DoT) |
| `defence_resolver.gd` | Armour, resists+pen, ES, block, evasion entropy |
| `ailment_processor.gd` | Threshold ailments vs static chance poison/bleed |
| `stun_meter.gd` | Heavy stun buildup vs poise |
| `combat_rng.gd` | Seeded entropy for evasion; crit rolls |

### 2.2 Hit damage pipeline (order)

Reference: `damage.json`, `damage_conversion.json`.

1. **Assemble base + added flat** per damage type on the skill hit instance.
2. **Conversion (hits only):**
   - Apply **inherent** regular conversion from skill gem first.
   - Apply remaining **regular** and **gain** conversions on leftover pools (PoE2: no fixed type order; implementation uses deterministic tie-break: PHYSICAL → FIRE → COLD → LIGHTNING → CHAOS index when multiple sources compete).
   - **Rule:** Converted damage receives modifiers for its **new** type only.
3. **Increased / Reduced** (additive bucket per type):  
   `mult_inc = 1 + Σ(increased) − Σ(reduced)` (floor at 0.01 for simulation safety).
4. **More / Less** (multiplicative buckets):  
   `mult_more = Π(1 + more_i) × Π(1 − less_j)`.
5. **Apply per-type:** `D_type = (base+added)_type × mult_inc_type × mult_more_type`.
6. **Critical strike** (`critical_hit.json`): If hit not evaded, roll crit chance (lucky/unlucky supported); on crit multiply by `(1 + crit_damage_bonus/100)` default bonus 100% → ×2.
7. **Accuracy vs evasion** (`accuracy.json`, `evasion.json`):  
   `uncapped_hit = (Acc × 1.25 × 100) / (Acc + Eva × 0.3)`  
   Clamp hit chance to **[5%, 100%]**; evade cap **95%**. Use **entropy** counter: after N consecutive evades, force next hit (document seed in `combat_rng.gd`).
8. **Armour** (physical default, extensible):  
   `DR = A / (A + 10 × D_raw_phys)`; cap total physical DR **90%**.
9. **Resistances + penetration:**  
   `R_eff = clamp(R − pen, −200%, 90%)` (hard cap max res 90%);  
   `D_final = D × (100 − R_eff) / 100`.
10. **Energy shield** absorbs before life (`energy_shield.json` recharge rules simplified for MVP).
11. **Block** — passive shield block up to **50%** cap; blocked hits skip ailment stun buildup on player (`block.json`).
12. **Dodge roll** — not part of hit resolver; separate i-frame window **529/1000** of roll duration, 4.6m displacement (`dodge_roll.json`).

### 2.3 Damage over time

- DoT **does not** run conversion pipeline (`damage_conversion.json`).
- **Ignite** — based on fire hit magnitude vs ailment threshold (`ignite.json`).
- **Bleed / Poison** — static chance rolls, not threshold (`ailment.json`, `bleeding.json`, `poison.json`).
- **Bleed magnitude** uses **pre-mitigation** hit damage for physical portion (`armour.json`).

### 2.4 Ailments

| Ailment | Application rule |
|---------|------------------|
| Ignite | Fire hit vs threshold (~50% max life players) |
| Chill | Always if above minimum; magnitude scales |
| Freeze | Cold threshold + poise (monsters) |
| Shock | Lightning; increases damage taken |
| Electrocute | Lightning immobilize vs poise |
| Bleed | Physical DoT, chance-based |
| Poison | Chaos DoT, chance-based |

**Avoid ailments:** multiplicative stack; **100% avoid** blocks.

### 2.5 Heavy stun

`stun.json` — buildup meter on hits taken; dodge roll grants stun resistance only (not full invuln); active block/parry can prevent buildup.

### 2.6 Implementation pseudocode (`hit_resolver.gd`)

The hit resolver is a pure function for testability:

```gdscript
func resolve_hit(ctx: HitContext, seed: int) -> HitResult:
    var pkt := DamagePacket.from_skill(ctx)
    pkt = ConversionResolver.apply(pkt, ctx.conversion_sources)
    pkt = ModifierBuckets.apply_increased(pkt, ctx.attacker_stats)
    pkt = ModifierBuckets.apply_more(pkt, ctx.attacker_stats)
    var total := pkt.sum()
    if not DefenceResolver.roll_hit(ctx.accuracy, ctx.evasion, seed):
        return HitResult.miss()
    var crit := DefenceResolver.roll_crit(ctx.crit_chance, ctx.crit_multi, seed)
    total = crit.apply_to(total)
  # per-type loop
    for type in DamageTypes.ELEMENTS_AND_PHYS:
        var d := pkt.get(type)
        d = DefenceResolver.armour_mitigate(d, type, ctx.armour, ctx.armour_extensions)
        d = DefenceResolver.resist(d, type, ctx.resists, ctx.penetration)
        pkt.set(type, d)
    ctx.es_pool.absorb(pkt)
    ctx.life_pool.apply(pkt)
    AilmentProcessor.apply_from_hit(pkt, ctx, seed)
    StunMeter.add_from_hit(pkt.physical, ctx)
    return HitResult.from_packet(pkt)
```

`HitContext` carries references to defender pools but does not mutate attacker state except consumed flask charges (handled outside).

### 2.7 Projectile accuracy distance falloff

Ranged skills apply multiplicative accuracy penalty for distance between 2m and 9m up to **90%** less accuracy (`evasion.json`). In 2D, convert tile distance `dist_px` to metres via `METRES_PER_TILE = 0.25` (16px tile → 4m across screen width feels ARPG-readable).

### 2.8 Combat event bus

`CombatBus` emits typed signals: `hit_resolved`, `ailment_applied`, `stun_threshold`, `enemy_killed`. Loot and flask charge handlers subscribe without coupling `HitResolver` to UI.

### 2.9 Normative math & edge-case policy (Revision 1 audit)

This subsection is **authoritative** for `TestMath` golden vectors.

#### 2.9.1 Conversion graph & >100% normalization

For each damage type `t`, collect **regular** conversion edges `(t → u, percent p)` and **gain** edges `(t → u, percent p_gain)` where regular removes from source and gain does not.

Processing per type `t` after assembling base+added:

1. Apply inherent **regular** conversions first (skill gem order).
2. Let `pool_t` be remaining damage of type `t`.
3. Sum `sum_reg = Σ p_regular` for edges from `t`. If `sum_reg > 100`, **normalize** each `p_regular := p_regular / sum_reg × 100` before applying (prevents negative pools from over-conversion bugs).
4. Move `pool_t × p/100` to targets; subtract from `pool_t`.
5. Apply **gain** conversions on pre-removal `pool_t` snapshot (gain never reduces source).
6. Repeat for all types in deterministic order: PHYSICAL, FIRE, COLD, LIGHTNING, CHAOS.

**DoT path:** skip entire §2.9.1; poison/bleed/ignite use post-tag damage types without re-conversion.

#### 2.9.2 Increased / reduced floor

`mult_inc = max(0.01, 1 + inc − red)` per type to avoid zero/negative damage from extreme debuffs while still allowing near-zero damage.

#### 2.9.3 More/less stacking

Each distinct `more` source multiplies: `Π(1 + m_i)`. Each `less` multiplies: `Π(1 − l_j)`. Order commutative; document that simultaneous `more` and `less` are not converted to additive equivalents.

#### 2.9.4 Critical hits

Crit chance `C` clamped to **[0, 100]** for rolls (lucky/unlucky double-roll deferred to Slice 3). Non-crit multiplier = 1. Crit multiplier `M = 1 + B/100` where `B` is total **Crit Damage Bonus** (default base bonus 100 → M=2). **Evaded hits cannot crit** (`critical_hit.json`).

#### 2.9.5 Accuracy / evasion

If `Accuracy ≤ 0` and `Evasion > 0`, uncapped hit = 0 → clamp to **5%** minimum hit chance. If both zero, hit chance = **100%** (training dummies).  
`Entropic evasion`: maintain integer `evade_counter` per attacker–defender pair; on roll evade, increment; when `counter >= ceil(1 / hit_chance)` reset counter and force hit (deterministic seed advances per roll).

#### 2.9.6 Armour division by zero

If `D_raw_phys <= 0`, armour DR = **0** (no mitigation). Else `DR = A / (A + 10 × D_raw)`. Sum DR from armour with other sources, cap **total physical damage reduction at 90%**.

#### 2.9.7 Resistances & penetration

Effective resistance: `R_eff = clamp(R − pen, −200, max_res_cap)` where `max_res_cap` defaults **90%** (`resistance.json`). Damage: `D_out = D_in × (100 − R_eff) / 100`. **Negative R increases damage** (e.g. −50% → ×1.5). Chaos bypasses Armour by default unless stats say otherwise.

#### 2.9.8 Energy shield

ES absorbs before life; if hit with chaos-bypass flag, ES not skipped unless mod says chaos bypasses ES. Recharge starts after delay without damage (`energy_shield.json` simplified).

#### 2.9.9 Ailment thresholds

Player threshold `T = max(1, floor(max_life × 0.5))` unless modified.  
**Ignite/shock/freeze/chill:** compare **pre-mitigation** hit of relevant type to `T` (ignite: fire portion only).  
**Chill:** always applies if above minimum chill threshold; magnitude = `min(chill_cap, base_chill × T / hit_cold)` (scale coeffs in `chill.json` data).  
**Poison/bleed:** use rolled chance `Pc` in [0,1]; 100% avoid ailments multiplies survival chance.

#### 2.9.10 Heavy stun

Stun buildup per hit: `Δ = damage_physical × stun_buildup_mult / poise` (poise ≥ 1). Dodge roll: `stun_resistance` reduces Δ; i-frames skip buildup entirely on player.

#### 2.9.11 Waystone mod scaling (combat application)

Map mods apply **Increased** style to monsters: e.g. `monster_life_+%` applies as `life *= (1 + mod/100)` stacked additively with other increased on same stat before clamping life to `>= 1`.

---

## 3. Skill, Support & Spirit Gem System

### 3.1 Data model (`build/data/gems/`)

- `skill_gems.json` — id, name, tags, base mana, attack/cast speed, inherent conversions, default socket count (2), max 5 after jewellers.
- `support_gems.json` — id, category (unique per skill), spirit_reserve, stat deltas.
- `spirit_gems.json` — persistent buffs / minion bases reserving spirit.

### 3.2 Rules (`gem.json`, `spirit.json`)

- Up to **9** active skills bound; hotkeys LMB/RMB/Q/W/E/R + flask.
- **One support per category** per skill.
- **One copy per rank** of spirit-reserving supports **globally** across skills.
- **Spirit pool:** base 0; campaign quests **+30/+30/+40** permanent; gear/ascendancy add more.
- Item-granted persistent effects **do not** reserve spirit.

### 3.3 Jeweller's Orbs

Lesser → set **3** sockets; Greater/Perfect progression to **5** sockets (`jewellers_orb.json`). Corruption may alter sockets/level (`gem.json`).

### 3.4 Uncut gems

`uncut_skill_gem.json` — drop ilvl → rolled gem level table on **Gemcutting** UI.

### 3.5 Runtime (`build/src/gems/gem_host.gd`)

Skill instance = active gem + support list + computed tags + mana cost × support multipliers. Attack/cast speed applied in animation / cooldown timers.

### 3.6 Support categories (MVP seed list)

`build/data/gems/support_gems.json` includes categories: `damage`, `aoe`, `projectile`, `melee`, `duration`, `cooldown`, `mana`, `spirit`, `ailment`, `conversion`, `minion`, `trigger`. A skill cannot equip two supports sharing a category. Spirit supports (e.g. **Persistent Blade**, **Raging Companion**) set `spirit_reserve` and register with `SpiritManager`.

### 3.7 Gemcutting flow

On **Uncut Skill Gem** pickup: player opens Gemcutting modal (does not pause combat in campaign hubs only). Roll uses `ilvl` → `uncut_skill_gem.json` tier table → specific `skill_gem_id`. Quality from currency etcher applies only after cut.

### 3.8 Spirit manager (`build/src/gems/spirit_manager.gd`)

Tracks `spirit_max`, `spirit_reserved`, set of `support_gem_id@rank` reserved globally. On equip change, validate uniqueness; on overflow, reject equip with UI error. Persistent buffs from **Spirit Gems** tick outside combat for UI indicators.

---

## 4. Character Classes, Attributes, Passive Tree & Ascendancy

### 4.1 Starter classes (MVP)

| Class | Primary attr | Starting profile |
|-------|--------------|------------------|
| Warrior | Strength | Melee, armour, high life |
| Ranger | Dexterity | Bows, evasion, accuracy |
| Witch | Intelligence | Spells, ES, mana |

`attribute.json`: STR +2 life/pt, DEX +6 accuracy/pt, INT +2 mana/pt.

### 4.2 Passive tree (compact 45+ nodes)

File: `build/data/passives/tree_main.json` — graph of `nodes[]` with edges, types: `travel`, `notable`, `keystone`. MVP tree is **inspired by** `passive_skill_tree.json` but shrunk for 2D scope: 3 spokes per class, shared wheel, 6 notables, 3 keystones.

### 4.3 Ascendancy

Unlocked **after Act 2** (`ascendancy_class.json`): pick 1 of 3 per class (MVP: 9 total mini-trees, 8 points max). Separate graph `build/data/passives/tree_ascendancy_<id>.json`.

### 4.4 Refund rules

Travel attribute nodes refund at half gold vs other passives (wiki parity note in UI tooltip).

### 4.5 MVP ascendancy choices (9)

| Class | Option A | Option B | Option C |
|-------|----------|----------|----------|
| Warrior | Titan (life/armour) | Warbringer (phys) | Smith of Kitava (fire) |
| Ranger | Deadeye (proj) | Pathfinder (ailments) | Amazon (spear/evasion) |
| Witch | Infernalist (fire) | Blood Mage (life) | Stormweaver (lightning) |

Each ascendancy JSON defines 8 nodes in a short DAG; 2 points granted per Act 2 trial tier simulation (4 tiers × 2 = 8).

### 4.6 Passive allocation API

`PassiveTreeService.allocate(node_id)` checks adjacency, refunds, and applies `stats` deltas to `CharacterSheet`. Keystones set boolean flags consumed by combat (e.g. `acrobatics_no_block`).

---

## 5. Equipment, Affixes, Flasks, Charms, Runes & Uniques

### 5.1 Slots

Weapon(s), helmet, body, gloves, boots, belt, amulet, ring ×2, flask ×2, charm slots (`flask.json`, `charm.json`).

### 5.2 Rarity (`rarity.json`)

Normal → Magic (1 prefix + 1 suffix) → Rare (3P+3S) → Unique. Corrupted flag blocks most crafting (`crafting.json`).

### 5.3 Affix rolling

`build/data/items/affix_tables.json` — tiers by `ilvl_min`, weights, `tags_required`. Rolling uses item ilvl and content addressable seeds.

### 5.4 Base items

`build/data/items/base_items.json` — weapon classes, armour defense bases, implicit fields.

### 5.5 Uniques (10+ build-defining)

`build/data/items/uniques.json` — fixed mods, special mechanics (e.g. “Chaos damage does not bypass ES”, “Shock chains”). Examples: **Geonor's Fury** (bleed explode), **Jamanra's Coil** (lightning conversion aura), **Doryani's Prototype** (resist penalty tradeoff), **Breach Ring** analogue, **Sacred Wisps** (spirit refund), etc.

### 5.6 Quality & socketables

- Quality currencies: scrap/whetstone/etcher (`quality.json`).
- **Rune sockets** on gear via Artificer's Orb; rune tiers Lesser/Greater/Perfect (`rune.json`, `soul_core.json`).

### 5.7 Flasks

Life/mana flasks, charges on kill, instant/recovery hybrid simplified from `flask.json`.

### 5.8 Item instance schema (runtime)

`ItemInstance` (serialized inside save as `inventory[]` / `equipment{}` entries):

```json
{
  "instance_id": "uuid",
  "base_id": "iron_ring",
  "ilvl": 42,
  "rarity": "rare",
  "quality": 0,
  "corrupted": false,
  "mirrored": false,
  "identified": true,
  "mods": [{ "affix_id": "t1_life", "tier": 1, "values": { "max_life": 54 } }],
  "implicits": [],
  "sockets": { "rune": [null, null] },
  "waystone": { "map_tier": 0 }
}
```

`waystone` sub-object present only when `base_id` references a waystone base from `items/base_items.json` tag `waystone`.
- Rolling order: base implicits → rarity → affix count → weighted pick per slot.

### 5.9 Charms

Secondary cooldown buttons (e.g. physical reduction charm, thaw charm) with charges and shared charm cooldown category in `charm.json`. MVP: 2 charm slots unlocked Act 2.

### 5.10 Loot filter (dev)

Simple rarity color outlines on ground labels (no external filter language): white / blue / yellow / orange / purple for unique.

---

## 6. Full PoE2 Crafting Bench & Economy

### 6.1 Bench state machine (`build/src/crafting/crafting_bench.gd`)

States: `normal`, `magic`, `rare`, `corrupted`. Transitions:

| Currency | Effect |
|----------|--------|
| Transmutation | normal → magic, 1 mod |
| Augmentation | magic +1 mod |
| Regal | magic → rare +1 |
| Exalted | rare +1 mod if room |
| Alchemy | normal → rare full roll |
| **Chaos** | **Remove 1 random explicit, add 1 new** (`chaos_orb.json`) |
| Vaal | corrupt outcomes table (`vaal_orb.json`) |
| Artificer's | +equipment socket |

### 6.2 Essences & omens

`essence.json` — guaranteed mod type on roll. `omen.json` — conditional crafting modifiers (consume omen on use).

### 6.3 Salvage & disenchant

`salvage_bench.json` (Act 1 unlock) — gear → scraps/shards. Vendor disenchant → shards (`vendor.json`).

### 6.4 Currency defs

`build/data/crafting/currencies.json` — stackable ids matching wiki names.

### 6.5 Vaal corruption outcomes (MVP table)

Weighted roll on `Vaal Orb` (`vaal_orb.json`):

| Outcome | Weight | Notes |
|---------|--------|-------|
| No change | 40 | — |
| Bricked (destroy mods) | 10 | rare only |
| +1 quality | 15 | gear/gems |
| White sockets | 5 | gear |
| Corrupted implicit | 10 | unique flavor |
| All mods reroll values | 20 | keeps mods |

Corrupted sets `corrupted: true`; bench blocks future orb uses except socketables in rune slots.

### 6.6 Crafting UI

`scenes/ui/crafting_bench.tscn` mirrors inventory selection + currency grid. Each operation pushes undo snapshot (single-level undo for MVP). Omens appear as toggle chips consumed on next craft.

---

## 7. Three-Act Leveling Campaign

### 7.1 Zone graph

| Act | Zone 1 | Zone 2 | Zone 3 (boss) |
|-----|--------|--------|----------------|
| 1 Ogham | Clearfell approaches | Cemetery / Grelwood | **Count Geonor** |
| 2 Vastiri | Shifting sands | Dreadnought exterior | **Jamanra** |
| 3 Utzaal | Jungle ruins | Vaal flooded streets | **Doryani** |

9 playable zones + 3 hub towns (encampment scenes). Sources: `act_1.json`, `act_2.json`, `act_3.json`.

### 7.2 Progression

- **XP curve:** Level 1 at start → **45–50** entering Epilogue (table in §8 pacing, v1 placeholder linear-exp).
- **Quest milestones:** unlock salvage (A1), spirit quests (+30/+30/+40), ascendancy trial (A2 end), Map Device prefetch (A3).
- **Resistance penalty:** −10% elemental res per act after Act 1 (−20% Act 3, −30% before endgame tune) per `act.json`.

### 7.3 Epilogue handoff

Completing Doryani opens **Map Device** scene (`map_device.json`) — tutorial waystone T1 granted.

### 7.4 Zone scene contract

Each zone scene implements `ZoneAPI`:

- `get_zone_id()`, `get_area_level()`, `get_spawn_tables()`, `on_quest_flag(flag)`.
- Exit portals to next zone require `QuestDirector` flags (e.g. `cemetery_key_obtained`).

### 7.5 Monster spawning

`build/data/monsters/spawn_tables.json` maps zone → `{ monster_id, weight, pack_size }`. Area level scales monster stats via `monster_level_curve.json`.

### 7.6 Boss encounters

Boss scenes subclass `BossArena2D`: phase transitions at life thresholds, telegraphed `_draw()` AOEs, guaranteed quest loot pinata.

---

## 8. PRIMARY FOCUS — Endgame Mapping & Atlas of Worlds

### 8.1 Atlas graph generation

`build/src/endgame/atlas_generator.gd` — seeded procedural graph:

- **Nodes:** biome, tier hint, completion state, fog-of-war, mechanic icon, boss flag, citadel flag.
- **Edges:** 4-connectivity, guarantee connected component from hideout.
- **Citadels:** Iron (Geonor), Copper (Jamanra), Stone (Doryani) (`citadel.json`).

### 8.2 Map Device UI

`build/scenes/ui/map_device.tscn` — 2×2 waystone slot, tablet tower slots, **Traverse** opens **6 portals** at 0–1 explicit waystone mods (`map_device.json` table).

| Explicit mods | Portals | Respawns | Max tablets |
|---------------|---------|----------|-------------|
| 0–1 | 6 | 5 | 1 |
| 2 | 5 | 4 | 1 |
| 3 | 4 | 3 | 2 |
| 4 | 3 | 2 | 2 |
| 5 | 2 | 1 | 2 |
| 6+ | 1 | 0 | 3 |

### 8.3 Waystones T1–15 (MVP cap)

`waystone.json` — craftable magic/rare, 6 affix cap, area level = `f(tier)`. Corruption 25% ±1 tier. **Reforge:** 3 same tier+rarity → +1 tier.

Map mods (`build/data/endgame/waystone_mods.json`) scale pack size, rarity, waystone drop, monster damage/life/resists.

### 8.4 Towers & Precursor Tablets

Complete **Lost Tower** on atlas node → socket **Precursor Tablet**; irradiates surrounding nodes in **radius 2** (hex) injecting mechanic mods (`precursor_tablet.json`). Tablet uses consumed per placement; duplicate types stack intensity.

### 8.5 Atlas Passive Tree

`build/data/endgame/atlas_passive_tree.json` — points from tier completions & mechanic milestones; subtrees for Breach/Ritual/Delirium/Expedition/Bosses; **no respec**.

### 8.6 Five map mechanics (in-map scenes)

**a) Breach** (`breach.json`) — expanding ring; kills extend timer; splinters + breach ring drops.

**b) Ritual** (`ritual.json`) — 3 altars/zone; tribute shop; deferred rewards.

**c) Delirium** (`delirium.json`) — mirror fog; reward tiles; distilled emotions / simulacrum splinters.

**d) Expedition** (`expedition.json`) — detonator chain on remnants; logbook deferred.

**e) Map bosses & pinnacle** — bosses drop higher-tier waystones; 3 crisis fragments → **Arbiter of Ash** (`crisis_fragment.json`, `pinnacle_encounter.json`).

### 8.7 Map instance coordinator (`map_run_coordinator.gd`)

State machine: `LOBBY` → `PORTALS_OPEN` → `INSIDE_MAP` → `SUCCESS` | `FAILED`. Tracks remaining portals, respawn counter, active tablets, injected mechanics from waystone + tablet combo.

### 8.8 Breach FSM

States: `DORMANT` → `EXPANDING` → `COLLAPSING` → `CLOSED`. Timer `t_breach` increases on player kills inside ring; ring radius `r = r0 + v*t`. Drops: splinters, rare breach ring roll at `CLOSED` if timer maxed.

### 8.9 Ritual FSM

Per altar: `INACTIVE` → `ACTIVE_WAVES` (n waves) → `TRIBUTE_PENDING`. Player spends tribute in modal; deferred item storage in `ritual_stash.json` session object. Darkness vignette `_draw()` until all active rituals cleared.

### 8.10 Delirium FSM

`MIRROR_IDLE` → player crosses → `FOG_ACTIVE` with depth `d` rising over time; monsters scale `scale = 1 + d*k`. Reward pods spawn at depth thresholds; mirror fracturing spawns duplicate packs.

### 8.11 Expedition FSM

`PLACING_CHARGES` → `DETONATE` → `REVEAL` → `COMBAT`. Remnant modifiers apply to exploded sectors. Markers drop currency tied to NPC type (MVP: single composite vendor).

### 8.12 Map boss ladder

Each tier band drops upgrade path:

| Map tier | Area level (target) | Boss drop |
|----------|---------------------|-----------|
| T1–T3 | 68–70 | T2–T4 waystone |
| T4–T6 | 71–73 | T5–T7 |
| T7–T9 | 74–76 | T8–T10 |
| T10–T12 | 77–79 | T11–T13 |
| T13–T15 | 80–82 | T14–T15 + fragment chance |

### 8.13 Crisis fragment assembly

Inventory key item `crisis_fragment` has `boss_tag` ∈ {geonor, jamanra, doryani}. Three distinct tags unlock **Burning Monolith** atlas node (`pinnacle_encounter.json`).

---

## 9. Godot 4.7.2 Project Layout, Scene Tree, Autoloads, Visuals, HUD & Controls

### 9.1 Directory layout (`build/`)

```
build/
  project.godot
  data/          # JSON schemas (§10)
  src/           # GDScript
  scenes/        # .tscn
  assets/        # generated palettes, fonts (OFL only)
  tests/         # headless runners
```

### 9.2 Autoloads

| Name | Script |
|------|--------|
| GameState | `src/autoload/game_state.gd` |
| DataRegistry | `src/autoload/data_registry.gd` |
| CombatBus | `src/autoload/combat_bus.gd` |
| SaveManager | `src/autoload/save_manager.gd` |
| AudioDirector | `src/autoload/audio_director.gd` (procedural blips) |

### 9.3 Main scene tree

`Main.tscn` → `WorldContainer` (campaign or map instance), `UI/HUD`, `UI/ModalStack`, `PauseLayer`.

Player: `CharacterBody2D` + `Hitbox/Hurtbox` + `SkillController` + `DodgeRoll`.

### 9.4 Procedural visuals

Biomes draw via `_draw()` layered tiles: ground noise, prop circles, fog polygon. Entities = colored capsules + telegraphs.

### 9.5 Controls (`project.godot` input map)

| Action | Binding |
|--------|---------|
| move_* | WASD |
| aim | mouse |
| skill_primary / secondary | LMB / RMB |
| skill_1..3 | Q / W / E |
| skill_ult | R |
| dodge | Space |
| flask_1/2 | 1 / 2 |
| inventory | I |
| gems | G |
| crafting | C |
| passives | P |
| map_device | M |
| pause | Esc |

### 9.6 Modal stack & pause policy

`ModalStack` pushes UI scenes (inventory, crafting, passives, map device). Opening a modal sets `get_tree().paused = false` but **freezes** `WorldContainer` via `world_process_mode = DISABLED` and zeros player input (campaign combat pauses cleanly). Atlases/graph UIs run at `PROCESS_MODE_WHEN_PAUSED`.

### 9.7 Layering (CanvasLayer)

| Layer | Z | Content |
|-------|---|---------|
| World | 0 | Tile + entities |
| Ground loot | 1 | Labels |
| HUD | 10 | Life/mana/spirit bars |
| Telegraphed hazards | 11 | Boss AOEs |
| Modals | 20 | Windows |
| Tooltips | 30 | Hover |

### 9.8 Strict typing policy

All gameplay scripts use `class_name` + typed members (`@export var speed: float`). Avoid untyped `Array`/`Dictionary` in combat; use typed arrays or custom Resource classes.

### 9.9 Zero external asset rule

No purchased asset packs. Optional: embed **OFL** font in `assets/fonts/`. Audio = synthesis via `AudioStreamGenerator` beeps.

### 9.10 `project.godot` required settings (Revision 4 audit)

```ini
config/features=PackedStringArray("4.7", "GL Compatibility")
run/main_scene="res://scenes/main/main.tscn"

[input]
move_up={events=[Key W]}
move_down={events=[Key S]}
move_left={events=[Key A]}
move_right={events=[Key D]}
skill_primary={events=[Mouse Button Left]}
skill_secondary={events=[Mouse Button Right]}
skill_1={events=[Key Q]}
skill_2={events=[Key W conflict resolved via skill_* only when gem panel closed]}
dodge={events=[Key Space]}
flask_1={events=[Key 1]}
flask_2={events=[Key 2]}
open_inventory={events=[Key I]}
open_gems={events=[Key G]}
open_crafting={events=[Key C]}
open_passives={events=[Key P]}
open_map_device={events=[Key M]}
pause_menu={events=[Key Escape]}

[autoload]
GameState="*res://src/autoload/game_state.gd"
DataRegistry="*res://src/autoload/data_registry.gd"
CombatBus="*res://src/autoload/combat_bus.gd"
SaveManager="*res://src/autoload/save_manager.gd"

[debug]
gdscript/warnings/untyped_declaration=1
```

**W vs skill_2:** Movement uses WASD; `skill_2` bound to **E** (not W) to avoid clash — update HUD labels accordingly.

### 9.11 Scene ownership graph

```
Main (Node2D)
├── WorldContainer (Node2D) [process freeze on modal]
│   ├── TileMapLayer (procedural decorator)
│   ├── YSortEntities (Node2D)
│   │   ├── Player
│   │   └── Enemies*
│   └── MechanicsLayer (Breach/Ritual hosts)
├── UI (CanvasLayer 10)
│   ├── HUD
│   └── ModalStack (Control)
│       ├── InventoryModal
│       ├── CraftingModal
│       ├── PassiveModal
│       └── MapDeviceModal
└── PauseMenu (CanvasLayer 25, PROCESS_MODE_WHEN_PAUSED)
```

### 9.12 Procedural draw contract

Entities implement `ProceduralSprite2D` with `@export var palette_id: StringName` and `_draw()` only — no `Sprite2D` textures. Camera zoom default `1.5` for readability.

### 9.13 Input routing when modals open

`ModalStack.push(modal)` sets `WorldContainer.process_mode = PROCESS_MODE_DISABLED`, `Player.set_input_enabled(false)`, cursor visible. Closing reverses. Map Device / Atlas use `PROCESS_MODE_ALWAYS` on their subtrees for animated fog preview.

### 9.14 Save on pause

`SaveManager.autosave()` triggered on ESC pause and on successful map completion; throttle 60s minimum between autosaves during combat.

---

## 10. Data Schemas (`build/data/`)

### 10.1 Common conventions

- All files: `"schema_version": 1`, `"id"` string unique.
- IDs: `snake_case`.
- Numbers: floats for ratings, ints for counts.

### 10.1a Cross-file ID registry (Revision 2 audit)

| Domain | File | Primary key field | Tier field | Weight field |
|--------|------|-------------------|------------|--------------|
| Base items | `items/base_items.json` | `id` | — | — |
| Affixes | `items/affix_tables.json` | `id` | `tier` (1=best) | `weight` |
| Uniques | `items/uniques.json` | `id` | — | `drop_weight` |
| Skill gems | `gems/skill_gems.json` | `id` | `gem_level` | — |
| Support gems | `gems/support_gems.json` | `id` | `rank` | — |
| Currencies | `crafting/currencies.json` | `id` | — | — |
| Essences | `crafting/essences.json` | `id` | `tier` (`lesser`/`greater`) | `weight` |
| Omens | `crafting/omens.json` | `id` | — | — |
| Waystone mods | `endgame/waystone_mods.json` | `id` | `tier` | `weight` |
| Monsters | `monsters/monster_defs.json` | `id` | — | spawn table `weight` |
| Passives | `passives/tree_main.json` | `nodes[].id` | — | — |
| Atlas template | `endgame/atlas_nodes.json` | biome `id` | — | `spawn_weight` |

**Affix instance** on items always stores `{ "affix_id": string, "tier": int, "values": { stat_id: float } }` — never embed full affix definition (resolve via table).

**Item rarity enum** (serialized string): `normal` | `magic` | `rare` | `unique` | `currency` | `waystone`.

### 10.1b Crafting state machine (normative)

```
normal --transmutation--> magic (1 mod)
normal --alchemy--> rare (full random)
magic --augmentation--> magic (≤2 mods)
magic --regal--> rare (+1 mod, total 3)
rare --exalted--> rare (+1 mod if prefixes<3 && suffixes<3)
rare --chaos--> rare (remove 1 random explicit, add 1 new valid)
any eligible --vaal--> corrupted (outcomes table)
corrupted --(most orbs)--> BLOCKED
corrupted --rune/socketable--> ALLOWED in rune sockets only
```

**Magic limits:** max **1 prefix + 1 suffix**. **Rare limits:** max **3 prefixes + 3 suffixes**. Validation runs after every craft.

### 10.1c Omen consumption

Omen items in `crafting/omens.json` define `trigger: "on_next_craft"`, `effect_id`, `consumes: true`. `CraftingBench` holds `pending_omen_id`; next successful currency use applies modifier (e.g. guarantee prefix) then clears pending.

### 10.2 `items/base_items.json`

```json
{
  "schema_version": 1,
  "bases": [
    {
      "id": "iron_sword",
      "slot": "weapon_1h",
      "tags": ["weapon", "sword", "melee"],
      "req_level": 1,
      "implicit": [],
      "base_stats": { "physical_damage_min": 5, "physical_damage_max": 12, "attack_speed": 1.2 }
    }
  ]
}
```

### 10.3 `items/affix_tables.json`

```json
{
  "schema_version": 1,
  "prefixes": [
    {
      "id": "t1_added_fire",
      "group": "added_fire",
      "tier": 1,
      "ilvl_min": 50,
      "weight": 100,
      "tags_required": ["weapon"],
      "stats": [{ "stat": "added_fire_damage", "min": 20, "max": 35 }]
    }
  ],
  "suffixes": []
}
```

### 10.4 `crafting/currencies.json`

```json
{
  "schema_version": 1,
  "currencies": [
    {
      "id": "chaos_orb",
      "display_name": "Chaos Orb",
      "tags": ["currency", "stackable"],
      "max_stack": 40,
      "craft_action": "chaos_reroll_one_mod",
      "valid_rarities": ["rare"],
      "blocked_states": ["corrupted", "mirrored"]
    }
  ]
}
```

### 10.4b `crafting/essences.json`

```json
{
  "schema_version": 1,
  "essences": [
    {
      "id": "lesser_essence_of_fire",
      "tier": "lesser",
      "weight": 100,
      "guarantees_group": "added_fire",
      "valid_item_tags": ["weapon", "armour"],
      "consumes": true
    }
  ]
}
```

### 10.4c `crafting/omens.json`

```json
{
  "schema_version": 1,
  "omens": [
    {
      "id": "omen_of_whispered_fates",
      "display_name": "Omen of Whispered Fates",
      "trigger": "on_next_craft",
      "effect_id": "chaos_exclude_prefix",
      "consumes": true
    }
  ]
}
```

### 10.4d `items/uniques.json` (shape)

```json
{
  "schema_version": 1,
  "uniques": [
    {
      "id": "the_snake_spite",
      "base_id": "jade_amulet",
      "drop_weight": 1,
      "mods": [{ "stat": "poison_chance_+%", "value": 40 }],
      "special_rules": []
    }
  ]
}
```

### 10.4e `passives/tree_main.json` (shape)

```json
{
  "schema_version": 1,
  "nodes": [
    {
      "id": "warrior_start",
      "type": "travel",
      "position": [0, 0],
      "neighbors": ["w_str_notable_1"],
      "stats": [{ "stat": "strength", "value": 5 }]
    }
  ]
}
```

### 10.4f `endgame/atlas_nodes.json` (generator input)

```json
{
  "schema_version": 1,
  "biomes": [{ "id": "crypt", "spawn_weight": 10, "mechanic_icons": ["breach", "ritual"] }],
  "citadel_nodes": [
    { "id": "iron_citadel", "boss_id": "count_geonor", "fragment_id": "crisis_fragment_geonor" }
  ],
  "graph_params": { "node_count": 48, "min_degree": 2, "tower_spawn_rate": 0.12 }
}
```

### 10.5 Save format (`user://save_slot_0.json`)

```json
{
  "schema_version": 1,
  "character": { "class_id": "warrior", "level": 48, "xp": 0, "attributes": {}, "life_mana_es": {} },
  "inventory": [],
  "equipment": {},
  "gems": { "socketed": [], "panel": [] },
  "passives": { "allocated": ["node_a", "node_b"] },
  "ascendancy": { "id": null, "points": [] },
  "atlas": { "seed": 0, "nodes": [], "completed": [], "passive_points_spent": {} },
  "stash": { "currency": {}, "waystones": [] },
  "campaign": { "act": 3, "flags": {} }
}
```

### 10.6 `gems/skill_gems.json` (excerpt shape)

```json
{
  "schema_version": 1,
  "gems": [
    {
      "id": "heavy_strike",
      "display_name": "Heavy Strike",
      "tags": ["attack", "melee", "strike", "physical"],
      "mana_cost": 8,
      "cast_time": 0.0,
      "attack_speed_mult": 1.0,
      "damage_effectiveness": 120,
      "base_damage": { "physical": { "min": 10, "max": 16 } },
      "inherent_conversion": [],
      "default_support_sockets": 2
    }
  ]
}
```

### 10.7 `endgame/waystone_mods.json`

```json
{
  "schema_version": 1,
  "prefixes": [
    {
      "id": "monsters_have_life",
      "group": "monster_life",
      "tier": 1,
      "weight": 200,
      "map_stats": [{ "stat": "monster_life_+%", "min": 9, "max": 12 }],
      "atlas_points": 0
    }
  ],
  "suffixes": []
}
```

### 10.8 `monsters/monster_defs.json`

```json
{
  "schema_version": 1,
  "monsters": [
    {
      "id": "geonor_wolf",
      "resists": { "fire": 0, "cold": 0, "lightning": 0, "chaos": 0 },
      "stats_from_level": "curve_standard",
      "loot_table": "act1_beast",
      "ai": "melee_chase"
    }
  ]
}
```

### 10.9 `endgame/atlas_nodes.json` (template)

Generator outputs node list; template defines biome weights, mechanic icon odds, citadel placement rules.

### 10.10 Validation

`DataRegistry._ready()` loads JSON, validates required keys, builds hash maps. Invalid data fails fast in dev; tests include `test_data_schema_smoke.gd`.

---

## 11. Headless Automated Test Strategy

Entry: `godot --headless --path build -s res://tests/run_all_tests.gd`

| Suite | Coverage |
|-------|----------|
| TestMath | conversion, armour, resists, accuracy, crit |
| TestGemsPassives | support limits, spirit reserve |
| TestItemsCrafting | chaos remove+add, essence, omens |
| TestCampaign3Acts | zone progression flags, boss gates |
| TestEndgameAtlas | graph gen, fog, tablet radius |
| TestEndgameMechanics | breach/ritual/delirium/expedition FSM smoke |
| TestSceneSmoke | instantiate core scenes |

Each test file exports `func run() -> Dictionary` with `{ "passed": int, "failed": int }`.

### 11.1 Test execution contract

`run_all_tests.gd` aggregates suites, prints TAP-like lines to stdout, `quit(1)` on any failure for CI. Seeds fixed constants in `tests/fixtures/seed.gd`.

### 11.2 Golden vectors (math)

Store `tests/golden/hit_cases.json` with input stats + expected damage breakdown per type ± epsilon 0.01.

### 11.3 Crafting regression

Case `chaos_on_rare_with_4_mods`: assert mod count unchanged, one affix id replaced, corrupted item rejects chaos.

### 11.4 Atlas regression

Given `seed=12345`, assert node count ≥ 40, exactly 3 citadel nodes, fog reveals only adjacent to completed.

### 11.5 Suite inventory (Revision 5 audit)

| File | Required cases (minimum) |
|------|--------------------------|
| `tests/test_math.gd` | conversion normalize 130%; armour D=0; hit floor 5%; resist −100%; ignite threshold; entropy 3-evade-then-hit |
| `tests/test_gems_passives.gd` | duplicate support category rejected; spirit double-rank rejected; jeweller sets sockets 3 |
| `tests/test_items_crafting.gd` | transmute/aug/regal/exalt path; **chaos remove+add**; corrupted blocked; omen consumed once |
| `tests/test_campaign_3_acts.gd` | zone gates per `quests.json`; boss kills set `epilogue_unlocked`; player level ≥45 at Doryani |
| `tests/test_endgame_atlas.gd` | tablet radius 2; map_device portal table for 0/3/6 mods; boss tier+1 drop |
| `tests/test_endgame_mechanics.gd` | breach FSM timer extension; ritual 3 waves; delirium depth cap; expedition 12 charges |
| `tests/test_scene_smoke.gd` | load `player.tscn`, `dummy.tscn`, `map_device.tscn`, `atlas_map.tscn` without script errors |

### 11.6 CI invocation

```bash
cd build && godot --headless --path . -s res://tests/run_all_tests.gd
```

Exit code 0 required before any slice tag. `run_all_tests.gd` prints `TOTAL passed=N failed=0`.

### 11.7 Requirement traceability matrix

| Plan § | Primary test |
|--------|----------------|
| §2.9 Math | `test_math.gd` |
| §3 Gems/Spirit | `test_gems_passives.gd` |
| §6 Crafting | `test_items_crafting.gd` |
| §7 Campaign | `test_campaign_3_acts.gd` |
| §8 Atlas | `test_endgame_atlas.gd` |
| §8 Mechanics | `test_endgame_mechanics.gd` |
| §9 Scenes | `test_scene_smoke.gd` |

---

## 12. Vertical Slice Breakdown (Slices 1–5)

### Slice 1 — Combat core + dummy enemy

Files: `src/combat/*`, `scenes/enemies/dummy.tscn`, `tests/test_math.gd`.  
**Acceptance:** Headless math tests green; player can kill dummy in dev scene.

### Slice 2 — Gems + one campaign zone

Files: `build/data/gems/skill_gems.json`, `support_gems.json`, `src/gems/gem_host.gd`, `spirit_manager.gd`, `scenes/zones/a1_clearfell.tscn`, `tests/test_gems_passives.gd`.  
**Acceptance:** Socket 2 supports respecting category rule; headless suite green.

### Slice 3 — Items + crafting bench

Files: `src/crafting/crafting_bench.gd`, `data/items/base_items.json`, `affix_tables.json`, `crafting/currencies.json`, `scenes/ui/crafting_bench.tscn`, `tests/test_items_crafting.gd`.  
**Acceptance:** Chaos removes exactly one mod and adds one; corrupted item rejects chaos.

### Slice 4 — Full Acts 1–3

Files: `scenes/zones/a1_*.tscn` (3), `a2_*.tscn` (3), `a3_*.tscn` (3), `data/campaign/quests.json`, `src/campaign/quest_director.gd`, `tests/test_campaign_3_acts.gd`.  
**Acceptance:** Boss kills set `epilogue_unlocked` at character level ≥45.

### Slice 5 — Endgame mapping + 5 mechanics

Files: `atlas_generator.gd`, `map_device.tscn`, mechanic scenes, `test_endgame_*.gd`.  
**Acceptance:** T1 traverse opens portals; one breach + ritual encounter completable in headless harness.

### Atomic commit plan (implementation phase)

One commit per slice after tests pass; tag `slice-N` locally.

### 12.1 Slice 1 file list (exact)

- `build/project.godot`
- `build/src/combat/damage_types.gd`
- `build/src/combat/damage_packet.gd`
- `build/src/combat/conversion_resolver.gd`
- `build/src/combat/modifier_buckets.gd`
- `build/src/combat/hit_resolver.gd`
- `build/src/combat/defence_resolver.gd`
- `build/src/combat/ailment_processor.gd`
- `build/src/autoload/combat_bus.gd`
- `build/scenes/player/player.tscn`
- `build/scenes/enemies/dummy.tscn`
- `build/tests/test_math.gd`
- `build/tests/run_all_tests.gd`

### 12.1b Slice 2–4 gate tests

Before closing each slice, `run_all_tests.gd` must include all suites introduced up to that slice (cumulative). Slice 4 does not require endgame suites to pass until Slice 5 adds them — but Slice 5 commit must flip `run_all_tests.gd` to import every suite.

### 12.2 Slice 5 file list (exact)

- `build/src/endgame/atlas_generator.gd`
- `build/src/endgame/map_run_coordinator.gd`
- `build/src/endgame/mechanics/breach_controller.gd`
- `build/src/endgame/mechanics/ritual_controller.gd`
- `build/src/endgame/mechanics/delirium_controller.gd`
- `build/src/endgame/mechanics/expedition_controller.gd`
- `build/scenes/ui/map_device.tscn`
- `build/scenes/ui/atlas_map.tscn`
- `build/data/endgame/waystone_mods.json`
- `build/data/endgame/atlas_nodes.json`
- `build/tests/test_endgame_atlas.gd`
- `build/tests/test_endgame_mechanics.gd`

### 12.3 Performance budget

Target 60 FPS on integrated GPU: cap simultaneous projectiles 120, loot labels 80, delirium fog mesh simplified to annulus segments (32).

---

## 13. Revision Log

| Version | Date | Summary |
|---------|------|---------|
| v1 | 2026-12-20 | Initial comprehensive specification (Stage 2 MSF-153). |
| v2 | 2026-12-20 | **Rev 1 — Math audit:** conversion >100% normalization; increased floor 0.01; armour D=0 guard; resist clamp −200..90%; accuracy 5% floor; entropy evade; ailment threshold rules; waystone mod stacking; crit evade interaction. |
| v3 | 2026-12-20 | **Rev 2 — Schema/crafting audit:** unified `affix_id`/`tier`/`weight` columns; rarity enum; crafting FSM diagram; omen pending slot; full JSON shapes for currencies/essences/omens/uniques/passives/atlas; `ItemInstance` + optional `waystone` block. |
| v4 | 2026-12-20 | **Rev 3 — Pacing audit:** XP table Lv1–50; 9-zone area levels; waystone `67+tier`; gem cadence; sustain drop formula; tower hex radius 2; mechanic timers/rewards; atlas point bands. |
| v5 | 2026-12-20 | **Rev 4 — Godot/UI audit:** `project.godot` input map (E not W for skill); autoload list; scene tree; procedural `_draw` contract; modal freeze policy; untyped_declaration warning; save throttle. |
| v6 | 2026-12-20 | **Rev 5 — Testability/slice audit:** per-suite minimum cases; CI command; requirement trace matrix; slice 2–4 exact paths; cumulative test gate; `test_scene_smoke` scene list. |

---

## Appendix A — Reference traceability

All formulas and economy rules cite `references/poe2-wiki/*.json` via `references/poe2-mechanics-digest.md`. Re-fetch: `python3 scripts/fetch_poe2_wiki.py`.

## Appendix B — Loot generation pipeline

`LootService` listens to `CombatBus.enemy_killed`. Steps:

1. Resolve `loot_table` for monster and apply **quantity/rarity** from map modifiers (waystone suffixes) and player stats.
2. Roll base item type from table weights at monster's `ilvl`.
3. Roll rarity: normal/magic/rare chances from map + player; unique uses separate weight table (`unique_item.json` restrictions).
4. For magic/rare, roll affix count then pick affixes validating tags and tier `ilvl_min`.
5. Spawn ground label entity with pickup radius; bind to instance UUID for save coherency.

Currency drops route to `stash.currency` on pickup or apply magnet radius upgrade later.

## Appendix C — Quest director

`QuestDirector` autoload holds `campaign.flags` dictionary keyed by `quest_id:stage`. NPC interactables call `advance(quest_id)` which may unlock zones, grant items, or increment spirit quests. Scripts data in `build/data/campaign/quests.json` with ordered stages and `rewards[]`.

## Appendix D — Progression & pacing tables (Revision 3 audit)

### D.1 Character XP thresholds (levels 1–50)

File: `build/data/progression/xp_table.json` — `xp_to_next[level]`:

| Level | XP to next | Cumulative XP |
|-------|------------|---------------|
| 1 | 150 | 0 |
| 5 | 380 | 1,200 |
| 10 | 720 | 4,500 |
| 15 | 1,100 | 11,000 |
| 20 | 1,600 | 22,500 |
| 25 | 2,200 | 40,000 |
| 30 | 3,000 | 65,000 |
| 35 | 4,000 | 98,000 |
| 40 | 5,200 | 142,000 |
| 45 | 6,800 | 198,000 |
| 49 | 9,000 | 270,000 |
| 50 | — | 288,000 |

Kill XP: `floor(base_xp_table[monster_level] × (1 + 0.03 × max(0, monster_level − char_level)))`.

### D.2 Campaign zone area levels (9 zones)

| Zone id | Act | Area Lv | Expected char Lv |
|---------|-----|---------|------------------|
| a1_clearfell | 1 | 1–4 | 1–4 |
| a1_cemetery | 1 | 5–9 | 5–9 |
| a1_geonor_arena | 1 | 10 | 10 |
| a2_sands | 2 | 17–22 | 17–22 |
| a2_dreadnought | 2 | 23–28 | 23–28 |
| a2_jamanra_arena | 2 | 32 | 30–32 |
| a3_jungle | 3 | 33–38 | 33–38 |
| a3_vaal_streets | 3 | 39–44 | 39–44 |
| a3_doryani_arena | 3 | 48 | 45–48 |

Post-campaign Epilogue grants **level 50** bump + resistance penalty cleared to campaign −30% → endgame baseline applies −60% only after first map (`act.json`).

### D.3 Waystone tier → area level (T1–T15 MVP)

`area_level = 67 + tier` (wiki list centered on endgame band):

| Tier | Area Lv | Monster Lv | Target char Lv |
|------|---------|------------|----------------|
| T1 | 68 | 68 | 50–52 |
| T5 | 72 | 72 | 56–58 |
| T10 | 77 | 77 | 63–65 |
| T15 | 82 | 82 | 70+ |

### D.4 Gem unlock cadence

| Milestone | Unlock |
|-----------|--------|
| Act 1 start | 1 active + 2 supports |
| Act 1 Geonor | Lesser Jeweller (3 sockets) |
| Act 2 hub | 2nd active slot Q |
| Act 2 Jamanra | Ascendancy + spirit quest +30 |
| Act 3 mid | W/E slots, Greater Jeweller path |
| Act 3 Doryani | +40 spirit, uncut tier table +2 |
| Epilogue | Map Device + T1 waystone |

### D.5 Waystone sustain (drop rules)

Per `waystone.json` 0.2.0 redesign:

- Drops **never below current map tier**.
- **Map boss** always drops ≥ **current tier + 1** waystone.
- T1: final rare and map boss **100%** waystone; higher tiers scale down base chance but recover via suffix **waystone drop chance** mods and atlas passives.
- MVP formula: `p_drop = clamp(1.0 − 0.04 × (tier − 1) + suffix_bonus + atlas_bonus, 0.15, 1.0)` for normal rares; map boss uses `max(1.0, p_drop)`.

### D.6 Tower tablet irradiation radius

Hex grid graph: tablet on tower node marks all atlas nodes with **graph distance ≤ 2** (excluding citadel unless completed). Duplicate tablet types add `intensity +1` stacking spawn weights in `map_run_coordinator`.

### D.7 Endgame mechanic timers (MVP)

| Mechanic | Timer / state | Reward gate |
|----------|---------------|-------------|
| Breach | `t_max = 45s`; kill adds `+0.8s` cap `+20s` total | Splinter roll if `t_used ≥ 60% t_max` |
| Ritual | 3 waves × 25s spawn; tribute = `floor(damage_dealt/1000)` | Shop modal post-wave |
| Delirium | Fog depth `+1` every 8s; max depth 10 | Reward tile every 3 depth |
| Expedition | 12 charges max; 3s fuse per chain detonate | Remnant mods on reveal |
| Map boss | Enrage at 120s (+25% damage) | Tier+1 waystone guaranteed |

### D.8 Atlas passive point income

+1 per **first completion** of waystone tier bands (T1, T5, T10, T15) + per-mechanic quest completion (5) + each citadel (3).

## Appendix E — Risk register

| Risk | Mitigation |
|------|------------|
| PoE2 wiki drift | Pin `schema_version`; digest dated in frontmatter |
| Scope creep Acts 4–6 | Hard gate content folders |
| Combat feel without animation | Telegraphed shapes + hit stop 30ms |
| Test flakiness | Deterministic RNG services only |