extends Control

const _Draw = preload("res://src/world/zone_map_drawing.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")

enum ViewMode { AREA, CAMPAIGN }

var _view_mode := ViewMode.AREA
var _touch_close_btn: Button
var _map_pan := Vector2.ZERO


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
	z_index = 50
	if not ZoneMapRegistry.overlay_changed.is_connected(_on_registry_overlay):
		ZoneMapRegistry.overlay_changed.connect(_on_registry_overlay)
	_touch_close_btn = Button.new()
	_touch_close_btn.name = "TouchCloseMap"
	_touch_close_btn.text = "Close Map"
	_touch_close_btn.visible = false
	_touch_close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_touch_close_btn.offset_left = -132
	_touch_close_btn.offset_top = 8
	_touch_close_btn.offset_right = -8
	_touch_close_btn.offset_bottom = 52
	_touch_close_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch_close_btn.z_index = 256
	_touch_close_btn.pressed.connect(hide_overlay)
	add_child(_touch_close_btn)
	get_viewport().size_changed.connect(_relayout_close_button)


func _on_registry_overlay(open: bool) -> void:
	if not open and visible:
		hide_overlay()


func _gui_input(event: InputEvent) -> void:
	if _try_close_touch(event):
		return
	if event is InputEventScreenDrag and _touch_close_btn.visible:
		_map_pan += event.relative * 0.65
		queue_redraw()
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var vp := get_viewport_rect().size
		var tab_h := 36.0
		var area_rect := Rect2(16, 8, 120, tab_h)
		var camp_rect := Rect2(140, 8, 140, tab_h)
		if area_rect.has_point(event.position):
			_view_mode = ViewMode.AREA
			queue_redraw()
			accept_event()
		elif camp_rect.has_point(event.position):
			_view_mode = ViewMode.CAMPAIGN
			queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and _touch_close_btn.visible:
		_map_pan += event.relative * 0.65
		queue_redraw()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.is_action_pressed("toggle_zone_map"):
		hide_overlay()
		get_viewport().set_input_as_handled()


func show_overlay() -> void:
	visible = true
	_view_mode = ViewMode.AREA
	_map_pan = Vector2.ZERO
	MobileInput.set_zone_map_open(true)
	ZoneMapRegistry.set_overlay_open(true)
	if _touch_close_btn != null:
		_touch_close_btn.visible = MobileInput.is_touch_ui_active()
		_relayout_close_button()
	queue_redraw()


func hide_overlay() -> void:
	visible = false
	if _touch_close_btn != null:
		_touch_close_btn.visible = false
	MobileInput.set_zone_map_open(false)
	ZoneMapRegistry.set_overlay_open(false)


func _try_close_touch(event: InputEvent) -> bool:
	if not visible or _touch_close_btn == null or not _touch_close_btn.visible:
		return false
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
	else:
		return false
	if pressed and _close_hit_rect().has_point(pos):
		hide_overlay()
		accept_event()
		return true
	return false


func _close_hit_rect() -> Rect2:
	return _touch_close_btn.get_global_rect().grow(20.0)


func _relayout_close_button() -> void:
	if _touch_close_btn == null:
		return
	var vp := get_viewport_rect().size
	var portrait := vp.y > vp.x
	var min_h := MobileInput.scaled_touch_min()
	_touch_close_btn.custom_minimum_size = Vector2(minf(280.0, vp.x - 32.0), min_h)
	if portrait:
		_touch_close_btn.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_touch_close_btn.offset_left = 16
		_touch_close_btn.offset_right = -16
		_touch_close_btn.offset_bottom = -12
		_touch_close_btn.offset_top = -min_h - 20
	else:
		_touch_close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_touch_close_btn.offset_left = -maxf(160.0, min_h * 3.2)
		_touch_close_btn.offset_top = 8
		_touch_close_btn.offset_right = -8
		_touch_close_btn.offset_bottom = 8 + min_h


func normalized_touch_close_rect() -> Dictionary:
	if _touch_close_btn == null or not _touch_close_btn.visible:
		return {}
	var vp := get_viewport_rect().size
	var r := _close_hit_rect()
	if vp.x < 1.0:
		return {}
	return {
		"cx": (r.position.x + r.size.x * 0.5) / vp.x,
		"cy": (r.position.y + r.size.y * 0.5) / vp.y,
	}


