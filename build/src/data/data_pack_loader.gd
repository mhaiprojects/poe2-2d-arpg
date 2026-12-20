extends RefCounted
class_name DataPackLoader

const DATA_FILES: Array[String] = [
	"classes.json",
	"gems.json",
	"passives.json",
	"base_items.json",
	"affixes.json",
	"uniques.json",
	"runes_cores.json",
	"flasks_charms.json",
	"currencies.json",
	"campaign_acts.json",
	"monsters.json",
	"waystone_mods.json",
	"precursor_tablets.json",
	"atlas_passives.json",
	"endgame_mechanics.json",
	"ascendancy_trials.json",
	"pinnacle_bosses.json",
	"world_encounters.json",
]

var classes_by_id: Dictionary = {}
var skill_gems_by_id: Dictionary = {}
var support_gems_by_id: Dictionary = {}
var spirit_gems_by_id: Dictionary = {}
var passive_nodes_by_id: Dictionary = {}
var ascendancies_by_id: Dictionary = {}

var base_items_by_id: Dictionary = {}
var affixes_by_id: Dictionary = {}
var affix_prefixes: Array[Dictionary] = []
var affix_suffixes: Array[Dictionary] = []
var uniques_by_id: Dictionary = {}
var runes_by_id: Dictionary = {}
var soul_cores_by_id: Dictionary = {}
var flask_defs_by_id: Dictionary = {}
var charm_defs_by_id: Dictionary = {}
var currencies_by_id: Dictionary = {}
var essences_by_id: Dictionary = {}
var omens_by_id: Dictionary = {}

var campaign_acts: Dictionary = {}
var zones_by_id: Dictionary = {}
var zone_order: Array[String] = []
var xp_to_next: Array[int] = []
var quests_by_id: Dictionary = {}

var monsters_by_id: Dictionary = {}
var pack_archetypes_by_id: Dictionary = {}
var spawn_tables: Dictionary = {}
var bosses_by_id: Dictionary = {}
var kill_xp_by_monster_level: Dictionary = {}
var monster_level_curve: Dictionary = {}

var waystone_tiers_by_tier: Dictionary = {}
var waystone_prefixes: Array[Dictionary] = []
var waystone_suffixes: Array[Dictionary] = []
var waystone_mods_config: Dictionary = {}
var precursor_tablets_by_id: Dictionary = {}
var atlas_passive_nodes_by_id: Dictionary = {}
var atlas_passive_config: Dictionary = {}
var endgame_mechanics: Dictionary = {}
var ascendancy_trials_by_id: Dictionary = {}
var pinnacle_bosses_by_id: Dictionary = {}
var world_encounters: Dictionary = {}

var loaded: bool = false


func load_all() -> void:
	_reset_indices()
	for rel_path in DATA_FILES:
		_load_pack(rel_path)
	_post_validate_items()
	loaded = true


func _reset_indices() -> void:
	classes_by_id.clear()
	skill_gems_by_id.clear()
	support_gems_by_id.clear()
	spirit_gems_by_id.clear()
	passive_nodes_by_id.clear()
	ascendancies_by_id.clear()
	base_items_by_id.clear()
	affixes_by_id.clear()
	affix_prefixes.clear()
	affix_suffixes.clear()
	uniques_by_id.clear()
	runes_by_id.clear()
	soul_cores_by_id.clear()
	flask_defs_by_id.clear()
	charm_defs_by_id.clear()
	currencies_by_id.clear()
	essences_by_id.clear()
	omens_by_id.clear()
	campaign_acts.clear()
	zones_by_id.clear()
	zone_order.clear()
	xp_to_next.clear()
	quests_by_id.clear()
	monsters_by_id.clear()
	pack_archetypes_by_id.clear()
	spawn_tables.clear()
	bosses_by_id.clear()
	kill_xp_by_monster_level.clear()
	monster_level_curve.clear()
	waystone_tiers_by_tier.clear()
	waystone_prefixes.clear()
	waystone_suffixes.clear()
	waystone_mods_config.clear()
	precursor_tablets_by_id.clear()
	atlas_passive_nodes_by_id.clear()
	atlas_passive_config.clear()
	endgame_mechanics.clear()
	ascendancy_trials_by_id.clear()
	pinnacle_bosses_by_id.clear()
	world_encounters.clear()


