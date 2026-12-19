extends Node
## Autoload facade over DataPackLoader (game + tests).

const _PackLoader = preload("res://src/data/data_pack_loader.gd")

var _loader: RefCounted = _PackLoader.new()


func is_loaded() -> bool:
	return _loader.loaded


func _ready() -> void:
	reload()


func reload() -> void:
	_loader = _PackLoader.new()
	_loader.load_all()


func get_character_class(id: String) -> Dictionary:
	return _loader.get_character_class(id)


func get_skill_gem(id: String) -> Dictionary:
	return _loader.skill_gems_by_id.get(id, {})


func get_support_gem(id: String) -> Dictionary:
	return _loader.support_gems_by_id.get(id, {})


func get_passive_node(id: String) -> Dictionary:
	return _loader.passive_nodes_by_id.get(id, {})


func get_ascendancy(id: String) -> Dictionary:
	return _loader.ascendancies_by_id.get(id, {})


# Property proxies for indexing
var classes_by_id: Dictionary:
	get: return _loader.classes_by_id

var skill_gems_by_id: Dictionary:
	get: return _loader.skill_gems_by_id

var support_gems_by_id: Dictionary:
	get: return _loader.support_gems_by_id

var spirit_gems_by_id: Dictionary:
	get: return _loader.spirit_gems_by_id

var passive_nodes_by_id: Dictionary:
	get: return _loader.passive_nodes_by_id

var ascendancies_by_id: Dictionary:
	get: return _loader.ascendancies_by_id