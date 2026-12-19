extends Node
## Loads and indexes JSON data packs under res://data/. Expanded in checkpoint 2.

var _loaded: bool = false


func is_loaded() -> bool:
	return _loaded


func _ready() -> void:
	pass