extends RefCounted
class_name AtlasPassiveService

const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var points_available: int = 0
var allocated: Array[String] = []
var tier_bands_cleared: Dictionary = {}
var mechanic_milestones: Dictionary = {}
var citadels_cleared: Dictionary = {}


func _init(p_loader: RefCounted = null) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()


func earn_from_tier_clear(tier: int) -> void:
	var sources: Dictionary = loader.atlas_passive_config.get("point_sources", {}).get("tier_first_clear", {})
	if sources.has(str(tier)) or sources.has(tier):
		var key: String = str(tier)
		if tier_bands_cleared.has(key):
			return
		tier_bands_cleared[key] = true
		points_available += int(sources.get(key, sources.get(tier, 1)))


func earn_mechanic_milestone(mechanic_id: String) -> void:
	if mechanic_milestones.has(mechanic_id):
		return
	mechanic_milestones[mechanic_id] = true
	var each: int = int(
		loader.atlas_passive_config.get("point_sources", {}).get("mechanic_milestone_each", 1)
	)
	points_available += each


func earn_citadel_clear(citadel_id: String) -> void:
	if citadels_cleared.has(citadel_id):
		return
	citadels_cleared[citadel_id] = true
	var each: int = int(loader.atlas_passive_config.get("point_sources", {}).get("citadel_each", 2))
	points_available += each


func can_allocate(node_id: String) -> bool:
	if allocated.has(node_id):
		return false
	var node: Dictionary = loader.get_atlas_passive_node(node_id)
	if node.is_empty():
		return false
	var cost: int = int(node.get("cost", 1))
	if points_available < cost and node_id != "atlas_start":
		return false
	if node_id != "atlas_start" and not _has_allocated_neighbor(node):
		return false
	var req_citadel: String = String(node.get("requires_citadel", ""))
	if not req_citadel.is_empty() and not citadels_cleared.has(req_citadel):
		return false
	return true


func allocate(node_id: String) -> bool:
	if not can_allocate(node_id):
		return false
	var node: Dictionary = loader.get_atlas_passive_node(node_id)
	var cost: int = int(node.get("cost", 1))
	if node_id != "atlas_start":
		points_available -= cost
	if not allocated.has(node_id):
		allocated.append(node_id)
	return true


func respec_all() -> void:
	if bool(loader.atlas_passive_config.get("respec_allowed", false)):
		for nid: String in allocated:
			var node: Dictionary = loader.get_atlas_passive_node(nid)
			points_available += int(node.get("cost", 1))
		allocated.clear()


func aggregated_stats() -> Dictionary:
	var out: Dictionary = {}
	for nid: String in allocated:
		var node: Dictionary = loader.get_atlas_passive_node(nid)
		var stats: Dictionary = node.get("stats", {})
		for k: Variant in stats.keys():
			var key := String(k)
			if typeof(stats[k]) == TYPE_BOOL:
				out[key] = stats[k]
			else:
				out[key] = float(out.get(key, 0.0)) + float(stats[k])
	return out


func _has_allocated_neighbor(node: Dictionary) -> bool:
	for nid: Variant in node.get("neighbors", []):
		if allocated.has(String(nid)):
			return true
	return allocated.has("atlas_start") and String(node.get("id", "")) in (loader.get_atlas_passive_node("atlas_start").get("neighbors", []) as Array)


func to_save_dict() -> Dictionary:
	return {
		"points_available": points_available,
		"allocated": allocated.duplicate(),
		"tier_bands_cleared": tier_bands_cleared.duplicate(true),
		"mechanic_milestones": mechanic_milestones.duplicate(true),
		"citadels_cleared": citadels_cleared.duplicate(true),
	}


static func from_save_dict(loader: RefCounted, data: Dictionary) -> RefCounted:
	var svc: RefCounted = load("res://src/endgame/atlas_passive_service.gd").new(loader)
	svc.points_available = int(data.get("points_available", 0))
	svc.allocated.clear()
	for nid: Variant in data.get("allocated", []):
		svc.allocated.append(String(nid))
	svc.tier_bands_cleared = data.get("tier_bands_cleared", {}).duplicate(true)
	svc.mechanic_milestones = data.get("mechanic_milestones", {}).duplicate(true)
	svc.citadels_cleared = data.get("citadels_cleared", {}).duplicate(true)
	return svc