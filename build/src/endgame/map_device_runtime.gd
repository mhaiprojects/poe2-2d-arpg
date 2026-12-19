extends RefCounted
class_name MapDeviceRuntime

enum RunState { LOBBY, PORTALS_OPEN, INSIDE_MAP, SUCCESS, FAILED }

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")
const _Atlas = preload("res://src/endgame/atlas_graph.gd")
const _Passives = preload("res://src/endgame/atlas_passive_service.gd")

var loader: RefCounted
var atlas: RefCounted
var passives: RefCounted
var state: int = RunState.LOBBY
var slotted_waystone: RefCounted = null
var target_atlas_node_id: String = ""
var portals_remaining: int = 0
var respawns_remaining: int = 0
var active_run_seed: int = 0


func _init(p_loader: RefCounted = null, atlas_graph: RefCounted = null, passive_svc: RefCounted = null) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	atlas = atlas_graph if atlas_graph != null else _Atlas.new(loader, 4242)
	if atlas.nodes_by_id.is_empty():
		atlas.generate()
	passives = passive_svc if passive_svc != null else _Passives.new(loader)
	if not allocated_atlas_start():
		passives.allocate("atlas_start")


func allocated_atlas_start() -> bool:
	return passives.allocated.has("atlas_start")


func slot_waystone(item: RefCounted) -> bool:
	if item == null:
		return false
	var tags: Array = item.item_tags(loader)
	if "waystone" not in tags:
		return false
	slotted_waystone = item
	return true


func can_traverse(node_id: String) -> Dictionary:
	var out := { "ok": false, "reason": "" }
	if slotted_waystone == null:
		out["reason"] = "no_waystone"
		return out
	if not atlas.is_reachable(atlas.hideout_id, node_id):
		out["reason"] = "unreachable"
		return out
	var node: Dictionary = atlas.nodes_by_id.get(node_id, {})
	if bool(node.get("citadel", false)) and not bool(node.get("completed", false)):
		out["reason"] = "citadel_locked"
		return out
	out["ok"] = true
	return out


func open_portals(node_id: String, rng_seed: int = 0) -> Dictionary:
	var out := { "ok": false, "reason": "", "portals": 0 }
	var chk: Dictionary = can_traverse(node_id)
	if not chk.get("ok", false):
		out["reason"] = chk.get("reason", "blocked")
		return out
	target_atlas_node_id = node_id
	var limits: Dictionary = _Waystone.portal_limits(slotted_waystone, loader)
	portals_remaining = int(limits.get("portals", 6))
	respawns_remaining = int(limits.get("respawns", 5))
	state = RunState.PORTALS_OPEN
	active_run_seed = rng_seed if rng_seed != 0 else 4242
	out["ok"] = true
	out["portals"] = portals_remaining
	out["mechanics"] = atlas.merged_mechanics_for_node(node_id)
	out["map_mods"] = _merged_map_modifiers()
	return out


func enter_portal() -> Dictionary:
	var out := { "ok": false, "reason": "" }
	if state != RunState.PORTALS_OPEN and state != RunState.INSIDE_MAP:
		out["reason"] = "bad_state"
		return out
	if portals_remaining <= 0:
		out["reason"] = "no_portals"
		return out
	portals_remaining -= 1
	state = RunState.INSIDE_MAP
	out["ok"] = true
	out["respawns"] = respawns_remaining
	out["area_level"] = int(slotted_waystone.waystone.get("area_level", 68))
	out["map_tier"] = _Waystone.map_tier(slotted_waystone)
	return out


func on_map_success() -> void:
	state = RunState.SUCCESS
	var tier: int = _Waystone.map_tier(slotted_waystone)
	passives.earn_from_tier_clear(tier)
	atlas.complete_node(target_atlas_node_id)
	if portals_remaining > 0:
		state = RunState.PORTALS_OPEN
	else:
		state = RunState.LOBBY


func on_map_player_death() -> Dictionary:
	var out := { "ok": false, "reason": "" }
	if respawns_remaining > 0:
		respawns_remaining -= 1
		out["ok"] = true
		out["respawns_left"] = respawns_remaining
		return out
	state = RunState.FAILED
	out["reason"] = "out_of_respawns"
	return out


func try_open_pinnacle(fragments: Array) -> Dictionary:
	var pinnacle: Dictionary = loader.endgame_mechanics.get("pinnacle", {})
	var required: Array = pinnacle.get("requires_fragments", [])
	var have: Dictionary = {}
	for f: Variant in fragments:
		have[String(f)] = true
	for req: Variant in required:
		if not have.has(String(req)):
			return { "ok": false, "reason": "missing_fragment" }
	var node_id: String = String(pinnacle.get("atlas_node_id", "burning_monolith"))
	if not atlas.nodes_by_id.has(node_id):
		atlas.nodes_by_id[node_id] = {
			"id": node_id,
			"grid_pos": [4, 3],
			"biome": "volcanic",
			"lost_tower": false,
			"map_boss": false,
			"citadel": false,
			"mechanic": "pinnacle",
			"revealed": true,
			"fog": false,
			"completed": false,
			"neighbors": [atlas.hideout_id],
			"irradiation": [],
		}
	target_atlas_node_id = node_id
	state = RunState.INSIDE_MAP
	return { "ok": true, "encounter": String(pinnacle.get("id", "arbiter_of_ash")) }


func _merged_map_modifiers() -> Dictionary:
	var mods: Dictionary = _Waystone.compute_map_modifiers(slotted_waystone, loader)
	var atlas_stats: Dictionary = passives.aggregated_stats()
	mods["waystone_drop_pct"] = float(mods.get("waystone_drop_pct", 0.0)) + float(
		atlas_stats.get("waystone_drop_pct", 0.0)
	)
	mods["pack_size_pct"] = float(mods.get("pack_size_pct", 0.0)) + float(atlas_stats.get("pack_size_pct", 0.0))
	return mods


func to_save_dict() -> Dictionary:
	var ws_dict = null
	if slotted_waystone != null:
		ws_dict = slotted_waystone.to_dict()
	return {
		"state": state,
		"target_atlas_node_id": target_atlas_node_id,
		"portals_remaining": portals_remaining,
		"respawns_remaining": respawns_remaining,
		"active_run_seed": active_run_seed,
		"slotted_waystone": ws_dict,
	}


static func from_save_dict(
	loader: RefCounted, atlas: RefCounted, passive_svc: RefCounted, data: Dictionary
) -> RefCounted:
	const _Item = preload("res://src/items/item_instance.gd")
	var md: RefCounted = load("res://src/endgame/map_device_runtime.gd").new(loader, atlas, passive_svc)
	md.state = int(data.get("state", md.state))
	md.target_atlas_node_id = String(data.get("target_atlas_node_id", ""))
	md.portals_remaining = int(data.get("portals_remaining", 0))
	md.respawns_remaining = int(data.get("respawns_remaining", 0))
	md.active_run_seed = int(data.get("active_run_seed", 0))
	var raw_ws: Variant = data.get("slotted_waystone", null)
	md.slotted_waystone = _Item.from_dict(raw_ws as Dictionary) if raw_ws != null else null
	return md