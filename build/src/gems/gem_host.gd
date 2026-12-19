extends RefCounted
class_name GemHost

const MAX_SUPPORT_SOCKETS := 5
const JEWELLER_SOCKETS := { "default": 2, "lesser": 3, "greater": 4, "perfect": 5 }

var skill_gem_id: String
var support_gem_ids: Array[String] = []
var socket_count: int = 2
var spirit_manager: SpiritManager = null


func _init(skill_id: String, spirit: SpiritManager = null) -> void:
	skill_gem_id = skill_id
	spirit_manager = spirit


func set_sockets_from_jeweller(tier: String) -> void:
	socket_count = int(JEWELLER_SOCKETS.get(tier, socket_count))


func can_link_support(support_def: Dictionary) -> String:
	if support_gem_ids.size() >= socket_count:
		return "no_socket_room"
	var category := String(support_def.get("category", ""))
	for sid in support_gem_ids:
		var existing: Dictionary = _lookup_support(sid)
		if existing.get("category", "") == category:
			return "duplicate_category"
	var reserve := int(support_def.get("spirit_reserve", 0))
	if reserve > 0 and spirit_manager != null:
		var key := "%s@%d" % [support_def.get("id", ""), int(support_def.get("rank", 1))]
		if not spirit_manager.can_reserve(reserve, key):
			return "spirit_overflow_or_duplicate_rank"
	return ""


func link_support(support_def: Dictionary) -> bool:
	var err := can_link_support(support_def)
	if err != "":
		return false
	var sid := String(support_def.get("id", ""))
	support_gem_ids.append(sid)
	var reserve := int(support_def.get("spirit_reserve", 0))
	if reserve > 0 and spirit_manager != null:
		var key := "%s@%d" % [sid, int(support_def.get("rank", 1))]
		spirit_manager.reserve(key, reserve)
	return true


func computed_mana_cost(skill_def: Dictionary) -> float:
	var base := float(skill_def.get("mana_cost", 0.0))
	var mult := 1.0
	for sid in support_gem_ids:
		var s: Dictionary = _lookup_support(sid)
		mult *= float(s.get("mana_cost_multiplier", 1.0))
	return base * mult


func computed_attack_speed_mult(skill_def: Dictionary) -> float:
	var mult := float(skill_def.get("attack_speed_mult", 1.0))
	for sid in support_gem_ids:
		var s: Dictionary = _lookup_support(sid)
		for delta: Variant in s.get("stat_deltas", []):
			if delta is Dictionary and delta.get("stat", "") == "attack_speed_+%":
				mult *= 1.0 + float(delta.get("value", 0.0)) / 100.0
	return mult


func computed_cast_time(skill_def: Dictionary) -> float:
	var base := float(skill_def.get("cast_time", 0.0))
	if base <= 0.0:
		return 0.0
	# Cast speed increased mods reduce cast time (simplified MVP).
	var inc := 0.0
	for sid in support_gem_ids:
		var s: Dictionary = _lookup_support(sid)
		for delta: Variant in s.get("stat_deltas", []):
			if delta is Dictionary and delta.get("stat", "") == "cast_speed_+%":
				inc += float(delta.get("value", 0.0))
	return base / maxf(0.01, 1.0 + inc / 100.0)


static var _support_lookup: Dictionary = {}


static func register_support_defs(defs: Dictionary) -> void:
	_support_lookup = defs


func _lookup_support(sid: String) -> Dictionary:
	return _support_lookup.get(sid, {})