func _load_pack(rel_path: String) -> void:
	var path := "res://data/%s" % rel_path
	var data: Variant = _parse_json_file(path)
	if data.is_empty():
		loaded = false
		return
	_validate_schema_version(data, path)
	match rel_path:
		"classes.json":
			_index_classes(data)
		"gems.json":
			_index_gems(data)
		"passives.json":
			_index_passives(data)
		"base_items.json":
			_index_base_items(data)
		"affixes.json":
			_index_affixes(data)
		"uniques.json":
			_index_uniques(data)
		"runes_cores.json":
			_index_runes_cores(data)
		"flasks_charms.json":
			_index_flasks_charms(data)
		"currencies.json":
			_index_currencies(data)
		"campaign_acts.json":
			_index_campaign_acts(data)
		"monsters.json":
			_index_monsters(data)
		"waystone_mods.json":
			_index_waystone_mods(data)
		"precursor_tablets.json":
			_index_precursor_tablets(data)
		"atlas_passives.json":
			_index_atlas_passives(data)
		"endgame_mechanics.json":
			_index_endgame_mechanics(data)
		"ascendancy_trials.json":
			_index_ascendancy_trials(data)
		"pinnacle_bosses.json":
			_index_pinnacle_bosses(data)
		"world_encounters.json":
			_index_world_encounters(data)
		_:
			push_error("Unknown data pack: %s" % rel_path)


func _parse_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON root must be object: %s" % path)
		return {}
	return parsed


func _validate_schema_version(data: Dictionary, path: String) -> void:
	if not data.has("schema_version"):
		push_error("%s missing schema_version" % path)
	elif int(data["schema_version"]) != 1:
		push_error("%s unsupported schema_version" % path)


