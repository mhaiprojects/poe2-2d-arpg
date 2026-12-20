extends Node
## Pixel-Dungeon-style touch: tap/hold to walk, drag to pan the follow camera.

var walk_target: Vector2 = Vector2.INF
var camera_pan_offset: Vector2 = Vector2.ZERO
var map_overlay_pan: Vector2 = Vector2.ZERO

var _touch_down := false
var _touch_id := -1
var _start_pos := Vector2.ZERO
var _panning := false
var _hold_timer := 0.0
var _last_pos := Vector2.ZERO

const TAP_SLOP_PX := 18.0
const PAN_SLOP_PX := 24.0


func _ready() -> void:
	set_process(true)


func clear_walk_target() -> void:
	walk_target = Vector2.INF


func consume_walk_direction(from_pos: Vector2) -> Vector2:
	if walk_target == Vector2.INF:
		return Vector2.ZERO
	var to := walk_target - from_pos
	if to.length_squared() < 20.0 * 20.0:
		walk_target = Vector2.INF
		return Vector2.ZERO
	return to.normalized()


func _input(event: InputEvent) -> void:
	if not MobileInput.is_touch_ui_active():
		return
	if MobileInput.zone_map_open or ZoneMapRegistry.overlay_open:
		return
	if _is_over_touch_hud(event):
		return
	if event is InputEventScreenTouch:
		_on_screen_touch(event)
	elif event is InputEventScreenDrag:
		_on_screen_drag(event)


func _process(delta: float) -> void:
	if _touch_down and not _panning and _start_pos != Vector2.ZERO:
		_hold_timer += delta
		if _hold_timer > 0.28:
			_set_walk_target_from_screen(_last_pos)
	else:
		_hold_timer = 0.0
	if camera_pan_offset.length_squared() > 4.0 and walk_target == Vector2.INF:
		camera_pan_offset = camera_pan_offset.lerp(Vector2.ZERO, delta * 3.0)


func _on_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touch_down:
			return
		_touch_down = true
		_touch_id = event.index
		_start_pos = event.position
		_last_pos = event.position
		_panning = false
		_hold_timer = 0.0
	else:
		if event.index != _touch_id:
			return
		if not _panning:
			_set_walk_target_from_screen(event.position)
		_touch_down = false
		_touch_id = -1
		_panning = false


func _on_screen_drag(event: InputEventScreenDrag) -> void:
	if event.index != _touch_id or not _touch_down:
		return
	var delta_px := event.position - _start_pos
	if not _panning and delta_px.length() > PAN_SLOP_PX:
		_panning = true
		clear_walk_target()
	_last_pos = event.position
	if _panning:
		camera_pan_offset += event.relative * 0.85
		get_viewport().set_input_as_handled()


func _set_walk_target_from_screen(screen_pos: Vector2) -> void:
	var world := _screen_to_world(screen_pos)
	if world == Vector2.INF:
		return
	walk_target = world


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2.INF
	var xform := vp.get_canvas_transform().affine_inverse()
	return xform * screen_pos


func _is_over_touch_hud(event: InputEvent) -> bool:
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch:
		pos = event.position
	elif event is InputEventScreenDrag:
		pos = event.position
	else:
		return false
	var hud := get_tree().get_first_node_in_group("mobile_touch_hud")
	if hud == null:
		return false
	if hud.has_method("blocks_world_touch_at"):
		return bool(hud.call("blocks_world_touch_at", pos))
	return false