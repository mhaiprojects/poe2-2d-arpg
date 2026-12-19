extends RefCounted
class_name PassiveTreeService

var _data: DataPackLoader
var allocated: Array[String] = []
var ascendancy_id: String = ""
var ascendancy_allocated: Array[String] = []
var ascendancy_points_available: int = 0
var weapon_set_allocated: Dictionary = { "1": [], "2": [] }
var active_weapon_set: int = 1


func _init(data: DataPackLoader) -> void:
	_data = data


func validate_graph() -> bool:
	var nodes: Dictionary = _data.passive_nodes_by_id
	if nodes.is_empty():
		return false
	var visited: Dictionary = {}
	var starts: Array[String] = []
	for nid: String in nodes:
		var n: Dictionary = nodes[nid]
		if n.has("class_start"):
			starts.append(nid)
	var queue: Array[String] = starts.duplicate()
	for s in starts:
		visited[s] = true
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var node: Dictionary = nodes[cur]
		for nb: Variant in node.get("neighbors", []):
			var id: String = String(nb)
			if not nodes.has(id):
				return false
			if not visited.has(id):
				visited[id] = true
				queue.append(id)
	return visited.size() == nodes.size()


func allocate(node_id: String) -> bool:
	var nodes: Dictionary = _data.passive_nodes_by_id
	if not nodes.has(node_id):
		return false
	if allocated.has(node_id):
		return true
	if allocated.is_empty():
		var node: Dictionary = nodes[node_id]
		if not node.has("class_start"):
			return false
	else:
		var adjacent := false
		for a in allocated:
			var an: Dictionary = nodes[a]
			if node_id in an.get("neighbors", []):
				adjacent = true
				break
		if not adjacent:
			return false
	allocated.append(node_id)
	return true


func select_ascendancy(class_id: String, asc_id: String) -> bool:
	var asc: Dictionary = _data.ascendancies_by_id.get(asc_id, {})
	if asc.get("class_id", "") != class_id:
		return false
	ascendancy_id = asc_id
	ascendancy_allocated.clear()
	ascendancy_points_available = 8
	return true


func allocate_ascendancy(node_id: String) -> bool:
	if ascendancy_id == "":
		return false
	var asc: Dictionary = _data.ascendancies_by_id.get(ascendancy_id, {})
	var nodes: Array = asc.get("nodes", [])
	var def: Dictionary = {}
	for n: Variant in nodes:
		if String(n.get("id", "")) == node_id:
			def = n
			break
	if def.is_empty():
		return false
	if not ascendancy_allocated.is_empty():
		var adjacent := false
		for a in ascendancy_allocated:
			for n2: Variant in nodes:
				if String(n2.get("id", "")) == a:
					if node_id in n2.get("neighbors", []):
						adjacent = true
		if not adjacent:
			return false
	if ascendancy_points_available <= 0:
		return false
	if not ascendancy_allocated.has(node_id):
		ascendancy_allocated.append(node_id)
		ascendancy_points_available -= 1
	return true


func set_active_weapon_set(set_num: int) -> void:
	if set_num == 1 or set_num == 2:
		active_weapon_set = set_num


func allocate_weapon_set(node_id: String, set_num: int = 0) -> bool:
	var use_set := active_weapon_set if set_num == 0 else set_num
	var key := str(use_set)
	if not weapon_set_allocated.has(key):
		return false
	var nodes: Dictionary = _data.passive_nodes_by_id
	if not nodes.has(node_id):
		return false
	var node: Dictionary = nodes[node_id]
	if not bool(node.get("weapon_set_only", false)):
		return false
	var list: Array = weapon_set_allocated[key]
	if list.has(node_id):
		return true
	list.append(node_id)
	weapon_set_allocated[key] = list
	return true


