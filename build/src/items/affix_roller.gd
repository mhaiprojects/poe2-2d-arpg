extends RefCounted
class_name AffixRoller

const _PackLoader = preload("res://src/data/data_pack_loader.gd")

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _loader: DataPackLoader


func _init(loader: DataPackLoader = null, seed: int = 0) -> void:
	_loader = loader if loader != null else _PackLoader.new()
	if not _loader.loaded:
		_loader.load_all()
	_rng.seed = seed


func roll_value_for_stat(stat_def: Dictionary) -> float:
	var lo := float(stat_def.get("min", 0))
	var hi := float(stat_def.get("max", lo))
	if hi <= lo:
		return lo
	return float(_rng.randi_range(int(lo), int(hi)))


func build_mod_from_affix(affix: Dictionary) -> Dictionary:
	var values: Dictionary = {}
	for stat_def: Variant in affix.get("stats", []):
		var sd: Dictionary = stat_def
		var stat_id := String(sd.get("stat", ""))
		if stat_id.is_empty():
			continue
		if sd.has("min"):
			values[stat_id] = roll_value_for_stat(sd)
		else:
			values[stat_id] = float(sd.get("value", 0))
	return {
		"affix_id": String(affix["id"]),
		"tier": int(affix.get("tier", 1)),
		"values": values,
	}


func is_prefix(affix_id: String) -> bool:
	for a: Dictionary in _loader.affix_prefixes:
		if String(a["id"]) == affix_id:
			return true
	return false


func eligible_affixes(item_tags: Array, ilvl: int, prefixes: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var source: Array = _loader.affix_prefixes if prefixes else _loader.affix_suffixes
	for entry: Variant in source:
		var a: Dictionary = entry
		if int(a.get("ilvl_min", 0)) > ilvl:
			continue
		var tags_req: Array = a.get("tags_required", [])
		if not _tags_match(item_tags, tags_req):
			continue
		pool.append(a)
	return pool


func _tags_match(item_tags: Array, required: Array) -> bool:
	for t: Variant in required:
		if String(t) in item_tags:
			return true
	return required.is_empty()


func pick_weighted(pool: Array[Dictionary], blocked_groups: Array[String]) -> Dictionary:
	var total := 0
	var candidates: Array[Dictionary] = []
	for a: Dictionary in pool:
		if String(a.get("group", "")) in blocked_groups:
			continue
		var w := int(a.get("weight", 1))
		if w <= 0:
			continue
		total += w
		candidates.append(a)
	if total == 0 or candidates.is_empty():
		return {}
	var roll := _rng.randi_range(1, total)
	var acc := 0
	for a: Dictionary in candidates:
		acc += int(a.get("weight", 1))
		if roll <= acc:
			return a
	return candidates.back()


func roll_mod(item_tags: Array, ilvl: int, want_prefix: bool, blocked_groups: Array[String]) -> Dictionary:
	var pool := eligible_affixes(item_tags, ilvl, want_prefix)
	var picked := pick_weighted(pool, blocked_groups)
	if picked.is_empty():
		return {}
	return build_mod_from_affix(picked)