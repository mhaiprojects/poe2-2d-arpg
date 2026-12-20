extends Control

var _stick_center: Vector2 = Vector2.ZERO
var _dragging := false
var _radius := 56.0
var _knob := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	custom_minimum_size = Vector2(160, 160)
	offset_left = 12
	offset_bottom = -12
	offset_top = -172
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_radius()


func set_radius(r: float) -> void:
	_radius = clampf(r, 40.0, 88.0)
	_apply_radius()
	queue_redraw()


func _apply_radius() -> void:
	var dim := _radius * 2.0 + 32.0
	custom_minimum_size = Vector2(dim, dim)
	offset_top = -dim - 8


func _draw() -> void:
	var base := Vector2(80, 80)
	_stick_center = base
	draw_circle(base, _radius, Color(0.08, 0.1, 0.14, 0.55))
	draw_arc(base, _radius, 0, TAU, 48, Color(0.45, 0.38, 0.25, 0.85), 2.0)
	var knob_pos := base + _knob
	draw_circle(knob_pos, 26.0, Color(0.22, 0.28, 0.38, 0.85))
	draw_arc(knob_pos, 26.0, 0, TAU, 32, Color(0.75, 0.62, 0.35, 0.9), 2.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_update_knob(event.position)
		else:
			_dragging = false
			_knob = Vector2.ZERO
			MobileInput.set_virtual_move(Vector2.ZERO)
			queue_redraw()
	elif event is InputEventScreenDrag and _dragging:
		_update_knob(event.position)


func _update_knob(local_pos: Vector2) -> void:
	var delta := local_pos - _stick_center
	if delta.length() > _radius:
		delta = delta.normalized() * _radius
	_knob = delta
	var move := delta / _radius
	MobileInput.set_virtual_move(move)
	queue_redraw()