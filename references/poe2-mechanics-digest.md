---
title: Path of Exile 2 mechanics digest (offline reference)
tags: [poe2, mechanics, arpg, godot]
provenance: Synthesized from poe2wiki.net snapshots in references/poe2-wiki/
freshness: 2026-12-20
lifecycle: active
---

# Path of Exile 2 mechanics digest

Structured summary for the **poe2-2d-arpg** Godot prototype. All mechanics below are taken from the local wiki JSON corpus under `references/poe2-wiki/` (fetched 2026-12-20 via `scripts/fetch_poe2_wiki.py`). Each section cites **local files** and canonical **poe2wiki.net** URLs.

> **PoE1 contrast:** Where the wiki or game differs from Path of Exile 1, differences are called out explicitly.

## Corpus map (search resolutions)

Some requested titles redirect or were resolved via wiki search to the closest live page:

| Requested | Resolved page | Local file |
|-----------|---------------|------------|
| `Skill_gem`, `Support_gem`, `Spirit_gem` | Gem | `gem.json` |
| `Atlas_of_Worlds` | Atlas Passive Tree | `atlas_passive_tree.json` |
| `Campaign` | Act | `act.json` |
| `Disenchanting` | Vendor | `vendor.json` |
| `Item_level` | Item | `item.json` |
| `Pinnacle_boss` | Pinnacle encounter | `pinnacle_encounter.json` |
| `Currency` | Currency item | `currency_item.json` |

Full inventory: `references/poe2-wiki/manifest.json` (**73** pages, all `status: ok`).

---

## 1. Damage & combat

Sources: `damage.json`, `damage_conversion.json`, `critical_hit.json`, `resistance.json`, `penetration.json`, `armour.json`, `evasion.json`, `energy_shield.json`, `block.json`, `dodge_roll.json`, `stun.json`, `ailment.json`, plus individual ailment pages.

| Topic | Local | URL |
|-------|-------|-----|
| Damage types | `damage.json` | https://www.poe2wiki.net/wiki/Damage |
| Conversion | `damage_conversion.json` | https://www.poe2wiki.net/wiki/Damage_conversion |
| Critical hits | `critical_hit.json` | https://www.poe2wiki.net/wiki/Critical_hit |
| Resistances | `resistance.json` | https://www.poe2wiki.net/wiki/Resistance |
| Penetration | `penetration.json` | https://www.poe2wiki.net/wiki/Penetration |
| Armour | `armour.json` | https://www.poe2wiki.net/wiki/Armour |
| Evasion / accuracy | `evasion.json`, `accuracy.json` | https://www.poe2wiki.net/wiki/Evasion , https://www.poe2wiki.net/wiki/Accuracy |
| ES, block, dodge | `energy_shield.json`, `block.json`, `dodge_roll.json` | wiki homonyms |
| Ailments | `ailment.json` + `ignite.json` … `poison.json` | wiki homonyms |

### 1.1 Damage pipeline (hits)

- **Five damage types:** physical, fire, cold, lightning, chaos (`damage.json`).
- **Order (conversion):** Additional damage is combined into base, then **conversion** runs, then **increased / more** modifiers (`damage_conversion.json`). Conversion does **not** apply to damage over time (DoT).
- **PoE2 vs PoE1 — conversion order:** In PoE2, damage may convert **between any types with no fixed order**; PoE1 used a strict conversion chain (`damage_conversion.json` references both games).

### 1.2 Damage conversion (PoE2-specific scaling)

Two forms (`damage_conversion.json`):

1. **Regular conversion** — removes damage from the source type (e.g. “X% of Fire **Converted** to Cold”).
2. **Gain conversion** — leaves the source intact (e.g. “Gain X% of Physical as **Extra** Lightning”).

**Application order:**

1. **Inherent** skill-gem conversion first.
2. Other sources (supports, items, passives) apply to the **remainder**.
3. Regular and gain conversions run together except inherent regular conversion is sequenced first.

