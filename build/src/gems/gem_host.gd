extends RefCounted
class_name GemHost

const MAX_SUPPORT_SOCKETS := 5
const JEWELLER_SOCKETS := { "default": 2, "lesser": 3, "greater": 4, "perfect": 5 }

var skill_gem_id: String
var support_gem_ids: Array[String] = []
var socket_count: int = 2
var spirit_manager: SpiritManager = null
var weapon_set_binding: String = "active"
var meta_energy: Dictionary = {}
const META_TRIGGER_TARGETS := ["cast_on_freeze", "cast_on_shock", "cast_on_critical"]
const META_ENERGY_MAX := 100.0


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


func bind_weapon_set(binding: String) -> void:
	if binding in ["1", "2", "active"]:
		weapon_set_binding = binding


func required_weapon_set_for_cast(active_set: int) -> int:
	match weapon_set_binding:
		"1":
			return 1
		"2":
			return 2
		_:
			return active_set


func meta_gems_linked() -> Array[String]:
	var out: Array[String] = []
	for sid in support_gem_ids:
		if sid in META_TRIGGER_TARGETS:
			out.append(sid)
	return out


func on_combat_trigger(trigger_id: String) -> Dictionary:
	var fired: Dictionary = { "trigger": trigger_id, "fired": false, "skill_gem_id": skill_gem_id }
	for sid in meta_gems_linked():
		var support: Dictionary = _lookup_support(sid)
		var want := String(support.get("meta_trigger", ""))
		if want != trigger_id:
			continue
		var cur := float(meta_energy.get(sid, 0.0))
		cur += float(support.get("meta_energy_per_trigger", 25.0))
		meta_energy[sid] = cur
		if cur >= META_ENERGY_MAX:
			meta_energy[sid] = 0.0
			fired["fired"] = true
			fired["meta_gem"] = sid
	return fired


func spirit_reserve_total() -> int:
	var total := 0
	for sid in support_gem_ids:
		var s: Dictionary = _lookup_support(sid)
		total += int(s.get("spirit_reserve", 0))
	return total