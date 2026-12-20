extends Control

signal class_picked(class_id: String)
signal endgame_sandbox_picked(class_id: String)
signal continue_requested

const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _PixelTheme = preload("res://src/ui/pixel_ui_theme.gd")

const DESIGN_SIZE := Vector2(1280, 720)
const FOOTER_HEIGHT := 72.0

var _loader: RefCounted
var _class_defs: Array[Dictionary] = []
var _selected_id: String = ""
var _detail_title: Label
var _detail_body: Label
var _detail_portrait: TextureRect
var _play_btn: Button
var _sandbox_btn: Button
var _grid: GridContainer
var _footer: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_loader = _PackLoader.new()
	_loader.load_all()
	for cid: String in _loader.classes_by_id.keys():
		_class_defs.append(_loader.classes_by_id[cid] as Dictionary)
	_class_defs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("display_name", "")) < String(b.get("display_name", ""))
	)
	_build_ui()
	if not get_tree().root.size_changed.is_connected(_on_viewport_resized):
		get_tree().root.size_changed.connect(_on_viewport_resized)
	call_deferred("_refresh_layout_meta")


func _on_viewport_resized() -> void:
	if _grid != null:
		_grid.columns = 2 if MobileInput.viewport_is_portrait() else 4
	_refresh_layout_meta()


func _refresh_layout_meta() -> void:
	set_meta("layout_ok", _layout_within_design())
	set_meta("play_button_rect", _play_btn.get_global_rect() if _play_btn != null else Rect2())


func _build_ui() -> void:
	_PixelTheme.apply(self)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.07, 0.1, 0.96)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)
	var root := VBoxContainer.new()
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root)
	var header := Label.new()
	header.text = "Path of Exile 2 — Choose Your Class"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 20)
	root.add_child(header)
	if SaveManager.has_save():
		var cont := Button.new()
		var summary: Dictionary = SaveManager.get_save_summary()
		cont.text = "Continue (%s Lv%d)" % [
			String(summary.get("class_id", "?")).capitalize(),
			int(summary.get("level", 1)),
		]
		cont.pressed.connect(_on_continue)
		root.add_child(cont)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_stretch_ratio = 1.0
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "ClassGrid"
	_grid.columns = 2 if MobileInput.viewport_is_portrait() else 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)
	for cdef: Dictionary in _class_defs:
		_grid.add_child(_make_class_card(cdef))
	var detail := PanelContainer.new()
	detail.custom_minimum_size = Vector2(280, 0)
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var dv := VBoxContainer.new()
	detail.add_child(dv)
	_detail_title = Label.new()
	_detail_title.text = "Select a class"
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_detail_title)
	_detail_portrait = TextureRect.new()
	_detail_portrait.name = "DetailPortrait"
	_detail_portrait.custom_minimum_size = Vector2(0, 112)
	_detail_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_detail_portrait.visible = false
	dv.add_child(_detail_portrait)
	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_detail_body)
	_footer = HBoxContainer.new()
	_footer.name = "FooterActions"
	_footer.add_theme_constant_override("separation", 12)
	_footer.custom_minimum_size = Vector2(0, FOOTER_HEIGHT)
	_play_btn = Button.new()
	_play_btn.name = "PlayButton"
	_play_btn.text = "Play"
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.disabled = true
	_play_btn.pressed.connect(_on_play)
	_footer.add_child(_play_btn)
	_sandbox_btn = Button.new()
	_sandbox_btn.name = "SandboxButton"
	_sandbox_btn.text = "Endgame Sandbox"
	_sandbox_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sandbox_btn.pressed.connect(_on_sandbox)
	_footer.add_child(_sandbox_btn)
	root.add_child(_footer)


func _make_class_card(cdef: Dictionary) -> Control:
	var cid := String(cdef.get("id", ""))
	var panel := PanelContainer.new()
	var art_h := 120.0 if MobileInput.viewport_is_portrait() else 112.0
	panel.custom_minimum_size = Vector2(170 if MobileInput.viewport_is_portrait() else 168, 162 if MobileInput.viewport_is_portrait() else 152)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var portrait := TextureRect.new()
	portrait.texture = _Pixel.texture(_Pixel.portrait_texture_for_class(cid))
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.custom_minimum_size = Vector2(0, art_h)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vb.add_child(portrait)
	var rgb: Array = cdef.get("theme_color", [0.4, 0.4, 0.5])
	var accent := ColorRect.new()
	accent.custom_minimum_size = Vector2(0, 2)
	accent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accent.color = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]), 0.85)
	vb.add_child(accent)
	var name_l := Label.new()
	name_l.text = String(cdef.get("display_name", cid.capitalize()))
	name_l.add_theme_font_size_override("font_size", 13)
	vb.add_child(name_l)
	var badge := Label.new()
	badge.text = String(cdef.get("attribute_alignment", "?"))
	badge.add_theme_font_size_override("font_size", 11)
	vb.add_child(badge)
	var weapon := String(cdef.get("starting_weapon_id", "?")).replace("_", " ")
	var skill := String(cdef.get("starting_skill_gem_id", "?")).replace("_", " ")
	var gear_l := Label.new()
	gear_l.text = "%s · %s" % [weapon, skill]
	gear_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gear_l.add_theme_font_size_override("font_size", 10)
	vb.add_child(gear_l)
	var asc: Array = cdef.get("ascendancy_options", [])
	var asc_l := Label.new()
	asc_l.text = "Asc: %s" % ", ".join(asc)
	asc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	asc_l.add_theme_font_size_override("font_size", 9)
	vb.add_child(asc_l)
	var btn := Button.new()
	btn.text = "Pick"
	var touch_min := maxf(40.0, MobileInput.scaled_touch_min())
	btn.custom_minimum_size = Vector2(touch_min, 36.0)
	btn.pressed.connect(_on_select.bind(cid, panel))
	vb.add_child(btn)
	panel.set_meta("class_id", cid)
	return panel