func aggregated_stats() -> Dictionary:
	var out: Dictionary = {}
	for nid: String in allocated:
		var node: Dictionary = _data.passive_nodes_by_id.get(nid, {})
		_merge_stat_list(out, node.get("stats", []))
		_apply_keystone_flags(out, node)
	var ws_key := str(active_weapon_set)
	for nid: String in weapon_set_allocated.get(ws_key, []):
		var wnode: Dictionary = _data.passive_nodes_by_id.get(nid, {})
		_merge_stat_list(out, wnode.get("stats", []))
	for anid: String in ascendancy_allocated:
		_merge_ascendancy_node_stats(out, anid)
	return out


func _apply_keystone_flags(out: Dictionary, node: Dictionary) -> void:
	if String(node.get("type", "")) != "keystone":
		return
	var flags: Dictionary = node.get("flags", {})
	for fk: Variant in flags:
		var flag_key := String(fk)
		if flags[fk]:
			out[flag_key] = 1.0


func build_stat_aggregator(extra: Dictionary = {}) -> StatAggregator:
	const _StatAggregator = preload("res://src/combat/stat_aggregator.gd")
	var agg: StatAggregator = _StatAggregator.new()
	agg.merge(aggregated_stats())
	agg.merge(extra)
	return agg


func _merge_ascendancy_node_stats(out: Dictionary, node_id: String) -> void:
	if ascendancy_id.is_empty():
		return
	var asc: Dictionary = _data.ascendancies_by_id.get(ascendancy_id, {})
	for n: Variant in asc.get("nodes", []):
		if String(n.get("id", "")) == node_id:
			_merge_stat_list(out, n.get("stats", []))
			return


static func _merge_stat_list(out: Dictionary, stats: Variant) -> void:
	if typeof(stats) != TYPE_ARRAY:
		return
	for entry: Variant in stats:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = entry
		var key := String(e.get("stat", ""))
		if key.is_empty():
			continue
		out[key] = float(out.get(key, 0.0)) + float(e.get("value", 0.0))


static func meets_attribute_requirements(skill_gem: Dictionary, attributes: Dictionary) -> bool:
	var req: Dictionary = skill_gem.get("req_attributes", {})
	for key: String in ["strength", "dexterity", "intelligence"]:
		if int(attributes.get(key, 0)) < int(req.get(key, 0)):
			return false
	return true


func to_save_dict() -> Dictionary:
	return {
		"allocated": allocated.duplicate(),
		"ascendancy_id": ascendancy_id,
		"ascendancy_allocated": ascendancy_allocated.duplicate(),
		"ascendancy_points_available": ascendancy_points_available,
		"weapon_set_allocated": {
			"1": weapon_set_allocated.get("1", []).duplicate(),
			"2": weapon_set_allocated.get("2", []).duplicate(),
		},
		"active_weapon_set": active_weapon_set,
	}


static func from_save_dict(data: DataPackLoader, blob: Dictionary) -> PassiveTreeService:
	var svc: PassiveTreeService = PassiveTreeService.new(data)
	svc.allocated.clear()
	for nid: Variant in blob.get("allocated", []):
		svc.allocated.append(String(nid))
	svc.ascendancy_id = String(blob.get("ascendancy_id", ""))
	svc.ascendancy_allocated.clear()
	for nid: Variant in blob.get("ascendancy_allocated", []):
		svc.ascendancy_allocated.append(String(nid))
	svc.ascendancy_points_available = int(blob.get("ascendancy_points_available", 0))
	var ws_blob: Dictionary = blob.get("weapon_set_allocated", {})
	svc.weapon_set_allocated["1"] = []
	for nid: Variant in ws_blob.get("1", []):
		svc.weapon_set_allocated["1"].append(String(nid))
	svc.weapon_set_allocated["2"] = []
	for nid2: Variant in ws_blob.get("2", []):
		svc.weapon_set_allocated["2"].append(String(nid2))
	svc.active_weapon_set = int(blob.get("active_weapon_set", 1))
	return svc