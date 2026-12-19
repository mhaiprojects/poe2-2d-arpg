extends RefCounted
class_name WaystoneInstance

const _Item = preload("res://src/items/item_instance.gd")
const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")

const MAP_STAT_KEYS: Array[String] = [
	"pack_size_pct",
	"item_rarity_pct",
	"waystone_drop_pct",
	"monster_life_pct",
	"monster_damage_pct",
	"monster_res_bonus",
	"monster_speed_pct",
	"ailment_chance_pct",
]


static func create(loader: RefCounted, tier: int, rarity: int = _Item.Rarity.NORMAL) -> RefCounted:
	var tier_row: Dictionary = loader.get_waystone_tier(tier)
	var ilvl: int = int(tier_row.get("ilvl", 67 + tier))
	var item: RefCounted = load("res://src/items/item_factory.gd").from_base(loader, "waystone_t1", ilvl)
	item.rarity = rarity
	item.waystone = {
		"map_tier": clampi(tier, 1, 15),
		"area_level": int(tier_row.get("area_level", 67 + tier)),
		"monster_level": int(tier_row.get("monster_level", 50 + tier)),
	}
	return item


static func map_tier(item: RefCounted) -> int:
	return clampi(int(item.waystone.get("map_tier", 1)), 1, 15)


static func explicit_mod_count(item: RefCounted, loader: RefCounted) -> int:
	return item.total_mod_count(loader)


static func compute_map_modifiers(item: RefCounted, loader: RefCounted) -> Dictionary:
	var out: Dictionary = {}
	for key in MAP_STAT_KEYS:
		out[key] = 0.0
	var tier: int = map_tier(item)
	var scaling: Dictionary = loader.waystone_mods_config.get("tier_monster_scaling", {})
	out["monster_life_pct"] += float(tier - 1) * float(scaling.get("life_pct_per_tier", 8.0))
	out["monster_damage_pct"] += float(tier - 1) * float(scaling.get("damage_pct_per_tier", 6.0))
	out["monster_res_bonus"] += float(tier - 1) * float(scaling.get("resist_bonus_per_tier", 2.0))
	for mod: Dictionary in item.mods:
		var values: Dictionary = mod.get("values", {})
		for stat: Variant in values:
			var sk := String(stat)
			if sk in MAP_STAT_KEYS:
				out[sk] = float(out.get(sk, 0.0)) + float(values[stat])
	return out


static func apply_crafted_currency(item: RefCounted, loader: RefCounted, currency_id: String, seed: int = 0) -> Dictionary:
	var engine: RefCounted = _Craft.new(loader, seed)
	return engine.apply_currency(item, currency_id)


static func sustain_drop_chance(item: RefCounted, loader: RefCounted, atlas_bonus: float = 0.0) -> float:
	var mods: Dictionary = compute_map_modifiers(item, loader)
	var tier: int = map_tier(item)
	var suffix: float = float(mods.get("waystone_drop_pct", 0.0)) / 100.0
	var base: float = 1.0 - 0.04 * float(tier - 1) + suffix + atlas_bonus
	return clampf(base, 0.15, 1.0)


static func portal_limits(item: RefCounted, loader: RefCounted) -> Dictionary:
	var explicit: int = explicit_mod_count(item, loader)
	var table: Array = loader.endgame_mechanics.get("map_device", {}).get("portal_table", [])
	for row: Variant in table:
		var r: Dictionary = row
		var mn := int(r.get("explicit_mods_min", 0))
		var mx := int(r.get("explicit_mods_max", 99))
		if explicit >= mn and explicit <= mx:
			return {
				"portals": int(r.get("portals", 6)),
				"respawns": int(r.get("respawns", 5)),
				"max_tablets": int(r.get("max_tablets", 1)),
			}
	return { "portals": 6, "respawns": 5, "max_tablets": 1 }