func _on_select(class_id: String, panel: PanelContainer) -> void:
	_selected_id = class_id
	for child: Node in _grid.get_children():
		if child is PanelContainer:
			(child as PanelContainer).modulate = Color(1, 1, 1, 1)
	panel.modulate = Color(1.12, 1.12, 1.04)
	var cdef: Dictionary = _loader.get_character_class(class_id)
	_detail_title.text = String(cdef.get("display_name", class_id))
	var asc: Array = cdef.get("ascendancy_options", [])
	_detail_body.text = (
		"Attributes: %s\nWeapon: %s\nSkill: %s\n\nAscendancies:\n• %s"
		% [
			String(cdef.get("attribute_alignment", "")),
			String(cdef.get("starting_weapon_id", "")),
			String(cdef.get("starting_skill_gem_id", "")),
			"\n• ".join(asc),
		]
	)
	if _detail_portrait != null:
		_detail_portrait.texture = _Pixel.texture(_Pixel.portrait_texture_for_class(class_id))
		_detail_portrait.visible = _detail_portrait.texture != null
	_play_btn.disabled = false
	_refresh_layout_meta()


func _on_play() -> void:
	if _selected_id.is_empty():
		return
	class_picked.emit(_selected_id)
	queue_free()


func _on_sandbox() -> void:
	var cid := _selected_id if not _selected_id.is_empty() else "warrior"
	endgame_sandbox_picked.emit(cid)
	queue_free()


func _on_continue() -> void:
	continue_requested.emit()
	queue_free()


static func design_class_count() -> int:
	var loader: RefCounted = _PackLoader.new()
	loader.load_all()
	return loader.classes_by_id.size()


func layout_within_1280x720() -> bool:
	return bool(get_meta("layout_ok", false))


func play_button_global_rect() -> Rect2:
	return get_meta("play_button_rect", Rect2()) as Rect2


func normalized_rect_for_class_pick(class_id: String) -> Dictionary:
	var vp := get_viewport_rect().size
	if vp.x < 1.0:
		vp = DESIGN_SIZE
	for child: Node in _grid.get_children():
		if child is PanelContainer and String(child.get_meta("class_id", "")) == class_id:
			var pick_btn := _find_pick_button(child)
			var pick_norm := {}
			if pick_btn != null:
				pick_norm = _norm_rect(pick_btn.get_global_rect(), vp)
			return {
				"panel": _norm_rect((child as Control).get_global_rect(), vp),
				"pick": pick_norm,
			}
	return {}


func _find_pick_button(node: Node) -> Button:
	if node is Button and (node as Button).text == "Pick":
		return node as Button
	for c in node.get_children():
		var found := _find_pick_button(c)
		if found != null:
			return found
	return null


static func _norm_rect(r: Rect2, vp: Vector2) -> Dictionary:
	return {
		"x": r.position.x / vp.x,
		"y": r.position.y / vp.y,
		"w": r.size.x / vp.x,
		"h": r.size.y / vp.y,
		"cx": (r.position.x + r.size.x * 0.5) / vp.x,
		"cy": (r.position.y + r.size.y * 0.5) / vp.y,
	}


func normalized_play_rect() -> Dictionary:
	var vp := get_viewport_rect().size
	if vp.x < 1.0:
		vp = DESIGN_SIZE
	if _play_btn == null:
		return {}
	return _norm_rect(_play_btn.get_global_rect(), vp)


func _layout_within_design() -> bool:
	if _play_btn == null:
		return false
	var vp := get_viewport_rect().size
	if vp.x < 8.0 or vp.y < 8.0:
		vp = DESIGN_SIZE
	var play_r := _play_btn.get_global_rect()
	return play_r.size.y > 4.0 and play_r.position.y >= 0.0 and play_r.end.y <= vp.y + 1.0 and play_r.end.x <= vp.x + 1.0