**Scaling rule (critical for simulation):** Converted damage is modified only by stats for its **new** type, not the original type (`damage_conversion.json`). This is the main PoE2 departure from PoE1-style “double scaling” on partial conversion builds.

### 1.3 Resistances

- **Formula:** `FinalDamage = D × (100 − R) / 100` (`resistance.json`).
- **Soft cap:** 75% default for elemental resistances; **hard cap 90%** maximum resistance (`resistance.json`).
- **Negative resistance** increases damage taken.
- **Campaign penalty:** **−10% elemental resistance per act** after the first, **−60% total** entering endgame/epilogue (`act.json` extract).
- **Honour resistance:** Same math, used in Trial of the Sekhemas (`resistance.json`).

### 1.4 Penetration

Reduces effective enemy resistance (fire/cold/lightning/chaos penetration mods). Stacks with resistance formula by lowering `R` before the hit calculation (`penetration.json`). Use after caps when modelling endgame hit damage.

### 1.5 Armour (PoE2 formula)

- Mitigates **physical hit** damage only by default; can be extended to other types via items/passives (`armour.json`).
- **Per-hit reduction:**  
  `DR(A, D_raw) = A / (A + 10 × D_raw)`  
  where `A` = armour rating, `D_raw` = raw physical damage before DR (`armour.json`).
- **Cap:** Total physical damage reduction from all sources **cannot exceed 90%** (`armour.json`).
- **No DoT mitigation:** Armour does not reduce damage over time; bleed magnitude is based on pre-mitigation hit damage (`armour.json`, `bleeding.json`).
- **PoE1 contrast:** PoE2 uses the `10 × D_raw` denominator form documented on the wiki for 0.1.1+; treat older PoE1 armour feel as non-portable without retuning.

### 1.6 Evasion and accuracy

Shared hit formula (`accuracy.json`, `evasion.json`):

`UncappedChanceToHit = (Accuracy × 1.25 × 100) / (Accuracy + Evasion × 0.3)`

- **Bounds:** Chance to hit **minimum 5%**, maximum **100%** (125% uncapped before clamp — Amazon crit notable can exceed 100% displayed hit chance) (`accuracy.json`).
- **Evasion cap:** Chance to evade cannot exceed **95%** (`evasion.json`).
- **Entropy system:** Evasion is **deterministic**, not pure RNG — guarantees a hit after enough evades (`evasion.json`).
- **Distance penalty:** Projectiles lose up to **90% less accuracy** between 2m and 9m (`evasion.json`).

### 1.7 Energy shield, block, dodge roll

- **Energy shield** protects life first; recharge rules on `energy_shield.json` (standard ARPG ES layer for prototyping).
- **Passive block:** From shields and other sources; **50% block chance cap** by default (`block.json`). Passive block does not build Heavy Stun meter.
- **Active block / parry:** Shield skills (e.g. Raise Shield, Parry) — separate rules; can avoid heavy stun buildup (`block.json`).

**Dodge roll (PoE2 action combat):** Default movement ability, not a gem (`dodge_roll.json`).

| Rule | Detail |
|------|--------|
| I-frames | Avoids projectiles and melee at roll start for **529/1000** of total roll duration |
| Invulnerability | **No** full invuln — grants stun resistance only |
| Distance | **4.6 metres** per roll |
| Cooldown / cost | None by default |
| Terrain | Cannot cross gaps, fences, or elevation changes |

**PoE1 contrast:** Dodge roll replaces dodge chance as a core defensive button; model as timed i-frames + displacement, not evasion-derived dodge %.

### 1.8 Critical hits

See `critical_hit.json` for crit chance, crit damage multiplier, lucky/unlucky crit rolls, and interaction with evasion (evaded hits cannot crit). Local vs global crit modifiers follow PoE-style item mod separation.

### 1.9 Stun

`stun.json` — stun buildup, heavy stun / poise interactions with block and dodge. Pair with `dodge_roll.json` and `block.json` for player defence UX.

### 1.10 Ailments (PoE2 thresholds)

From `ailment.json`:

