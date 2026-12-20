extends RefCounted
class_name CampaignManager

const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _ProgressionSystem = preload("res://src/campaign/progression_system.gd")

var current_act: int = 1
var current_zone_id: String = "a1_clearfell"
var flags: Dictionary = {}
var progression: RefCounted

var ascendancy_unlocked: bool = false
var map_device_unlocked: bool = false
var epilogue_unlocked: bool = false

var _loader: RefCounted


static func create_new(loader: RefCounted = null) -> RefCounted:
	var cm: RefCounted = load("res://src/campaign/campaign_manager.gd").new()
	cm._loader = loader if loader != null else _PackLoader.new()
	if loader == null:
		cm._loader.load_all()
	cm.progression = _ProgressionSystem.from_loader(cm._loader)
	cm.flags["campaign_start"] = true
	cm.flags["salvage_bench_unlocked"] = true
	cm.flags["gambler_unlocked"] = true
	return cm


func can_enter_zone(zone_id: String) -> bool:
	var zone: Dictionary = _loader.get_zone(zone_id)
	if zone.is_empty():
		return false
	var gate: Variant = zone.get("quest_gate_flag")
	if gate == null or String(gate).is_empty():
		return true
	return flags.get(String(gate), false)


func enter_zone(zone_id: String) -> bool:
	if not can_enter_zone(zone_id):
		return false
	current_zone_id = zone_id
	var zone: Dictionary = _loader.get_zone(zone_id)
	current_act = int(zone.get("act", _act_for_zone(zone_id)))
	return true


func _act_for_zone(zone_id: String) -> int:
	if zone_id.begins_with("a1_"):
		return 1
	if zone_id.begins_with("a2_"):
		return 2
	if zone_id.begins_with("a3_"):
		return 3
	return 1


func complete_quest_stage(quest_id: String, stage_id: String) -> Dictionary:
	var result := {
		"success": false,
		"flags_set": [],
		"xp_granted": 0,
		"spirit_granted": 0,
	}
	var quest: Dictionary = _loader.quests_by_id.get(quest_id, {})
	if quest.is_empty():
		return result
	for stage: Variant in quest.get("stages", []):
		var st: Dictionary = stage
		if String(st.get("id", "")) != stage_id:
			continue
		result["success"] = true
		if st.has("sets_flag"):
			var f := String(st["sets_flag"])
			flags[f] = true
			result["flags_set"].append(f)
		if st.has("sets_flag_epilogue"):
			var ef := String(st["sets_flag_epilogue"])
			flags[ef] = true
			epilogue_unlocked = true
			result["flags_set"].append(ef)
		if st.has("grants_xp"):
			var amt := int(st["grants_xp"])
			progression.grant_xp(amt)
			result["xp_granted"] += amt
		if st.has("grants_spirit"):
			result["spirit_granted"] += int(st["grants_spirit"])
		if st.has("unlocks_act"):
			current_act = maxi(current_act, int(st["unlocks_act"]))
		if st.get("unlocks_ascendancy", false):
			ascendancy_unlocked = true
		if st.get("unlocks_map_device", false):
			map_device_unlocked = true
		break
	_refresh_unlocks_from_flags()
	return result


func defeat_boss(boss_id: String) -> Dictionary:
	var boss: Dictionary = _loader.get_boss(boss_id)
	if boss.is_empty():
		return { "success": false }
	var quest_map := {
		"count_geonor": ["a1_geonor", "defeated"],
		"jamanra": ["a2_jamanra", "defeated"],
		"doryani": ["a3_doryani", "defeated"],
	}
	var xp := int(boss.get("xp_reward", 0))
	if xp > 0:
		progression.grant_xp(xp)
	var q: Array = quest_map.get(boss_id, [])
	if q.size() == 2:
		var r := complete_quest_stage(String(q[0]), String(q[1]))
		r["boss_id"] = boss_id
		r["boss_xp"] = xp
		return r
	return { "success": true, "boss_xp": xp }


func transition_to_next_zone() -> String:
	var zone: Dictionary = _loader.get_zone(current_zone_id)
	var next_id := String(zone.get("next_zone_id", ""))
	if next_id.is_empty():
		return ""
	if not can_enter_zone(next_id):
		return ""
	current_zone_id = next_id
	return next_id


func resistance_penalty() -> int:
	var per_act: Dictionary = _loader.campaign_acts.get("resistance_penalty_per_act", {})
	return int(per_act.get(str(current_act), 0))


func _refresh_unlocks_from_flags() -> void:
	var prog: Dictionary = _loader.campaign_acts.get("progression_unlocks", {})
	var asc_flag := String(prog.get("ascendancy_after_flag", ""))
	if not asc_flag.is_empty() and flags.get(asc_flag, false):
		ascendancy_unlocked = true
	var map_flag := String(prog.get("map_device_after_flag", ""))
	if not map_flag.is_empty() and flags.get(map_flag, false):
		map_device_unlocked = true
	if flags.get("epilogue_unlocked", false):
		epilogue_unlocked = true


func to_save_dict() -> Dictionary:
	return {
		"current_act": current_act,
		"current_zone_id": current_zone_id,
		"flags": flags.duplicate(true),
		"ascendancy_unlocked": ascendancy_unlocked,
		"map_device_unlocked": map_device_unlocked,
		"epilogue_unlocked": epilogue_unlocked,
		"progression": progression.to_save_dict(),
	}


static func from_save_dict(loader: RefCounted, data: Dictionary) -> RefCounted:
	var cm: RefCounted = load("res://src/campaign/campaign_manager.gd").new()
	cm._loader = loader
	cm.progression = _ProgressionSystem.from_loader(loader)
	cm.progression.apply_save_dict(data.get("progression", {}))
	cm.current_act = int(data.get("current_act", 1))
	cm.current_zone_id = String(data.get("current_zone_id", "a1_clearfell"))
	cm.flags = data.get("flags", {}).duplicate(true)
	cm.ascendancy_unlocked = bool(data.get("ascendancy_unlocked", false))
	cm.map_device_unlocked = bool(data.get("map_device_unlocked", false))
	cm.epilogue_unlocked = bool(data.get("epilogue_unlocked", false))
	cm._refresh_unlocks_from_flags()
	return cm