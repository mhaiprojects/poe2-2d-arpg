extends RefCounted
class_name AtlasGraph

const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var seed: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var nodes_by_id: Dictionary = {}
var hideout_id: String = "atlas_hideout"
var citadel_ids: Array[String] = ["citadel_iron", "citadel_copper", "citadel_stone"]


func _init(p_loader: RefCounted = null, p_seed: int = 1337) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	seed = p_seed
	rng.seed = p_seed


func generate() -> void:
	nodes_by_id.clear()
	var cfg: Dictionary = loader.endgame_mechanics.get("atlas_generation", {})
	var w := int(cfg.get("grid_width", 9))
	var h := int(cfg.get("grid_height", 7))
	hideout_id = String(cfg.get("hideout_node_id", "atlas_hideout"))
	var biomes: Array = cfg.get("biomes", ["forest"])
	var target := int(cfg.get("node_count", 42))
	var coords: Array[Vector2i] = []
	for y in h:
		for x in w:
			coords.append(Vector2i(x, y))
	_shuffle(coords)
	var picked: Array[Vector2i] = []
	for c: Vector2i in coords:
		if picked.size() >= target:
			break
		picked.append(c)
	_ensure_connected(picked, w, h)
	var hideout_pos := Vector2i(int(w / 2), int(h / 2))
	if hideout_pos not in picked:
		picked[0] = hideout_pos
	var mechanic_icons := ["breach", "ritual", "delirium", "expedition", "none"]
	var tower_budget := maxi(1, int(float(picked.size()) * float(cfg.get("tower_node_fraction", 0.08))))
	var tower_indices: Dictionary = {}
	while tower_indices.size() < tower_budget:
		tower_indices[rng.randi_range(0, picked.size() - 1)] = true
	nodes_by_id[hideout_id] = _make_node(hideout_id, hideout_pos, String(biomes[0]), false, false, false, "hideout")
	nodes_by_id[hideout_id]["revealed"] = true
	nodes_by_id[hideout_id]["fog"] = false
	nodes_by_id[hideout_id]["completed"] = true
	var idx := 0
	for i in picked.size():
		var pos: Vector2i = picked[i]
		if pos == hideout_pos:
			continue
		idx += 1
		var nid := "atlas_node_%d" % idx
		var biome := String(biomes[rng.randi() % biomes.size()])
		var is_tower := tower_indices.has(i)
		var is_boss := not is_tower and rng.randi_range(0, 9) == 0
		var mechanic := "none"
		if not is_tower and not is_boss:
			mechanic = String(mechanic_icons[rng.randi() % mechanic_icons.size()])
		nodes_by_id[nid] = _make_node(nid, pos, biome, is_tower, is_boss, false, mechanic)
	for citadel in citadel_ids:
		var cpos := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		nodes_by_id[citadel] = _make_node(citadel, cpos, "volcanic", false, true, true, "citadel")
	_connect_neighbors()
	_reveal_hideout_adjacent()


func _make_node(
	id: String,
	pos: Vector2i,
	biome: String,
	lost_tower: bool,
	map_boss: bool,
	citadel: bool,
	mechanic: String,
) -> Dictionary:
	return {
		"id": id,
		"grid_pos": [pos.x, pos.y],
		"biome": biome,
		"lost_tower": lost_tower,
		"map_boss": map_boss,
		"citadel": citadel,
		"mechanic": mechanic,
		"revealed": false,
		"fog": true,
		"completed": false,
		"tablet_socketed": "",
		"neighbors": [],
		"irradiation": [],
	}


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _ensure_connected(picked: Array[Vector2i], w: int, h: int) -> void:
	if picked.is_empty():
		return
	var in_set: Dictionary = {}
	for p: Vector2i in picked:
		in_set[_pos_key(p)] = true
	var center := Vector2i(int(w / 2), int(h / 2))
	if _pos_key(center) not in in_set:
		picked.append(center)


func _pos_key(p: Vector2i) -> String:
	return "%d,%d" % [p.x, p.y]


func _connect_neighbors() -> void:
	var by_pos: Dictionary = {}
	for nid: Variant in nodes_by_id.keys():
		var n: Dictionary = nodes_by_id[nid]
		var gp: Array = n.get("grid_pos", [0, 0])
		by_pos[_pos_key(Vector2i(int(gp[0]), int(gp[1])))] = nid
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for nid: Variant in nodes_by_id.keys():
		var n: Dictionary = nodes_by_id[nid]
		var gp: Array = n.get("grid_pos", [0, 0])
		var pos := Vector2i(int(gp[0]), int(gp[1]))
		var neighbors: Array[String] = []
		for d: Vector2i in dirs:
			var key := _pos_key(pos + d)
			if by_pos.has(key):
				neighbors.append(String(by_pos[key]))
		n["neighbors"] = neighbors
		nodes_by_id[nid] = n


func _reveal_hideout_adjacent() -> void:
	if not nodes_by_id.has(hideout_id):
		return
	var hideout: Dictionary = nodes_by_id[hideout_id]
	for nid: Variant in hideout.get("neighbors", []):
		reveal_node(String(nid))


func reveal_node(node_id: String) -> void:
	if not nodes_by_id.has(node_id):
		return
	var n: Dictionary = nodes_by_id[node_id]
	n["revealed"] = true
	n["fog"] = false
	nodes_by_id[node_id] = n