| Category | Ailments |
|----------|----------|
| Damaging DoT | ignite, poison, bleed |
| Non-damaging | chill, freeze, shock, electrocute |

- **Default threshold basis (players):** Ailment threshold ≈ **half of maximum life**; compared to pre-mitigation hit damage for most ailments.
- **Chill:** Always applies if above minimum threshold; **slow magnitude scales** with threshold formula.
- **Poison / bleed:** Use **static numerical chance**, not the threshold formula (`ailment.json`).
- **Avoid ailments:** Multiplicative; **100% avoid** blocks application (`ailment.json`).
- **Monsters:** Threshold scales with level, not life; **poise** governs immobilize (freeze, electrocute, pin, stun) (`ailment.json`).

Individual pages (`ignite.json`, `shock.json`, etc.) add type-specific caps and magnitude scaling for skills.

---

## 2. Gems & spirit

Sources: `gem.json`, `spirit.json`, `uncut_skill_gem.json`, `jewellers_orb.json`.

| Topic | Local | URL |
|-------|-------|-----|
| Gems (skills + supports) | `gem.json` | https://www.poe2wiki.net/wiki/Gem |
| Spirit resource | `spirit.json` | https://www.poe2wiki.net/wiki/Spirit |
| Uncut gems | `uncut_skill_gem.json` | https://www.poe2wiki.net/wiki/Uncut_Skill_Gem |
| Jeweller's Orbs | `jewellers_orb.json` | https://www.poe2wiki.net/wiki/Jeweller%27s_Orb |

### 2.1 Skill gems

- Socket in **skill panel**; up to **9** skills bound by default (`gem.json`).
- Skill gems can be **corrupted** for level / sockets / quality changes; **max 5 sockets** after corruption (`gem.json`).
- Default **1 support socket**; more via Jeweller's Orbs (`gem.json`, `jewellers_orb.json`).

### 2.2 Support gems — PoE2 limits

From `gem.json`:

1. **One support per category** on a single skill (cannot stack two supports of the same category).
2. **Only one copy per rank** of spirit-reserving supports **across all skills** simultaneously.

**PoE1 contrast:** PoE1 allowed duplicate support types on different links; PoE2 enforces global uniqueness for spirit-reserving supports and category uniqueness per skill.

### 2.3 Jeweller's Orbs (2 → 5 sockets)

PoE2 Jeweller's Orbs **set** support socket count rather than increment (`jewellers_orb.json`, `crafting.json`):

| Orb tier | Effect (skill gems / granted skills) |
|----------|--------------------------------------|
| Lesser | Sets **3** sockets (from 2) |
| Greater | Adds toward higher counts (3 or fewer → more) |
| Perfect | Can set **5** sockets on a gem that currently has 2 (`jewellers_orb.json` version history) |

Meta gems and cross-gem socketing rules live on `gem.json`.

### 2.4 Spirit (persistent buff economy)

`spirit.json`:

- **Spirit** is reserved to run **persistent buffs**, **permanent minions**, and **trigger meta gems**.
- Base characters have **0 spirit**; up to **+100 permanent** from campaign quest drops (+30/+30/+40).
- Equipment and ascendancy grant most spirit; **item-granted persistent effects do not reserve spirit** (confirmed on wiki).
- Any prototype buff/minion system should use a single **Spirit** pool with reservation, separate from mana.

### 2.5 Uncut skill gems

`uncut_skill_gem.json` — drop-level → gem level tables for rolling uncut gems into specific skill tiers (use when modelling loot tables).

---

## 3. Equipment, affixes & uniques

Sources: `item.json`, `rarity.json`, `modifier.json`, `quality.json`, `rune.json`, `soul_core.json`, `flask.json`, `charm.json`, `unique_item.json`.

### 3.1 Items & item level

`item.json` covers inventory types: equipment, currency, flasks, gems, waystones, relics, socketables. **Item level (ilvl)** gates which mod tiers can roll and appears in crafting/analytics (`item.json`, `modifier.json`). Requested `Item_level` page resolves to general **Item** mechanics.

### 3.2 Rarity

