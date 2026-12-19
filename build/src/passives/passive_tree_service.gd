extends RefCounted
class_name PassiveTreeService

var _data: DataPackLoader
var allocated: Array[String] = []
var ascendancy_id: String = ""
var ascendancy_allocated: Array[String] = []
var ascendancy_points_available: int = 0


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


func aggregated_stats() -> Dictionary:
	var out: Dictionary = {}
	for nid: String in allocated:
		var node: Dictionary = _data.passive_nodes_by_id.get(nid, {})
		_merge_stat_list(out, node.get("stats", []))
	for anid: String in ascendancy_allocated:
		_merge_ascendancy_node_stats(out, anid)
	return out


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
	return svc