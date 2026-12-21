extends Node2D
class_name ZoneArena

const _Renderer = preload("res://scenes/world/procedural_arena_renderer.gd")
const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _Spawner = preload("res://src/enemies/enemy_spawner.gd")
const _EndgameHost = preload("res://src/endgame/endgame_zone_host.gd")
const _Portal = preload("res://scenes/world/victory_portal.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _ArenaConfig = preload("res://src/world/zone_arena_config.gd")
const _FollowCam = preload("res://scenes/world/follow_camera_2d.gd")

@export var zone_id: String = "a1_clearfell"
@export var endgame_map: bool = false
@export var endgame_mechanics: Array[String] = []

var _renderer: Node2D
var _loader: RefCounted
var _arena_size: Vector2 = _ArenaConfig.DEFAULT_ARENA_SIZE


func _ready() -> void:
	_loader = _PackLoader.new()
	_loader.load_all()
	var zone: Dictionary = _loader.get_zone(zone_id)
	var biome := String(zone.get("biome", "ogham_dark_gothic"))
	if endgame_map:
		biome = "citadel_ashen"
	_arena_size = _ArenaConfig.arena_size_for_zone(zone)
	var origin := _ArenaConfig.origin_for(_arena_size)
	ZoneMapRegistry.arena_size = _arena_size
	ZoneMapRegistry.arena_origin = origin
	_renderer = _Renderer.new()
	_renderer.arena_size = _arena_size
	_renderer.setup(biome, hash(zone_id))
	_renderer.position = origin
	add_child(_renderer)
	_spawn_player()
	_spawn_boundary()
	_spawn_monsters(zone)
	if endgame_map and not endgame_mechanics.is_empty():
		var host: Node = _EndgameHost.new()
		host.name = "EndgameZoneHost"
		add_child(host)
		host.call("setup", endgame_mechanics)
	ZoneMapRegistry.on_zone_entered(zone_id, zone, _loader)
	_spawn_map_poi_markers(zone)
	_spawn_zone_portal(zone)


func _spawn_player() -> void:
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	if player_scene == null:
		return
	var player: CharacterBody2D = player_scene.instantiate()
	player.position = Vector2.ZERO
	add_child(player)
	attach_follow_camera(player)


func attach_follow_camera(player: Node2D) -> void:
	var cam: Camera2D = _FollowCam.new()
	cam.name = "FollowCamera"
	cam.enabled = true
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 10.0
	var margin := 48.0
	var half := _arena_size * 0.5
	cam.limit_left = int(-half.x + margin)
	cam.limit_top = int(-half.y + margin)
	cam.limit_right = int(half.x - margin)
	cam.limit_bottom = int(half.y - margin)
	var view_size := Vector2(1280.0, 720.0)
	if is_inside_tree():
		var vs := get_viewport().get_visible_rect().size
		if vs.x >= 8.0 and vs.y >= 8.0:
			view_size = vs
	var portrait := view_size.y > view_size.x
	var playable := _arena_size - Vector2(margin * 2.0, margin * 2.0)
	var zoom_x := view_size.x / playable.x
	var zoom_y := view_size.y / playable.y
	# Always fill the viewport so the world scrolls (never fit entire arena on desktop).
	var zoom_factor := maxf(zoom_x, zoom_y)
	# Portrait: fill height without overshooting (was 1.1 — left letterboxing on mobile web).
	if portrait:
		zoom_factor *= 0.96
	elif MobileInput.is_touch_ui_active():
		zoom_factor *= 1.02
	cam.zoom = Vector2(zoom_factor, zoom_factor)
	player.add_child(cam)
	cam.call_deferred("make_current")
	var tree := get_tree()
	if tree != null:
		tree.create_timer(0.05).timeout.connect(func() -> void:
			if is_instance_valid(cam):
				cam.make_current()
		)


func _spawn_boundary() -> void:
	var static_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _arena_size - Vector2(64, 64)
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


func _spawn_map_poi_markers(zone: Dictionary) -> void:
	var pois: Array = ZoneMapRegistry.get_pois(zone_id)
	for poi: Variant in pois:
		var p: Dictionary = poi
		var poi_type := String(p.get("type", "waypoint"))
		var world_icon := String(p.get("world_icon", _Pixel.poi_world_icon_for_type(poi_type)))
		var marker := _Pixel.sprite_node(world_icon, 3.25)
		marker.global_position = p.get("world_pos", Vector2.ZERO)
		marker.z_index = 5
		add_child(marker)


func _spawn_zone_portal(zone: Dictionary) -> void:
	var next_z := String(zone.get("next_zone_id", ""))
	if next_z.is_empty():
		return
	var pois: Array = ZoneMapRegistry.get_pois(zone_id)
	var portal_pos := Vector2(1080, -420)
	for poi: Variant in pois:
		var p: Dictionary = poi
		if String(p.get("type", "")) == "exit":
			portal_pos = p.get("world_pos", portal_pos)
			break
	var portal: Area2D = _Portal.new()
	portal.next_zone_id = next_z
	portal.global_position = portal_pos
	portal.portal_entered.connect(_on_portal_entered)
	add_child(portal)


func _on_portal_entered(next_zone_id: String) -> void:
	var main := get_tree().get_first_node_in_group("main_scene")
	if main != null and main.has_method("_start_zone"):
		main.call("_start_zone", next_zone_id)


func _spawn_monsters(zone: Dictionary) -> void:
	var table_id := String(zone.get("spawn_table_id", ""))
	if table_id.is_empty():
		return
	var spawner: Node2D = _Spawner.new()
	spawner.name = "EnemySpawner"
	add_child(spawner)
	spawner.call("setup", _loader, table_id, int(zone.get("area_level", 1)), hash(zone_id))