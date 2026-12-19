extends Node
## Autoload facade over DataPackLoader (game + tests).

const _PackLoader = preload("res://src/data/data_pack_loader.gd")

var _loader: RefCounted = _PackLoader.new()


func is_loaded() -> bool:
	return _loader.loaded


func _ready() -> void:
	reload()


func reload() -> void:
	_loader = _PackLoader.new()
	_loader.load_all()


func get_character_class(id: String) -> Dictionary:
	return _loader.get_character_class(id)


func get_skill_gem(id: String) -> Dictionary:
	return _loader.skill_gems_by_id.get(id, {})


func get_support_gem(id: String) -> Dictionary:
	return _loader.support_gems_by_id.get(id, {})


func get_passive_node(id: String) -> Dictionary:
	return _loader.passive_nodes_by_id.get(id, {})


func get_ascendancy(id: String) -> Dictionary:
	return _loader.ascendancies_by_id.get(id, {})


# Property proxies for indexing
var classes_by_id: Dictionary:
	get: return _loader.classes_by_id

var skill_gems_by_id: Dictionary:
	get: return _loader.skill_gems_by_id

var support_gems_by_id: Dictionary:
	get: return _loader.support_gems_by_id

var spirit_gems_by_id: Dictionary:
	get: return _loader.spirit_gems_by_id

var passive_nodes_by_id: Dictionary:
	get: return _loader.passive_nodes_by_id

var ascendancies_by_id: Dictionary:
	get: return _loader.ascendancies_by_id

var base_items_by_id: Dictionary:
	get: return _loader.base_items_by_id

var affixes_by_id: Dictionary:
	get: return _loader.affixes_by_id

var affix_prefixes: Array:
	get: return _loader.affix_prefixes

var affix_suffixes: Array:
	get: return _loader.affix_suffixes

var uniques_by_id: Dictionary:
	get: return _loader.uniques_by_id

var currencies_by_id: Dictionary:
	get: return _loader.currencies_by_id

var essences_by_id: Dictionary:
	get: return _loader.essences_by_id

var omens_by_id: Dictionary:
	get: return _loader.omens_by_id

var runes_by_id: Dictionary:
	get: return _loader.runes_by_id

var soul_cores_by_id: Dictionary:
	get: return _loader.soul_cores_by_id

var flask_defs_by_id: Dictionary:
	get: return _loader.flask_defs_by_id

var charm_defs_by_id: Dictionary:
	get: return _loader.charm_defs_by_id

var zones_by_id: Dictionary:
	get: return _loader.zones_by_id

var zone_order: Array[String]:
	get: return _loader.zone_order

var campaign_acts: Dictionary:
	get: return _loader.campaign_acts

var xp_to_next: Array[int]:
	get: return _loader.xp_to_next

var bosses_by_id: Dictionary:
	get: return _loader.bosses_by_id

var pack_archetypes_by_id: Dictionary:
	get: return _loader.pack_archetypes_by_id

var spawn_tables: Dictionary:
	get: return _loader.spawn_tables

var waystone_tiers_by_tier: Dictionary:
	get: return _loader.waystone_tiers_by_tier

var waystone_mods_config: Dictionary:
	get: return _loader.waystone_mods_config

var precursor_tablets_by_id: Dictionary:
	get: return _loader.precursor_tablets_by_id

var atlas_passive_nodes_by_id: Dictionary:
	get: return _loader.atlas_passive_nodes_by_id

var atlas_passive_config: Dictionary:
	get: return _loader.atlas_passive_config

var endgame_mechanics: Dictionary:
	get: return _loader.endgame_mechanics


func get_base_item(id: String) -> Dictionary:
	return _loader.get_base_item(id)


func get_affix(id: String) -> Dictionary:
	return _loader.get_affix(id)


func get_unique(id: String) -> Dictionary:
	return _loader.get_unique(id)


func get_currency(id: String) -> Dictionary:
	return _loader.get_currency(id)


func get_essence(id: String) -> Dictionary:
	return _loader.get_essence(id)


func get_omen(id: String) -> Dictionary:
	return _loader.get_omen(id)


func get_rune(id: String) -> Dictionary:
	return _loader.get_rune(id)


func get_soul_core(id: String) -> Dictionary:
	return _loader.get_soul_core(id)


func get_zone(id: String) -> Dictionary:
	return _loader.get_zone(id)


func get_monster(id: String) -> Dictionary:
	return _loader.get_monster(id)


func get_boss(id: String) -> Dictionary:
	return _loader.get_boss(id)


func get_spawn_table(table_id: String) -> Array:
	return _loader.get_spawn_table(table_id)


func get_waystone_tier(tier: int) -> Dictionary:
	return _loader.get_waystone_tier(tier)


func get_precursor_tablet(id: String) -> Dictionary:
	return _loader.get_precursor_tablet(id)


func get_atlas_passive_node(id: String) -> Dictionary:
	return _loader.get_atlas_passive_node(id)


func get_endgame_config(section: String) -> Dictionary:
	return _loader.get_endgame_config(section)