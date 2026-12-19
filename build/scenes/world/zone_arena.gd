extends Node2D
class_name ZoneArena

const _Renderer = preload("res://scenes/world/procedural_arena_renderer.gd")
const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _Spawner = preload("res://src/enemies/enemy_spawner.gd")
const _EndgameHost = preload("res://src/endgame/endgame_zone_host.gd")

@export var zone_id: String = "a1_clearfell"
@export var endgame_map: bool = false
@export var endgame_mechanics: Array[String] = []

var _renderer: Node2D
var _loader: RefCounted


func _ready() -> void:
	_loader = _PackLoader.new()
	_loader.load_all()
	var zone: Dictionary = _loader.get_zone(zone_id)
	var biome := String(zone.get("biome", "ogham_dark_gothic"))
	_renderer = _Renderer.new()
	_renderer.arena_size = Vector2(1200, 900)
	_renderer.setup(biome, hash(zone_id))
	_renderer.position = Vector2(-600, -450)
	add_child(_renderer)
	_spawn_player()
	_spawn_boundary()
	_spawn_monsters(zone)
	if endgame_map and not endgame_mechanics.is_empty():
		var host: Node = _EndgameHost.new()
		host.name = "EndgameZoneHost"
		add_child(host)
		host.call("setup", endgame_mechanics)


func _spawn_player() -> void:
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	if player_scene == null:
		return
	var player: CharacterBody2D = player_scene.instantiate()
	player.position = Vector2(0, 0)
	add_child(player)
	attach_follow_camera(player)


func attach_follow_camera(player: Node2D) -> void:
	var cam := Camera2D.new()
	cam.name = "FollowCamera"
	cam.enabled = true
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 10.0
	cam.limit_left = -580
	cam.limit_top = -430
	cam.limit_right = 580
	cam.limit_bottom = 430
	var view_size := Vector2(1280.0, 720.0)
	var playable := Vector2(1160.0, 860.0)
	var zoom_factor := minf(view_size.x / playable.x, view_size.y / playable.y)
	cam.zoom = Vector2(zoom_factor, zoom_factor)
	player.add_child(cam)
	cam.call_deferred("make_current")


func _spawn_boundary() -> void:
	var static_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1180, 880)
	shape.shape = rect
	shape.position = Vector2.ZERO
	static_body.add_child(shape)
	add_child(static_body)


func get_zone_id() -> String:
	return zone_id


func get_area_level() -> int:
	return int(_loader.get_zone(zone_id).get("area_level", 1))


func get_spawn_table_id() -> String:
	return String(_loader.get_zone(zone_id).get("spawn_table_id", ""))


func _spawn_monsters(zone: Dictionary) -> void:
	var table_id := String(zone.get("spawn_table_id", ""))
	if table_id.is_empty():
		return
	var spawner: Node2D = _Spawner.new()
	spawner.name = "EnemySpawner"
	add_child(spawner)
	spawner.call("setup", _loader, table_id, int(zone.get("area_level", 1)), hash(zone_id))