func complete_node(node_id: String) -> void:
	if not nodes_by_id.has(node_id):
		return
	var n: Dictionary = nodes_by_id[node_id]
	n["completed"] = true
	n["revealed"] = true
	n["fog"] = false
	nodes_by_id[node_id] = n
	for nid: Variant in n.get("neighbors", []):
		reveal_node(String(nid))


func is_reachable(from_id: String, to_id: String) -> bool:
	if from_id == to_id:
		return true
	if not nodes_by_id.has(from_id) or not nodes_by_id.has(to_id):
		return false
	var target: Dictionary = nodes_by_id[to_id]
	if not bool(target.get("revealed", false)):
		return false
	var queue: Array[String] = [from_id]
	var seen: Dictionary = { from_id: true }
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var node: Dictionary = nodes_by_id.get(cur, {})
		for nid: Variant in node.get("neighbors", []):
			var sid: String = String(nid)
			if seen.has(sid):
				continue
			seen[sid] = true
			if sid == to_id:
				return true
			queue.append(sid)
	return false


func graph_distance(from_id: String, to_id: String) -> int:
	if from_id == to_id:
		return 0
	var queue: Array[String] = [from_id]
	var dist: Dictionary = { from_id: 0 }
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var d: int = int(dist[cur])
		var node: Dictionary = nodes_by_id.get(cur, {})
		for nid: Variant in node.get("neighbors", []):
			var sid := String(nid)
			if dist.has(sid):
				continue
			dist[sid] = d + 1
			if sid == to_id:
				return d + 1
			queue.append(sid)
	return -1


func socket_tower_tablet(tower_node_id: String, tablet_id: String) -> bool:
	if not nodes_by_id.has(tower_node_id):
		return false
	var tower: Dictionary = nodes_by_id[tower_node_id]
	if not bool(tower.get("lost_tower", false)) or not bool(tower.get("completed", false)):
		return false
	var tab: Dictionary = loader.get_precursor_tablet(tablet_id)
	if tab.is_empty():
		return false
	tower["tablet_socketed"] = tablet_id
	nodes_by_id[tower_node_id] = tower
	apply_tablet_irradiation(tower_node_id, tablet_id)
	return true


func apply_tablet_irradiation(tower_node_id: String, tablet_id: String) -> void:
	var tab: Dictionary = loader.get_precursor_tablet(tablet_id)
	var radius := int(tab.get("radius", 2))
	for nid: Variant in nodes_by_id.keys():
		var sid := String(nid)
		if sid == tower_node_id:
			continue
		var node: Dictionary = nodes_by_id[sid]
		if bool(node.get("citadel", false)) and not bool(node.get("completed", false)):
			continue
		var dist := graph_distance(tower_node_id, sid)
		if dist < 0 or dist > radius:
			continue
		var irr: Array = node.get("irradiation", [])
		irr.append({
			"source_tower": tower_node_id,
			"tablet_id": tablet_id,
			"tablet_type": String(tab.get("tablet_type", "")),
			"node_buffs": tab.get("node_buffs", {}).duplicate(true),
			"map_inject": tab.get("map_inject", {}).duplicate(true),
			"intensity": _irradiation_intensity(irr, String(tab.get("tablet_type", ""))),
		})
		node["irradiation"] = irr
		nodes_by_id[sid] = node


func _irradiation_intensity(existing: Array, tablet_type: String) -> int:
	var n := 1
	for e: Variant in existing:
		var ed: Dictionary = e
		if String(ed.get("tablet_type", "")) == tablet_type:
			n += 1
	return n


func merged_mechanics_for_node(node_id: String) -> Array[String]:
	var node: Dictionary = nodes_by_id.get(node_id, {})
	var out: Array[String] = []
	var base_mech := String(node.get("mechanic", "none"))
	if base_mech != "none":
		out.append(base_mech)
	for e: Variant in node.get("irradiation", []):
		var inj: Dictionary = (e as Dictionary).get("map_inject", {})
		var m := String(inj.get("mechanic", ""))
		if not m.is_empty() and m != "none" and m not in out:
			out.append(m)
	return out


func to_save_dict() -> Dictionary:
	var nodes: Array = []
	var sorted_ids: Array = nodes_by_id.keys()
	sorted_ids.sort()
	for nid: Variant in sorted_ids:
		nodes.append((nodes_by_id[nid] as Dictionary).duplicate(true))
	var citadels: Array = []
	for cid: String in citadel_ids:
		citadels.append(cid)
	return {
		"seed": seed,
		"hideout_id": hideout_id,
		"citadel_ids": citadels,
		"nodes": nodes,
	}


static func from_save_dict(loader: RefCounted, data: Dictionary) -> RefCounted:
	var graph: RefCounted = load("res://src/endgame/atlas_graph.gd").new(loader, int(data.get("seed", 1337)))
	graph.hideout_id = String(data.get("hideout_id", graph.hideout_id))
	graph.citadel_ids.clear()
	for cid: Variant in data.get("citadel_ids", []):
		graph.citadel_ids.append(String(cid))
	graph.nodes_by_id.clear()
	for node: Variant in data.get("nodes", []):
		var nd: Dictionary = node
		graph.nodes_by_id[String(nd.get("id", ""))] = nd.duplicate(true)
	graph.rng.seed = graph.seed
	return graph