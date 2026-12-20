extends Control

const _Draw = preload("res://src/world/zone_map_drawing.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(128, 128)


func _draw() -> void:
	var zone_id := ZoneMapRegistry.current_zone_id
	if zone_id.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.12, 0.9), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.45, 0.28, 0.9), false, 2.0)
	_Draw.draw_terrain_map(self, Rect2(Vector2.ZERO, size), zone_id, false, 0.65, false)
	draw_string(ThemeDB.fallback_font, Vector2(6, 14), "Map", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.78, 0.55))


func _process(_delta: float) -> void:
	queue_redraw()