Normal → magic → rare → unique (plus currency-like rarities). `rarity.json` documents the **10-tier unique rarity** system and **unidentified tier (Unid T2–T5)** ilvl culling on identify — important for loot simulation but secondary for combat MVP.

### 3.3 Modifiers

`modifier.json`:

- Prefix / suffix structure; **affix tiers** set min/max rolls.
- Crafting adds/removes/rerolls mods via currency (`crafting.json`).

### 3.4 Quality, runes, soul cores

- **Quality:** Weapon/armour/gem quality currencies (`quality.json`, `blacksmiths_whetstone.json`, `armourers_scrap.json`, `arcanists_etcher.json`).
- **Runes & soul cores:** Socketable augments; rune tiers Lesser → Greater → Perfect (`rune.json`, `soul_core.json`).
- **Salvage:** `salvage_bench.json` — destroy gear for quality currency + Artificer's Shards; returns sockets count, not socketed runes.

### 3.5 Flasks & charms

`flask.json`, `charm.json` — instant recovery / ward tools; charms as secondary defensive slots (read extracts for cooldown and charge rules).

### 3.6 Uniques

`unique_item.json` — special mod combinations and fixed sockets; respect corrupted/mirrored restrictions from `crafting.json`.

---

## 4. Crafting & currency

Sources: `crafting.json`, `currency_item.json`, orb pages, `essence.json`, `omen.json`, `vendor.json` (disenchanting), `salvage_bench.json`.

### 4.1 Crafting principles

`crafting.json`:

- Crafting manipulates **modifiers** on items (add / remove / reroll / upgrade rarity).
- **Corrupted** and **mirrored** items cannot use most currencies (runes/soul cores in rune sockets still allowed).
- **Rarity upgrade path** uses transmutation → augmentation → regal → exalted pipeline for magic/rare gearing.

### 4.2 Key currency behaviors (prototype checklist)

| Currency | PoE2 behavior | Local file |
|----------|---------------|------------|
| **Chaos Orb** | **Removes one random mod and adds one random mod** on rare items | `chaos_orb.json` |
| Transmutation | Normal → magic | `orb_of_transmutation.json` |
| Augmentation | Adds mod to magic | `orb_of_augmentation.json` |
| Regal | Magic → rare (+1 mod) | `regal_orb.json` |
| Exalted | Adds mod to rare (respects limits) | `exalted_orb.json` |
| Alchemy | Normal → rare | `orb_of_alchemy.json` |
| Vaal | Corrupts item (outcomes vary) | `vaal_orb.json` |
| Artificer's Orb | Adds equipment socket | `artificers_orb.json` |
| Essence | Guaranteed mod type | `essence.json` |
| Omens | Conditional crafting modifiers | `omen.json` |

**PoE1 contrast — Chaos Orb:** PoE1 Chaos rerolled **values** of rare mods (and later versions changed behavior); PoE2 explicitly **removes + adds** one mod each use (`chaos_orb.json` extract). Implement loot/crafting sims accordingly.

### 4.3 Disenchanting

Requested `Disenchanting` → `vendor.json`: caster/trinket vendors disenchant items into **currency shards** alongside gold sales.

### 4.4 Salvage bench

Unlocked Act 1 (`salvage_bench.json`); converts equipment to scraps/whetstones/etchers/shards per item class.

---

## 5. Classes & passives

Sources: `character_class.json`, `attribute.json`, `passive_skill_tree.json`, `ascendancy_class.json`.

### 5.1 Attributes

`attribute.json`:

| Attribute | Grants | Typical gear |
|-----------|--------|--------------|
| Strength | **+2 life** per point | Armour, melee |
| Dexterity | **+6 accuracy** per point | Evasion, ranged |
| Intelligence | **+2 mana** per point | Energy shield, spells |

### 5.2 Passive skill tree

`passive_skill_tree.json` — large graph; travel nodes +5 attributes (refund at half gold vs passives). Jewel sockets for modular bonuses.

### 5.3 Ascendancy

