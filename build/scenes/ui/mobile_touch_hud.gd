extends CanvasLayer

const _Joystick = preload("res://scenes/ui/virtual_joystick.gd")

var _joystick: Control
var _visible_when_touch := false


func _ready() -> void:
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
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_joystick = _Joystick.new()
	_joystick.name = "VirtualJoystick"
	root.add_child(_joystick)
	var side := _make_skill_column()
	side.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	side.offset_left = -220
	side.offset_top = -260
	root.add_child(side)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left = -420
	top.offset_bottom = 64
	top.add_theme_constant_override("separation", 8)
	root.add_child(top)
	for spec in [
		["Inv", "InventoryModal"],
		["Chr", "CharacterModal"],
		["Gems", "GemsModal"],
		["Tree", "PassiveModal"],
		["Map", "zone_map"],
		["Menu", "pause"],
	]:
		top.add_child(_touch_button(spec[0], spec[1]))
	var flasks := HBoxContainer.new()
	flasks.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	flasks.offset_left = 200
	flasks.offset_bottom = -12
	flasks.offset_top = -72
	flasks.add_theme_constant_override("separation", 10)
	root.add_child(flasks)
	flasks.add_child(_touch_button("F1", "flask_1"))
	flasks.add_child(_touch_button("F2", "flask_2"))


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


func _on_zone_map_overlay(_open: bool) -> void:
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