func _index_classes(data: Dictionary) -> void:
	for entry: Variant in data.get("classes", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = entry
		_require_keys(c, ["id", "display_name", "primary_attribute", "start_node_id"], "class")
		classes_by_id[String(c["id"])] = c


func _index_gems(data: Dictionary) -> void:
	for gem: Variant in data.get("skill_gems", []):
		var g: Dictionary = gem
		_require_keys(g, ["id", "display_name", "mana_cost"], "skill_gem")
		skill_gems_by_id[String(g["id"])] = g
	for gem: Variant in data.get("support_gems", []):
		var g: Dictionary = gem
		_require_keys(g, ["id", "category", "rank"], "support_gem")
		support_gems_by_id[String(g["id"])] = g
	for gem: Variant in data.get("spirit_gems", []):
		var g: Dictionary = gem
		_require_keys(g, ["id", "spirit_reserve"], "spirit_gem")
		spirit_gems_by_id[String(g["id"])] = g


func _index_passives(data: Dictionary) -> void:
	for node: Variant in data.get("nodes", []):
		var n: Dictionary = node
		_require_keys(n, ["id", "type", "neighbors"], "passive_node")
		passive_nodes_by_id[String(n["id"])] = n
	for asc: Variant in data.get("ascendancies", []):
		var a: Dictionary = asc
		_require_keys(a, ["id", "class_id", "nodes"], "ascendancy")
		ascendancies_by_id[String(a["id"])] = a


func _index_base_items(data: Dictionary) -> void:
	for entry: Variant in data.get("bases", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var b: Dictionary = entry
		_require_keys(b, ["id", "slot", "tags", "req_level", "base_stats"], "base_item")
		base_items_by_id[String(b["id"])] = b


func _index_affixes(data: Dictionary) -> void:
	for entry: Variant in data.get("prefixes", []):
		var a: Dictionary = entry
		_require_keys(a, ["id", "group", "tier", "ilvl_min", "weight", "tags_required", "stats"], "affix_prefix")
		affixes_by_id[String(a["id"])] = a
		affix_prefixes.append(a)
	for entry: Variant in data.get("suffixes", []):
		var a: Dictionary = entry
		_require_keys(a, ["id", "group", "tier", "ilvl_min", "weight", "tags_required", "stats"], "affix_suffix")
		affixes_by_id[String(a["id"])] = a
		affix_suffixes.append(a)


func _index_uniques(data: Dictionary) -> void:
	for entry: Variant in data.get("uniques", []):
		var u: Dictionary = entry
		_require_keys(u, ["id", "base_id", "drop_weight", "mods"], "unique")
		var base_id := String(u["base_id"])
		if not base_items_by_id.has(base_id):
			push_error("Unique %s references unknown base %s" % [u["id"], base_id])
		uniques_by_id[String(u["id"])] = u


func _index_runes_cores(data: Dictionary) -> void:
	for entry: Variant in data.get("runes", []):
		var r: Dictionary = entry
		_require_keys(r, ["id", "tier", "stats"], "rune")
		runes_by_id[String(r["id"])] = r
	for entry: Variant in data.get("soul_cores", []):
		var s: Dictionary = entry
		_require_keys(s, ["id", "stats"], "soul_core")
		soul_cores_by_id[String(s["id"])] = s


func _index_flasks_charms(data: Dictionary) -> void:
	for entry: Variant in data.get("flasks", []):
		var f: Dictionary = entry
		_require_keys(f, ["id", "flask_type", "max_charges", "charges_per_use"], "flask_def")
		flask_defs_by_id[String(f["id"])] = f
	for entry: Variant in data.get("charms", []):
		var c: Dictionary = entry
		_require_keys(c, ["id", "charm_type", "max_charges", "charges_per_use", "trigger"], "charm_def")
		charm_defs_by_id[String(c["id"])] = c


func _index_currencies(data: Dictionary) -> void:
	for entry: Variant in data.get("currencies", []):
		var c: Dictionary = entry
		_require_keys(c, ["id", "display_name", "tags"], "currency")
		currencies_by_id[String(c["id"])] = c
	for entry: Variant in data.get("essences", []):
		var e: Dictionary = entry
		_require_keys(e, ["id", "tier", "guarantees_group", "valid_item_tags"], "essence")
		essences_by_id[String(e["id"])] = e
	for entry: Variant in data.get("omens", []):
		var o: Dictionary = entry
		_require_keys(o, ["id", "display_name", "trigger", "effect_id"], "omen")
		omens_by_id[String(o["id"])] = o


func _index_campaign_acts(data: Dictionary) -> void:
	_require_keys(data, ["id", "acts", "zone_order", "xp_to_next"], "campaign_acts")
	campaign_acts = data
	for n: Variant in data.get("xp_to_next", []):
		xp_to_next.append(int(n))
	for zid: Variant in data.get("zone_order", []):
		zone_order.append(String(zid))
	for act_entry: Variant in data.get("acts", []):
		if typeof(act_entry) != TYPE_DICTIONARY:
			continue
		var act: Dictionary = act_entry
		_require_keys(act, ["id", "zones", "quests"], "act")
		for zone: Variant in act.get("zones", []):
			var zn: Dictionary = zone
			_require_keys(zn, ["id", "display_name", "area_level", "biome"], "zone")
			zones_by_id[String(zn["id"])] = zn
		for quest: Variant in act.get("quests", []):
			var q: Dictionary = quest
			_require_keys(q, ["id", "stages"], "quest")
			quests_by_id[String(q["id"])] = q
	if zones_by_id.size() != 9:
		push_error("Expected 9 campaign zones, got %d" % zones_by_id.size())


func _index_monsters(data: Dictionary) -> void:
	_require_keys(data, ["pack_archetypes", "bosses", "spawn_tables"], "monsters")
	for arch: Variant in data.get("pack_archetypes", []):
		var a: Dictionary = arch
		_require_keys(a, ["id", "rarity", "ai", "base_stats"], "pack_archetype")
		var aid := String(a["id"])
		pack_archetypes_by_id[aid] = a
		monsters_by_id[aid] = a
	for boss: Variant in data.get("bosses", []):
		var b: Dictionary = boss
		_require_keys(b, ["id", "is_boss", "phases", "base_life"], "boss")
		var bid := String(b["id"])
		bosses_by_id[bid] = b
		monsters_by_id[bid] = b
	for table_id: Variant in data.get("spawn_tables", {}).keys():
		spawn_tables[String(table_id)] = data["spawn_tables"][table_id]
	monster_level_curve = data.get("level_curve", {})
	for lvl: Variant in data.get("kill_xp_by_monster_level", {}).keys():
		kill_xp_by_monster_level[int(lvl)] = int(data["kill_xp_by_monster_level"][lvl])
	if bosses_by_id.size() < 3:
		push_error("Expected 3 act bosses")


func _index_waystone_mods(data: Dictionary) -> void:
	_require_keys(data, ["tier_table", "prefixes", "suffixes"], "waystone_mods")
	waystone_mods_config = data
	for row: Variant in data.get("tier_table", []):
		var r: Dictionary = row
		_require_keys(r, ["tier", "area_level", "monster_level"], "waystone_tier")
		waystone_tiers_by_tier[int(r["tier"])] = r
	if waystone_tiers_by_tier.size() != 15:
		push_error("Expected 15 waystone tiers, got %d" % waystone_tiers_by_tier.size())
	for entry: Variant in data.get("prefixes", []):
		var a: Dictionary = entry
		_require_keys(a, ["id", "group", "weight", "stats"], "waystone_prefix")
		affixes_by_id[String(a["id"])] = a
		waystone_prefixes.append(a)
		affix_prefixes.append(a)
	for entry: Variant in data.get("suffixes", []):
		var a: Dictionary = entry
		_require_keys(a, ["id", "group", "weight", "stats"], "waystone_suffix")
		affixes_by_id[String(a["id"])] = a
		waystone_suffixes.append(a)
		affix_suffixes.append(a)


func _index_precursor_tablets(data: Dictionary) -> void:
	_require_keys(data, ["tablets", "irradiation_radius"], "precursor_tablets")
	for tab: Variant in data.get("tablets", []):
		var t: Dictionary = tab
		_require_keys(t, ["id", "tablet_type", "radius", "node_buffs"], "tablet")
		precursor_tablets_by_id[String(t["id"])] = t


func _index_atlas_passives(data: Dictionary) -> void:
	_require_keys(data, ["nodes", "branches"], "atlas_passives")
	atlas_passive_config = data
	for node: Variant in data.get("nodes", []):
		var n: Dictionary = node
		_require_keys(n, ["id", "branch", "neighbors", "stats"], "atlas_passive_node")
		atlas_passive_nodes_by_id[String(n["id"])] = n
	if atlas_passive_nodes_by_id.size() < 20:
		push_error("Expected 20+ atlas passive nodes, got %d" % atlas_passive_nodes_by_id.size())


func _index_endgame_mechanics(data: Dictionary) -> void:
	_require_keys(data, ["breach", "ritual", "delirium", "expedition", "citadels", "pinnacle"], "endgame_mechanics")
	endgame_mechanics = data


func _index_ascendancy_trials(data: Dictionary) -> void:
	for entry: Variant in data.get("trials", []):
		var t: Dictionary = entry
		_require_keys(t, ["id", "display_name", "type"], "ascendancy_trial")
		ascendancy_trials_by_id[String(t["id"])] = t


func _index_pinnacle_bosses(data: Dictionary) -> void:
	for entry: Variant in data.get("pinnacle_bosses", []):
		var b: Dictionary = entry
		_require_keys(b, ["id", "display_name", "mechanic_tag", "atlas_boss_passive_points"], "pinnacle_boss")
		pinnacle_bosses_by_id[String(b["id"])] = b


func _index_world_encounters(data: Dictionary) -> void:
	_require_keys(data, ["shrines", "strongboxes"], "world_encounters")
	world_encounters = data
	for shrine: Variant in data.get("shrines", []):
		var s: Dictionary = shrine
		_require_keys(s, ["id", "buff_id", "duration_sec"], "shrine")
	for box: Variant in data.get("strongboxes", []):
		var bx: Dictionary = box
		_require_keys(bx, ["id", "extra_loot_rolls"], "strongbox")


func _post_validate_items() -> void:
	if uniques_by_id.size() < 10:
		push_error("Expected at least 10 uniques, got %d" % uniques_by_id.size())
	if base_items_by_id.size() < 10:
		push_error("Expected base item coverage, got %d" % base_items_by_id.size())
	if zones_by_id.size() != 9:
		push_error("Campaign zone validation failed: %d" % zones_by_id.size())
	if waystone_tiers_by_tier.size() != 15:
		push_error("Waystone tier validation failed: %d" % waystone_tiers_by_tier.size())


func _require_keys(dict: Dictionary, keys: Array, label: String) -> void:
	for k: Variant in keys:
		if not dict.has(k):
			push_error("%s entry missing key: %s" % [label, str(k)])


func get_character_class(id: String) -> Dictionary:
	return classes_by_id.get(id, {})


func get_base_item(id: String) -> Dictionary:
	return base_items_by_id.get(id, {})


func get_affix(id: String) -> Dictionary:
	return affixes_by_id.get(id, {})


func get_unique(id: String) -> Dictionary:
	return uniques_by_id.get(id, {})


func get_currency(id: String) -> Dictionary:
	return currencies_by_id.get(id, {})


func get_essence(id: String) -> Dictionary:
	return essences_by_id.get(id, {})


func get_omen(id: String) -> Dictionary:
	return omens_by_id.get(id, {})


func get_rune(id: String) -> Dictionary:
	return runes_by_id.get(id, {})


func get_soul_core(id: String) -> Dictionary:
	return soul_cores_by_id.get(id, {})


func get_zone(id: String) -> Dictionary:
	return zones_by_id.get(id, {})


func get_monster(id: String) -> Dictionary:
	return monsters_by_id.get(id, {})


func get_boss(id: String) -> Dictionary:
	return bosses_by_id.get(id, {})


func get_spawn_table(table_id: String) -> Array:
	return spawn_tables.get(table_id, [])


func get_waystone_tier(tier: int) -> Dictionary:
	return waystone_tiers_by_tier.get(tier, {})


func get_precursor_tablet(id: String) -> Dictionary:
	return precursor_tablets_by_id.get(id, {})


func get_atlas_passive_node(id: String) -> Dictionary:
	return atlas_passive_nodes_by_id.get(id, {})


func get_endgame_config(section: String) -> Dictionary:
	var val: Variant = endgame_mechanics.get(section, {})
	return val if typeof(val) == TYPE_DICTIONARY else {}