`ascendancy_class.json` — **8 ascendancy points** (4 trial tiers × 2); separate mini-tree from main passives. 26 ascendancies currently; 36 planned.

---

## 6. Campaign (Acts 1–3 focus)

Sources: `act.json`, `act_1.json`, `act_2.json`, `act_3.json`.

> Wiki `Campaign` resolves to **`act.json`**, which lists Acts 1–6 + endgame. MSF scope emphasizes **Acts 1–3** (Ogham → Vastiri → Utzaal/Aggorat).

### 6.1 Structure

- Acts partition quests, towns, NPCs, and act bosses (`act.json`).
- **Resistance penalty:** −10% per act after Act 1 (see §1.3).

### 6.2 Act 1 — Ogham

`act_1.json` — Clearfell Encampment hub; progression through Clearfell, Grelwood, Grim Tangle, tomb branches; boss line includes **Count Geonor** (also Citadel boss — see §7.5).

### 6.3 Act 2 — Vastiri

`act_2.json` — Ardura Caravan hub; **three parallel routes** must be cleared (area levels rise when other route bosses die); boss **Jamanra** at Halani Gates.

### 6.4 Act 3 — Aggorat / Utzaal

`act_3.json` — Ziggurat Encampment; present/past Utzaal; jungle and drowned city branches; sets up Vaal / Beast storyline for later acts.

---

## 7. Endgame mapping (primary focus)

Sources: `atlas_passive_tree.json`, `map_device.json`, `waystone.json`, `precursor_tablet.json`, encounter pages, `citadel.json`, `crisis_fragment.json`, `pinnacle_encounter.json`.

### 7.1 Atlas & map device

- **Map Device** unlocks after campaign → **Epilogue**; personal hideout device available (`map_device.json`).
- UI: pick Atlas node → place **waystone** in 2×2 grid + **Precursor Tablets** → **Traverse** opens portals (`map_device.json`).

**Revives / portals / tablets** (`map_device.json`):

| Waystone explicit mods | Portals | Respawn attempts | Max tablets |
|------------------------|---------|------------------|-------------|
| 0–1 | 6 | 5 | 1 |
| 2 | 5 | 4 | 1 |
| 3 | 4 | 3 | 2 |
| 4 | 3 | 2 | 2 |
| 5 | 2 | 1 | 2 |
| 6+ | 1 | 0 | 3 |

Failed maps can be re-opened with a new waystone but **lose encounters / powerful bosses**; **no tablets** on reattempts (`map_device.json`).

### 7.2 Waystones T1–T16

`waystone.json`:

- Tiers **1–16** set map **area level**, monster level, and loot level (`waystone.json` **Tiers** section).
- Craftable like other gear: up to **6 affixes** (3 prefix / 3 suffix), normal/magic/rare.
- Waystone mods apply as **map area modifiers** (difficulty + reward).
- **Revive count** on the stone itself: **6 portals at 0 mods → 0 at 6+ mods** (parallel to map_device table).
- **Corruption:** 25% ±1 tier (primary path to **Tier 16** from Tier 15), prefix/suffix locks, etc.
- **Reforging bench:** Combine **3 waystones same tier + rarity** → **+1 tier** waystone.

**PoE1 contrast:** Waystones replace traditional maps + scarabs with tiered stones + tablets; tier math is area-level driven (T1–T15 baseline grind, T16 via corruption).

### 7.3 Precursor tablets (“Towers”)

`precursor_tablet.json`:

- Tablets add **extra map mechanics** when slotted with a waystone in the Map Device.
- **Uses** consumed per placement (implicit uses remaining).
- **Count vs waystone mods:** 1 tablet (1–2 mods), 2 tablets (3–5 mods), 3 tablets (6+ mods); **4th tablet** possible on City maps with **Industrial Improvements** atlas notable.
- Duplicate tablet types **stack intensity** (more spawns or larger encounters).

Prototype: treat tablets as **encounter mutators** keyed off waystone affix count.

### 7.4 Atlas passive tree

`atlas_passive_tree.json`:

