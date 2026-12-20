extends CanvasLayer

const _Joystick = preload("res://scenes/ui/virtual_joystick.gd")

var _joystick: Control
var _map_button: Button
var _root: Control
var _visible_when_touch := false


func _ready() -> void:
	add_to_group("mobile_touch_hud")
	layer = 20
	_build_controls()
	_update_visibility()
	MobileInput._detect_touch_platform()
	MobileInput.panel_requested.connect(_on_panel)
	MobileInput.map_toggle_requested.connect(_on_map)
	MobileInput.pause_requested.connect(_on_pause)
	ZoneMapRegistry.overlay_changed.connect(_on_zone_map_overlay)
	MobileInput.skill_pressed.connect(_on_skill)
	get_tree().root.size_changed.connect(_update_visibility)


func _build_controls() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_joystick = _Joystick.new()
	_joystick.name = "VirtualJoystick"
	_root.add_child(_joystick)
	var side := _make_skill_column()
	side.name = "SkillColumn"
	side.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_root.add_child(side)
	var top := HBoxContainer.new()
	top.name = "TopTouchBar"
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	top.add_theme_constant_override("separation", 8)
	_root.add_child(top)
	for spec in [
		["Inv", "InventoryModal"],
		["Chr", "CharacterModal"],
		["Gems", "GemsModal"],
		["Tree", "PassiveModal"],
		["Map", "zone_map"],
		["Menu", "pause"],
	]:
		var btn := _touch_button(spec[0], spec[1])
		if spec[1] == "zone_map":
			_map_button = btn
		top.add_child(btn)
	var flasks := HBoxContainer.new()
	flasks.name = "FlaskBar"
	flasks.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	flasks.add_theme_constant_override("separation", 10)
	_root.add_child(flasks)
	flasks.add_child(_touch_button("F1", "flask_1"))
	flasks.add_child(_touch_button("F2", "flask_2"))
	_relayout_touch_controls()
	get_tree().root.size_changed.connect(_relayout_touch_controls)


func _make_skill_column() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(_touch_button("Atk", "skill_primary"))
	v.add_child(_touch_button("Spr", "skill_secondary"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_touch_button("Q", "skill_1"))
	row.add_child(_touch_button("E", "skill_2"))
	v.add_child(row)
	v.add_child(_touch_button("R", "skill_ult"))
	v.add_child(_touch_button("Roll", "dodge"))
	return v


func _touch_button(text: String, action: String) -> Button:
	var b := Button.new()
	b.text = text
	var min_sz := MobileInput.scaled_touch_min()
	b.custom_minimum_size = Vector2(min_sz, min_sz)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func() -> void:
		_on_touch_action(action)
	)
	return b


func _on_touch_action(action: String) -> void:
	match action:
		"zone_map":
			MobileInput.request_map_toggle()
		"pause":
			MobileInput.request_pause()
		"CharacterModal":
			MobileInput.request_panel("InventoryModal")
		"InventoryModal", "GemsModal", "PassiveModal":
			MobileInput.request_panel(action)
		_:
			MobileInput.emit_skill(action)


func _on_panel(panel_id: StringName) -> void:
	var main := get_tree().get_first_node_in_group("main_scene")
	if main != null and main.has_method("_toggle_modal"):
		main.call("_toggle_modal", String(panel_id))


func _on_map() -> void:
	var main := get_tree().get_first_node_in_group("main_scene")
	if main != null and main.has_method("_toggle_zone_map"):
		main.call("_toggle_zone_map")


func _on_pause() -> void:
	var main := get_tree().get_first_node_in_group("main_scene")
	if main != null and main.has_method("_toggle_modal"):
		main.call("_toggle_modal", "PauseModal")


func _on_skill(action_id: StringName) -> void:
	Input.action_press(String(action_id))
	Input.action_release(String(action_id))


func _on_zone_map_overlay(open: bool) -> void:
	if _root != null:
		_root.visible = not open
	if open:
		visible = false
		if _joystick != null:
			_joystick.visible = false
	else:
		_update_visibility()


func _update_visibility() -> void:
	_visible_when_touch = MobileInput.touch_hud_should_show() and _in_gameplay()
	visible = _visible_when_touch
	if _joystick != null:
		_joystick.visible = _visible_when_touch


func _in_gameplay() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	return player != null


func _process(_delta: float) -> void:
	if MobileInput.is_touch_ui_active() != _visible_when_touch:
		_update_visibility()


func map_button_canvas_rect() -> Rect2:
	if _map_button == null or not is_instance_valid(_map_button):
		return Rect2()
	return _map_button.get_global_rect()


func blocks_world_touch_at(screen_pos: Vector2) -> bool:
	if not visible or _root == null or not _root.visible:
		return false
	if _joystick != null and _joystick.visible:
		var jr := _joystick.get_global_rect()
		if jr.has_point(screen_pos):
			return true
	for node_name in ["TopTouchBar", "SkillColumn", "FlaskBar"]:
		var c := _root.get_node_or_null(node_name)
		if c is Control and (c as Control).visible:
			if (c as Control).get_global_rect().has_point(screen_pos):
				return true
	return false


func _relayout_touch_controls() -> void:
	if _root == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var portrait := vp.y > vp.x
	var min_sz := MobileInput.scaled_touch_min()
	var skill := _root.get_node_or_null("SkillColumn")
	if skill is Control:
		(skill as Control).offset_left = -minf(240.0, vp.x * 0.32)
		(skill as Control).offset_top = -minf(280.0, vp.y * 0.42)
		(skill as Control).offset_bottom = -8
		(skill as Control).offset_right = -8
	var top := _root.get_node_or_null("TopTouchBar")
	if top is Control:
		var bar_h := min_sz + 12.0
		(top as Control).offset_top = 6 if not portrait else 12
		(top as Control).offset_bottom = (top as Control).offset_top + bar_h
		(top as Control).offset_left = -minf(420.0, vp.x - 8)
		(top as Control).offset_right = -8
	var flasks := _root.get_node_or_null("FlaskBar")
	if flasks is Control:
		(flasks as Control).offset_left = minf(200.0, vp.x * 0.26)
		(flasks as Control).offset_bottom = -8
		(flasks as Control).offset_top = -min_sz - 16
	if _joystick != null and _joystick.has_method("set_radius"):
		_joystick.call("set_radius", minf(72.0, vp.x * 0.14))