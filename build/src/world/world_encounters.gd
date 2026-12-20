extends RefCounted
class_name WorldEncounters

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Loot = preload("res://src/loot/loot_generator.gd")

var _loader: RefCounted
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(loader: RefCounted = null, seed: int = 0) -> void:
	_loader = loader if loader != null else _Loader.new()
	if not _loader.loaded:
		_loader.load_all()
	rng.seed = seed


func shrine_defs() -> Array:
	return _loader.world_encounters.get("shrines", [])


func strongbox_defs() -> Array:
	return _loader.world_encounters.get("strongboxes", [])


func roll_shrine_for_zone(zone_id: String, zone_seed: int) -> Dictionary:
	var shrines: Array = shrine_defs()
	if shrines.is_empty():
		return {}
	var local := RandomNumberGenerator.new()
	local.seed = hash("%s_shrine_%d" % [zone_id, zone_seed])
	var pick: Dictionary = shrines[local.randi_range(0, shrines.size() - 1)]
	return pick.duplicate(true)


func activate_shrine(shrine_def: Dictionary) -> Dictionary:
	if shrine_def.is_empty():
		return { "ok": false }
	return {
		"ok": true,
		"buff_id": String(shrine_def.get("buff_id", "")),
		"buff_value": float(shrine_def.get("buff_value", 0)),
		"duration_sec": float(shrine_def.get("duration_sec", 20)),
		"display_name": String(shrine_def.get("display_name", "Shrine")),
	}


func apply_shrine_to_loot_gen(loot: RefCounted, buff: Dictionary) -> void:
	if buff.get("buff_id", "") == "more_item_rarity":
		loot.rarity_bonus += float(buff.get("buff_value", 0))


func roll_strongbox(zone_level: int) -> Dictionary:
	var boxes: Array = strongbox_defs()
	if boxes.is_empty():
		return {}
	var weights: Array[int] = []
	for box: Variant in boxes:
		var b: Dictionary = box
		var w := 10
		match String(b.get("rarity", "normal")):
			"magic":
				w = 6
			"rare":
				w = 2
		if zone_level >= 25:
			w += 1
		weights.append(w)
	var total := 0
	for w: int in weights:
		total += w
	var roll := rng.randi_range(1, total)
	var acc := 0
	for i in boxes.size():
		acc += weights[i]
		if roll <= acc:
			return (boxes[i] as Dictionary).duplicate(true)
	return (boxes[0] as Dictionary).duplicate(true)


func open_strongbox(box_def: Dictionary, zone_level: int, map_tier: int = 0) -> Dictionary:
	var loot: RefCounted = _Loot.new(_loader, rng.randi())
	var rolls := int(box_def.get("extra_loot_rolls", 2))
	var saved_bonus: float = loot.rarity_bonus
	loot.rarity_bonus += float(box_def.get("rarity_bonus", 0))
	var merged := { "items": [], "currency": {}, "waystone": null }
	for _i in rolls:
		var bundle: Dictionary = loot.roll_kill_loot(zone_level, map_tier)
		for item: Variant in bundle.get("items", []):
			merged["items"].append(item)
		for cid: Variant in bundle.get("currency", {}):
			var key := String(cid)
			merged["currency"][key] = int(merged["currency"].get(key, 0)) + int(bundle["currency"][cid])
		if bundle.get("waystone") != null and merged["waystone"] == null:
			merged["waystone"] = bundle["waystone"]
	loot.rarity_bonus = saved_bonus
	merged["strongbox_id"] = String(box_def.get("id", ""))
	return merged