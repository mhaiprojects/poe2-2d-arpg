extends RefCounted
class_name CharacterSheet

var class_id: String = ""
var strength: int = 0
var dexterity: int = 0
var intelligence: int = 0
var max_life: float = 0.0
var max_mana: float = 0.0
var max_energy_shield: float = 0.0
var accuracy: float = 0.0
var evasion: float = 0.0

var ascendancy_id: String = ""
var ascendancy_points: int = 0
var allocated_ascendancy_nodes: Array[String] = []


static func from_class_def(class_def: Dictionary) -> CharacterSheet:
	var s: CharacterSheet = CharacterSheet.new()
	s.class_id = String(class_def.get("id", ""))
	var stats: Dictionary = class_def.get("base_stats", {})
	s.strength = int(stats.get("strength", 0))
	s.dexterity = int(stats.get("dexterity", 0))
	s.intelligence = int(stats.get("intelligence", 0))
	s.max_life = float(stats.get("max_life", 0))
	s.max_mana = float(stats.get("max_mana", 0))
	s.max_energy_shield = float(stats.get("max_energy_shield", 0))
	s.accuracy = float(stats.get("accuracy", 0))
	s.evasion = float(stats.get("evasion", 0))
	return s


func sync_ascendancy_from_passives(passives: RefCounted) -> void:
	if passives == null:
		return
	ascendancy_id = String(passives.ascendancy_id)
	ascendancy_points = int(passives.ascendancy_points_available)
	allocated_ascendancy_nodes.clear()
	for nid: Variant in passives.ascendancy_allocated:
		allocated_ascendancy_nodes.append(String(nid))


func select_ascendancy(class_id: String, asc_id: String, passives: RefCounted) -> bool:
	if passives == null or not passives.has_method("select_ascendancy"):
		return false
	if not passives.call("select_ascendancy", class_id, asc_id):
		return false
	sync_ascendancy_from_passives(passives)
	return true


func allocate_ascendancy_node(node_id: String, passives: RefCounted) -> bool:
	if passives == null or not passives.has_method("allocate_ascendancy"):
		return false
	if not passives.call("allocate_ascendancy", node_id):
		return false
	sync_ascendancy_from_passives(passives)
	return true


func combat_stat_aggregator(passives: RefCounted, extra: Dictionary = {}) -> RefCounted:
	const _StatAggregator = preload("res://src/combat/stat_aggregator.gd")
	if passives != null and passives.has_method("build_stat_aggregator"):
		return passives.call("build_stat_aggregator", extra)
	var agg: RefCounted = _StatAggregator.new()
	agg.merge(extra)
	return agg


static func life_per_strength() -> int:
	return 2


static func accuracy_per_dexterity() -> int:
	return 6


static func mana_per_intelligence() -> int:
	return 2