extends Node
## Touch / mobile UI input bridge; desktop keyboard+mouse unchanged.

signal panel_requested(panel_id: StringName)
signal map_toggle_requested
signal pause_requested
signal skill_pressed(action_id: StringName)

var touch_mode: bool = false
var debug_touch_override: bool = false
var virtual_move: Vector2 = Vector2.ZERO
var virtual_aim: Vector2 = Vector2.RIGHT
var zone_map_open: bool = false

const MIN_TOUCH_PX := 44.0


func _ready() -> void:
	_detect_touch_platform()
	get_tree().root.size_changed.connect(_on_root_resized)


func _detect_touch_platform() -> void:
	if DisplayServer.is_touchscreen_available():
		touch_mode = true
	if OS.has_feature("web"):
		if JavaScriptBridge.eval(
				"(function(){if(typeof window==='undefined')return false;"
				+ "var q=new URLSearchParams(window.location.search);if(q.get('touch')==='1')return true;"
				+ "var coarse=window.matchMedia&&matchMedia('(pointer: coarse)').matches;"
				+ "return(navigator.maxTouchPoints>0&&coarse)||(coarse&&'ontouchstart'in window);})()"
		):
			touch_mode = true
	if debug_touch_override:
		touch_mode = true


func force_touch_mode(enabled: bool) -> void:
	debug_touch_override = enabled
	touch_mode = enabled


func is_touch_ui_active() -> bool:
	if debug_touch_override:
		return touch_mode
	if not touch_mode:
		return false
	if OS.has_feature("web"):
		if JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('touch')==='1'"):
			return true
		var vp := get_viewport().get_visible_rect().size
		# Wide landscape web = keyboard/mouse desktop; no touch chrome unless ?touch=1.
		if vp.x >= 1024.0 and vp.y >= 580.0 and vp.x > vp.y * 1.15:
			return false
		if vp.x >= 1180.0 and vp.y >= 640.0 and vp.y < vp.x:
			return false
		var narrow := vp.x < 1180.0 or vp.y > vp.x
		return narrow
	return touch_mode


func get_move_vector() -> Vector2:
	if touch_mode and virtual_move.length_squared() > 0.01:
		return virtual_move.normalized()
	if touch_mode and TouchWorldNav != null:
		var player := get_tree().get_first_node_in_group("player")
		if player is Node2D:
			var tap_dir: Vector2 = TouchWorldNav.consume_walk_direction((player as Node2D).global_position)
			if tap_dir.length_squared() > 0.01:
				return tap_dir
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func get_aim_direction(from_pos: Vector2) -> Vector2:
	if touch_mode and virtual_aim.length_squared() > 0.01:
		return virtual_aim.normalized()
	var m := get_viewport().get_mouse_position()
	var world := from_pos
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		world = player.global_position
	# approximate aim from screen center offset when not touch
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		var ms := get_viewport().get_mouse_position()
		var canvas_xform := get_viewport().get_canvas_transform().affine_inverse()
		var wpos: Vector2 = canvas_xform * ms
		var dir := wpos - from_pos
		if dir.length_squared() > 0.01:
			return dir.normalized()
	return Vector2.RIGHT


func set_virtual_move(vec: Vector2) -> void:
	virtual_move = vec


func set_virtual_aim(dir: Vector2) -> void:
	virtual_aim = dir


func viewport_is_portrait() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.y > s.x


func scaled_touch_min() -> float:
	var vp := get_viewport()
	if vp == null:
		return MIN_TOUCH_PX
	var s := vp.get_visible_rect().size
	if s.x < 1.0 or s.y < 1.0:
		return MIN_TOUCH_PX
	var scale := minf(s.x / 1280.0, s.y / 720.0)
	return maxf(MIN_TOUCH_PX, MIN_TOUCH_PX * scale)


func _on_root_resized() -> void:
	# re-check web query on resize (export iframe)
	if OS.has_feature("web"):
		_detect_touch_platform()


func request_panel(panel_id: String) -> void:
	panel_requested.emit(StringName(panel_id))


func request_map_toggle() -> void:
	map_toggle_requested.emit()


func request_pause() -> void:
	pause_requested.emit()


func emit_skill(action_id: String) -> void:
	skill_pressed.emit(StringName(action_id))


func set_zone_map_open(open: bool) -> void:
	zone_map_open = open


func touch_hud_should_show() -> bool:
	return is_touch_ui_active() and not zone_map_open and not ZoneMapRegistry.overlay_open