extends Control

const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _GridClass = preload("res://src/world/zone_exploration_grid.gd")


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 50


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.is_action_pressed("toggle_zone_map"):
		hide_overlay()
		get_viewport().set_input_as_handled()


func show_overlay() -> void:
	visible = true
	queue_redraw()


func hide_overlay() -> void:
	visible = false
	ZoneMapRegistry.set_overlay_open(false)


func toggle() -> void:
	if get_tree().get_first_node_in_group("player") == null:
		return
	if visible:
		hide_overlay()
	else:
		show_overlay()
		ZoneMapRegistry.set_overlay_open(true)


func _draw() -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 0.82), true)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(24, 32),
		"Area Map [Tab]",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		18,
		Color(0.9, 0.82, 0.55)
	)
	_draw_campaign_graph(vp)
	_draw_local_fog_map(vp)


func _draw_campaign_graph(vp: Vector2) -> void:
	var panel := Rect2(24, 48, vp.x * 0.42, vp.y - 72)
	draw_rect(panel, Color(0.06, 0.07, 0.1, 0.92), true)
	draw_rect(panel, Color(0.45, 0.38, 0.22), false, 2)
	draw_string(
		ThemeDB.fallback_font,
		panel.position + Vector2(12, 22),
		"Campaign Waypoints",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color(0.85, 0.78, 0.55)
	)
	var nodes: Array = ZoneMapRegistry.layout_nodes()
	var edges: Array = ZoneMapRegistry.layout_edges()
	var node_pos: Dictionary = {}
	for n: Variant in nodes:
		var d: Dictionary = n
		var id := String(d.get("zone_id", ""))
		node_pos[id] = panel.position + Vector2(
			float(d.get("x", 0.5)) * panel.size.x,
			28.0 + float(d.get("y", 0.5)) * (panel.size.y - 40.0)
		)
	for e: Variant in edges:
		if e is Array and e.size() >= 2:
			var a: Vector2 = node_pos.get(e[0], Vector2.ZERO)
			var b: Vector2 = node_pos.get(e[1], Vector2.ZERO)
			if a != Vector2.ZERO and b != Vector2.ZERO:
				draw_line(a, b, Color(0.35, 0.32, 0.28), 2.0)
	var visited: Array = ZoneMapRegistry.visited_zone_ids()
	for n: Variant in nodes:
		var d: Dictionary = n
		var id := String(d.get("zone_id", ""))
		var p: Vector2 = node_pos.get(id, Vector2.ZERO)
		var seen := id in visited
		var current := id == ZoneMapRegistry.current_zone_id
		var col := Color(0.25, 0.28, 0.35) if not seen else Color(0.55, 0.5, 0.38)
		if bool(d.get("is_boss", false)) and seen:
			col = Color(0.7, 0.35, 0.8)
		if current:
			col = Color(0.95, 0.88, 0.45)
		draw_circle(p, 10.0 if current else 7.0, col)
		if bool(d.get("has_waypoint", false)) and seen:
			draw_circle(p, 4.0, Color(0.35, 0.85, 0.95))
		draw_string(ThemeDB.fallback_font, p + Vector2(-24, 18), id.replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.75, 0.75, 0.8))


func _draw_local_fog_map(vp: Vector2) -> void:
	var panel := Rect2(vp.x * 0.46, 48, vp.x * 0.52 - 24, vp.y - 72)
	draw_rect(panel, Color(0.05, 0.06, 0.09, 0.94), true)
	draw_rect(panel, Color(0.45, 0.38, 0.22), false, 2)
	draw_string(
		ThemeDB.fallback_font,
		panel.position + Vector2(12, 22),
		"Current Zone — explored fog",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color(0.85, 0.78, 0.55)
	)
	var zone_id := ZoneMapRegistry.current_zone_id
	var grid: RefCounted = ZoneMapRegistry.get_grid(zone_id)
	if grid == null:
		return
	var cols: int = _GridClass.COLS
	var rows: int = _GridClass.ROWS
	var map_w := panel.size.x - 24
	var map_h := panel.size.y - 36
	var origin := panel.position + Vector2(12, 28)
	var cw := map_w / float(cols)
	var ch := map_h / float(rows)
	for row in rows:
		for col in cols:
			var explored: bool = grid.call("is_explored", col, row)
			var c := Color(0.22, 0.26, 0.34) if explored else Color(0.04, 0.05, 0.07)
			draw_rect(Rect2(origin + Vector2(col * cw, row * ch), Vector2(cw + 0.5, ch + 0.5)), c, true)
	var pois: Array = ZoneMapRegistry.get_pois(zone_id)
	for poi: Variant in pois:
		var pd: Dictionary = poi
		var wp: Vector2 = pd.get("world_pos", Vector2.ZERO)
		var cell: Vector2i = grid.call("world_to_cell", wp, ZoneMapRegistry.arena_origin, ZoneMapRegistry.arena_size)
		var px := origin + Vector2((cell.x + 0.5) * cw, (cell.y + 0.5) * ch)
		draw_circle(px, 5.0, Color.WHITE)
		draw_string(ThemeDB.fallback_font, px + Vector2(6, -4), String(pd.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.9, 0.88, 0.7))
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var pc: Vector2i = grid.call(
			"world_to_cell",
			player.global_position,
			ZoneMapRegistry.arena_origin,
			ZoneMapRegistry.arena_size
		)
		var pp := origin + Vector2((pc.x + 0.5) * cw, (pc.y + 0.5) * ch)
		draw_circle(pp, 6.0, Color(1.0, 0.95, 0.5))