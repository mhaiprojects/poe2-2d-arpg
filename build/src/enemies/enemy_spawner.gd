extends Node2D
class_name EnemySpawner

const _EnemyScript = preload("res://scenes/enemies/campaign_enemy.gd")
const _Simulator = preload("res://src/enemies/combat_simulator.gd")

@export var spawn_table_id: String = ""
@export var area_level: int = 1
@export var rng_seed: int = 12345

var _loader: RefCounted


func setup(loader: RefCounted, table_id: String, level: int, seed: int = 12345) -> void:
	_loader = loader
	spawn_table_id = table_id
	area_level = level
	rng_seed = seed
	spawn_pack()


func spawn_pack() -> void:
	if _loader == null or spawn_table_id.is_empty():
		return
	var sim_units: Array = _Simulator.spawn_pack(_loader, spawn_table_id, area_level, rng_seed)
	for u: Variant in sim_units:
		var su = u
		var arch := String(su.archetype_id)
		var def: Dictionary = _loader.get_monster(arch)
		if def.is_empty():
			def = _loader.get_boss(arch)
		var enemy: CharacterBody2D = _EnemyScript.new()
		var pos := Vector2(randf_range(-980, 980), randf_range(-760, 760))
		if pos.length() < 260.0:
			pos = pos.normalized() * randf_range(260.0, 900.0)
		enemy.position = pos
		add_child(enemy)
		enemy.call("setup_from_def", _loader, def, area_level)