func toggle() -> void:
	if ZoneMapRegistry.current_zone_id.is_empty():
		return
	if visible:
		hide_overlay()
	else:
		show_overlay()


func is_overlay_open() -> bool:
	return visible


func _draw() -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 0.88), true)
	_draw_tabs(vp)
	var title := ZoneMapRegistry.current_zone_id.replace("_", " ")
	draw_string(ThemeDB.fallback_font, Vector2(24, 48), "Area Map — %s" % title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.82, 0.55))
	if _view_mode == ViewMode.AREA:
		var panel := Rect2(24, 58, vp.x - 48, vp.y - 82)
		panel.position += _map_pan
		draw_rect(panel, Color(0.05, 0.06, 0.09, 0.94), true)
		draw_rect(panel, Color(0.45, 0.38, 0.22), false, 2)
		_Draw.draw_terrain_map(self, panel, ZoneMapRegistry.current_zone_id, true, 1.15)
		draw_string(ThemeDB.fallback_font, Vector2(24, vp.y - 18), "[Tab] close", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.65, 0.62, 0.55))
	else:
		_draw_campaign_graph(vp)


func _draw_tabs(vp: Vector2) -> void:
	var area_rect := Rect2(16, 8, 120, 28)
	var camp_rect := Rect2(140, 8, 140, 28)
	var area_col := Color(0.18, 0.2, 0.28, 0.95) if _view_mode == ViewMode.AREA else Color(0.1, 0.11, 0.16, 0.85)
	var camp_col := Color(0.18, 0.2, 0.28, 0.95) if _view_mode == ViewMode.CAMPAIGN else Color(0.1, 0.11, 0.16, 0.85)
	draw_rect(area_rect, area_col, true)
	draw_rect(camp_rect, camp_col, true)
	draw_string(ThemeDB.fallback_font, area_rect.position + Vector2(12, 20), "Area Map", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.8, 0.6))
	draw_string(ThemeDB.fallback_font, camp_rect.position + Vector2(12, 20), "Campaign", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.8, 0.6))


func _draw_campaign_graph(vp: Vector2) -> void:
	var panel := Rect2(24, 58, vp.x - 48, vp.y - 82)
	draw_rect(panel, Color(0.06, 0.07, 0.1, 0.92), true)
	draw_rect(panel, Color(0.45, 0.38, 0.22), false, 2)
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(12, 22), "Campaign progression (secondary)", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.85, 0.78, 0.55))
	var nodes: Array = ZoneMapRegistry.layout_nodes()
	var edges: Array = ZoneMapRegistry.layout_edges()
	var node_pos: Dictionary = {}
	for n: Variant in nodes:
		var d: Dictionary = n
		var id := String(d.get("zone_id", ""))
		node_pos[id] = panel.position + Vector2(
			float(d.get("x", 0.5)) * panel.size.x,
			36.0 + float(d.get("y", 0.5)) * (panel.size.y - 48.0)
		)
	for e: Variant in edges:
		if e is Array and e.size() >= 2:
			var a: Vector2 = node_pos.get(e[0], Vector2.ZERO)
			var b: Vector2 = node_pos.get(e[1], Vector2.ZERO)
			if a != Vector2.ZERO and b != Vector2.ZERO:
				draw_line(a, b, Color(0.35, 0.32, 0.28), 2.0)
	var visited: Array = ZoneMapRegistry.visited_zone_ids()
	var label_idx := 0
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
		var thumb := _Pixel.texture(_Pixel.zone_basemap_for_zone(id))
		if thumb != null and seen:
			var sz := 40.0 if current else 32.0
			draw_texture_rect(thumb, Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false)
		draw_circle(p, 9.0 if current else 6.0, col)
		var short := id.replace("a1_", "").replace("a2_", "").replace("a3_", "")
		var loff := _Draw.poi_label_offset(label_idx)
		draw_string(ThemeDB.fallback_font, p + loff, short, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.75, 0.75, 0.8))
		label_idx += 1