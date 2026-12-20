extends Node
## Per-zone fog-of-war, POIs, and campaign overlay graph.

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Grid = preload("res://src/world/zone_exploration_grid.gd")
const _WorldEnc = preload("res://src/world/world_encounters.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")

var layout: Dictionary = {}
var _grids: Dictionary = {}
var _pois: Dictionary = {}
var _visited_zones: Dictionary = {}
var overlay_open: bool = false
var current_zone_id: String = ""
var arena_origin: Vector2 = Vector2(-600, -450)
var arena_size: Vector2 = Vector2(1200, 900)

signal overlay_changed(open: bool)


func _ready() -> void:
	var f := FileAccess.open("res://data/zone_map_layout.json", FileAccess.READ)
	if f != null:
		layout = JSON.parse_string(f.get_as_text()) as Dictionary
		if layout == null:
			layout = {}


func reset_for_new_game() -> void:
	_grids.clear()
	_pois.clear()
	_visited_zones.clear()
	overlay_open = false
	current_zone_id = ""


func on_zone_entered(zone_id: String, zone_def: Dictionary, loader: RefCounted) -> void:
	current_zone_id = zone_id
	if not _grids.has(zone_id):
		var grid: RefCounted = _Grid.new()
		grid.call("seed_organic_start", hash(zone_id))
		_grids[zone_id] = grid
	_visited_zones[zone_id] = true
	_build_zone_pois(zone_id, zone_def, loader)


func _build_zone_pois(zone_id: String, zone_def: Dictionary, loader: RefCounted) -> void:
	var list: Array = []
	var enc := _WorldEnc.new(loader, hash(zone_id))
	var shrine := enc.roll_shrine_for_zone(zone_id, hash(zone_id))
	if not shrine.is_empty():
		list.append({
			"id": "shrine",
			"type": "shrine",
			"label": String(shrine.get("display_name", "Shrine")),
			"world_pos": Vector2(220, -120),
			"icon": "poi_shrine.png",
		})
	var box := enc.roll_strongbox(int(zone_def.get("area_level", 1)))
	if not box.is_empty():
		list.append({
			"id": "strongbox",
			"type": "strongbox",
			"label": String(box.get("display_name", "Strongbox")),
			"world_pos": Vector2(-280, 160),
			"icon": "poi_strongbox.png",
		})
	if bool(zone_def.get("is_boss_arena", false)):
		list.append({
			"id": "boss",
			"type": "boss",
			"label": "Boss",
			"world_pos": Vector2(380, 60),
			"icon": "poi_boss.png",
		})
	var next_z := String(zone_def.get("next_zone_id", ""))
	if not next_z.is_empty():
		list.append({
			"id": "exit",
			"type": "exit",
			"label": "Exit",
			"world_pos": Vector2(520, -200),
			"icon": "poi_exit.png",
			"next_zone_id": next_z,
		})
	var is_hub := _is_hub_zone(zone_id)
	if is_hub:
		list.append({
			"id": "waypoint",
			"type": "waypoint",
			"label": "Waypoint",
			"world_pos": Vector2(-80, 40),
			"icon": "poi_waypoint.png",
		})
		list.append({
			"id": "vendor",
			"type": "vendor",
			"label": "Gamble",
			"world_pos": Vector2(-200, -60),
			"icon": "poi_vendor.png",
		})
	_pois[zone_id] = list


func tick_player_position(world_pos: Vector2) -> void:
	if current_zone_id.is_empty() or not _grids.has(current_zone_id):
		return
	var grid: RefCounted = _grids[current_zone_id]
	grid.call("reveal_at_world", world_pos, arena_origin, arena_size, 2)


func get_grid(zone_id: String) -> RefCounted:
	return _grids.get(zone_id, null)


func get_pois(zone_id: String) -> Array:
	return _pois.get(zone_id, [])


func toggle_overlay() -> bool:
	overlay_open = not overlay_open
	return overlay_open


func set_overlay_open(open: bool) -> void:
	overlay_open = open
	overlay_changed.emit(open)


func visited_zone_ids() -> Array:
	return _visited_zones.keys()


func layout_nodes() -> Array:
	return layout.get("nodes", [])


func layout_edges() -> Array:
	return layout.get("edges", [])


func poi_texture(icon_name: String) -> Texture2D:
	return _Pixel.texture(icon_name)


func _is_hub_zone(zone_id: String) -> bool:
	for n: Variant in layout_nodes():
		var d: Dictionary = n
		if String(d.get("zone_id", "")) == zone_id:
			return bool(d.get("is_hub", false))
	return false