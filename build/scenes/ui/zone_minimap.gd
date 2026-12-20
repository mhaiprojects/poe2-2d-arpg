extends Control

const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _GridClass = preload("res://src/world/zone_exploration_grid.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(128, 128)


func _draw() -> void:
	var zone_id := ZoneMapRegistry.current_zone_id
	if zone_id.is_empty():
		return
	var grid: RefCounted = ZoneMapRegistry.get_grid(zone_id)
	if grid == null:
		return
	var inner := size - Vector2(8, 8)
	var origin := Vector2(4, 4)
	# frame
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.85), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.45, 0.28, 0.9), false, 2.0)
	var cols: int = _GridClass.COLS
	var rows: int = _GridClass.ROWS
	var cw := inner.x / float(cols)
	var ch := inner.y / float(rows)
	for row in rows:
		for col in cols:
			var explored: bool = grid.call("is_explored", col, row)
			var c := Color(0.14, 0.16, 0.22, 0.95) if explored else Color(0.05, 0.05, 0.08, 0.75)
			draw_rect(Rect2(origin + Vector2(col * cw, row * ch), Vector2(cw + 0.5, ch + 0.5)), c, true)
	var pois: Array = ZoneMapRegistry.get_pois(zone_id)
	for poi: Variant in pois:
		var p: Dictionary = poi
		var wp: Vector2 = p.get("world_pos", Vector2.ZERO)
		var cell: Vector2i = grid.call("world_to_cell", wp, ZoneMapRegistry.arena_origin, ZoneMapRegistry.arena_size)
		var px := origin + Vector2((cell.x + 0.5) * cw, (cell.y + 0.5) * ch)
		draw_circle(px, 3.0, _poi_color(String(p.get("type", ""))))
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var pc: Vector2i = grid.call(
			"world_to_cell",
			player.global_position,
			ZoneMapRegistry.arena_origin,
			ZoneMapRegistry.arena_size
		)
		var pp := origin + Vector2((pc.x + 0.5) * cw, (pc.y + 0.5) * ch)
		draw_circle(pp, 4.0, Color(0.95, 0.92, 0.55))
		draw_circle(pp, 5.0, Color.WHITE, false, 1.0)


func _poi_color(t: String) -> Color:
	match t:
		"boss":
			return Color(0.75, 0.2, 0.85)
		"waypoint":
			return Color(0.35, 0.85, 0.95)
		"exit":
			return Color(0.45, 0.95, 1.0)
		"shrine":
			return Color(0.4, 0.9, 0.55)
		"strongbox":
			return Color(0.95, 0.7, 0.25)
		"vendor":
			return Color(0.95, 0.8, 0.35)
		_:
			return Color.WHITE


func _process(_delta: float) -> void:
	queue_redraw()