extends RefCounted
class_name DataPackLoader

const DATA_FILES: Array[String] = ["classes.json", "gems.json", "passives.json"]

var classes_by_id: Dictionary = {}
var skill_gems_by_id: Dictionary = {}
var support_gems_by_id: Dictionary = {}
var spirit_gems_by_id: Dictionary = {}
var passive_nodes_by_id: Dictionary = {}
var ascendancies_by_id: Dictionary = {}

var loaded: bool = false


func load_all() -> void:
	classes_by_id.clear()
	skill_gems_by_id.clear()
	support_gems_by_id.clear()
	spirit_gems_by_id.clear()
	passive_nodes_by_id.clear()
	ascendancies_by_id.clear()
	for rel_path in DATA_FILES:
		_load_pack(rel_path)
	loaded = true


func _load_pack(rel_path: String) -> void:
	var path := "res://data/%s" % rel_path
	var data: Variant = _parse_json_file(path)
	_validate_schema_version(data, path)
	match rel_path:
		"classes.json":
			_index_classes(data)
		"gems.json":
			_index_gems(data)
		"passives.json":
			_index_passives(data)
		_:
			push_error("Unknown data pack: %s" % rel_path)


func _parse_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON root must be object: %s" % path)
		return {}
	return parsed


func _validate_schema_version(data: Dictionary, path: String) -> void:
	if not data.has("schema_version"):
		push_error("%s missing schema_version" % path)
	elif int(data["schema_version"]) != 1:
		push_error("%s unsupported schema_version" % path)


func _index_classes(data: Dictionary) -> void:
	for entry: Variant in data.get("classes", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = entry
		_require_keys(c, ["id", "display_name", "primary_attribute", "start_node_id"], "class")
		classes_by_id[String(c["id"])] = c


func _index_gems(data: Dictionary) -> void:
	for gem: Variant in data.get("skill_gems", []):
		var g: Dictionary = gem
		_require_keys(g, ["id", "display_name", "mana_cost"], "skill_gem")
		skill_gems_by_id[String(g["id"])] = g
	for gem: Variant in data.get("support_gems", []):
		var g: Dictionary = gem
		_require_keys(g, ["id", "category", "rank"], "support_gem")
		support_gems_by_id[String(g["id"])] = g
	for gem: Variant in data.get("spirit_gems", []):
		var g: Dictionary = gem
		_require_keys(g, ["id", "spirit_reserve"], "spirit_gem")
		spirit_gems_by_id[String(g["id"])] = g


func _index_passives(data: Dictionary) -> void:
	for node: Variant in data.get("nodes", []):
		var n: Dictionary = node
		_require_keys(n, ["id", "type", "neighbors"], "passive_node")
		passive_nodes_by_id[String(n["id"])] = n
	for asc: Variant in data.get("ascendancies", []):
		var a: Dictionary = asc
		_require_keys(a, ["id", "class_id", "nodes"], "ascendancy")
		ascendancies_by_id[String(a["id"])] = a


func _require_keys(dict: Dictionary, keys: Array, label: String) -> void:
	for k: Variant in keys:
		if not dict.has(k):
			push_error("%s entry missing key: %s" % [label, str(k)])


func get_character_class(id: String) -> Dictionary:
	return classes_by_id.get(id, {})