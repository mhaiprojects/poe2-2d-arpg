extends RefCounted
class_name MapBossProgression

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")

var loader: RefCounted
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_loader: RefCounted = null, seed: int = 0) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	rng.seed = seed


func boss_waystone_drop(map_tier: int) -> RefCounted:
	var bands: Array = loader.get_endgame_config("map_boss").get("waystone_drop_bands", [])
	for row: Variant in bands:
		var b: Dictionary = row
		var tmin: int = int(b.get("tier_min", 1))
		var tmax: int = int(b.get("tier_max", 15))
		if map_tier < tmin or map_tier > tmax:
			continue
		var drop_min: int = int(b.get("drop_tier_min", map_tier + 1))
		var drop_max: int = int(b.get("drop_tier_max", map_tier + 1))
		var drop_tier: int = rng.randi_range(drop_min, drop_max)
		return _Waystone.create(loader, drop_tier)
	return _Waystone.create(loader, mini(map_tier + 1, 15))


func citadel_fragment_drop(citadel_id: String, map_tier: int) -> String:
	for c: Variant in loader.endgame_mechanics.get("citadels", []):
		var cd: Dictionary = c
		if String(cd.get("id", "")) == citadel_id:
			return String(cd.get("fragment_id", ""))
	var bands: Array = loader.get_endgame_config("map_boss").get("waystone_drop_bands", [])
	for row: Variant in bands:
		var b: Dictionary = row
		if map_tier >= int(b.get("tier_min", 0)) and float(b.get("crisis_fragment_chance", 0)) > 0:
			if rng.randf() < float(b.get("crisis_fragment_chance", 0)):
				return "crisis_fragment_faded"
	return ""


func can_open_arbiter(fragments: Array) -> bool:
	var need: Array = loader.endgame_mechanics.get("pinnacle", {}).get("requires_fragments", [])
	var have: Dictionary = {}
	for f: Variant in fragments:
		have[String(f)] = true
	for req: Variant in need:
		if not have.has(String(req)):
			return false
	return true