- **Main tree** points from Ancient Modifier map bosses → **Precursor Relay** interactions; fortress maps grant extra points.
- **Side trees** per mechanic (Breach, Ritual, etc.) via hub-adjacent content.
- **Pinnacle bosses:** +3 points each to their tree (Expedition exception: bosses grant points individually, up to 6 each).
- **No respec** — points permanent; keystones offer selectable bonuses.

Requested `Atlas_of_Worlds` resolves here (PoE2 naming: **Atlas Passive Tree**).

### 7.5 Citadels & Crisis Fragments

`citadel.json`, `crisis_fragment.json`:

| Citadel | Boss | Fragment role |
|---------|------|-----------------|
| The Iron Citadel | Count Geonor | Crisis fragment |
| The Copper Citadel | Jamanra, the Abomination | Crisis fragment |
| The Stone Citadel | Doryani, Royal Thaumaturge | Crisis fragment |

Three **Crisis Fragments** combine to access **Arbiter of Ash** at the Burning Monolith (`crisis_fragment.json`). Waystone drop quantity stats affect fragment drops.

### 7.6 Map encounters (content hooks)

**Breach** — `breach.json`  
Unstable breaches expand with a dual-bar timer; fill light bar by kills before collapse. Strongholds add Hive / Fortress layers.

**Ritual** — `ritual.json`  
Default **3 altars** per zone (+sources add more); revive killed monsters in circle; darkness blocks exit until cleared. Preview in Act 1 (Hunting Grounds / Freythorn).

**Delirium** — `delirium.json`  
Mirror at start spreads fog; deeper fog → stronger rewards (liquid emotions); fracturing mirrors spawn packs.

**Expedition** — `expedition.json`  
Detonator + explosive placement around markers/remnants; logbooks for island expeditions; Act 4+ content.

**Pinnacle encounters** — `pinnacle_encounter.json`  
Top-tier scripted bosses (wiki page resolved from `Pinnacle_boss`); tie into atlas point spikes.

---

## 8. Implementation notes for Godot 4.7.2

Suggested simulation layers for `build/` (post-plan approval):

1. **Hit resolver:** damage types → conversion → modifiers → resist/pen/armour/evasion.
2. **Ailment processor:** threshold vs static poison/bleed.
3. **Spirit reservation** manager tied to buff/minion/trigger state.
4. **Crafting bench** state machine mirroring Chaos Orb remove+add behavior.
5. **Map run coordinator:** waystone tier → area level; tablet slots vs affix count; portal/respawn budget.

---

## 9. Reference index by subsystem

| Subsystem | Count | Manifest category key |
|-----------|-------|------------------------|
| Damage & combat | 20 | `damage_combat` |
| Gems & spirit | 6 | `gems_spirit` |
| Equipment | 10 | `equipment_affixes` |
| Crafting | 17 | `crafting` |
| Classes | 4 | `classes_passives` |
| Campaign | 4 | `campaign` |
| Endgame | 12 | `endgame_mapping` |

Re-fetch locally:

```bash
python3 scripts/fetch_poe2_wiki.py
```

---

## 10. PoE2 vs PoE1 quick reference

| Mechanic | PoE2 (this digest) | PoE1 (legacy) |
|----------|-------------------|---------------|
| Damage conversion | No type order; scales on **final type only** | Fixed conversion order; hybrid scaling |
| Armour | `DR = A/(A+10×D)` | Different formula/constants |
| Chaos on rares | Remove 1 mod, add 1 mod | Historically reroll-focused |
| Support gems | 1 per category; global spirit-support uniqueness | Duplicate supports allowed on different links |
| Sockets on skills | Jeweller sets 2→5 support sockets | Linked color sockets |
| Defence button | Dodge roll i-frames | Evasion dodge chance / spell dodge |
| Maps | Waystones T1–16 + tablets | Map device + maps + scarabs |
| Spirit | Reservation resource for permanents | Aura mana reservation dominates |

---

*Generated for MSF-153 Stage 1. Verify against live wiki when balancing patches ship.*