extends Control

@export var title: String = "Inventory & Equipment [I]"

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

var _title_label: Label
var _gold_label: Label
var _bag_grid: GridContainer
var _equip_grid: GridContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(720, 520)
	panel.offset_left = -360
	panel.offset_top = -260
	panel.offset_right = 360
	panel.offset_bottom = 260
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_title_label = Label.new()
	_title_label.text = title
	vb.add_child(_title_label)
	_gold_label = Label.new()
	vb.add_child(_gold_label)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)
	var bag_panel := VBoxContainer.new()
	bag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(bag_panel)
	bag_panel.add_child(_section_label("Bag (12 slots)"))
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 4
	bag_panel.add_child(_bag_grid)
	for i in 12:
		_bag_grid.add_child(_make_slot("bag_%d" % i))
	var equip_panel := VBoxContainer.new()
	equip_panel.custom_minimum_size = Vector2(220, 0)
	body.add_child(equip_panel)
	equip_panel.add_child(_section_label("Equipment"))
	_equip_grid = GridContainer.new()
	_equip_grid.columns = 2
	equip_panel.add_child(_equip_grid)
	for slot_name in ["weapon", "helmet", "body", "gloves", "boots", "belt"]:
		_equip_grid.add_child(_make_equip_slot(slot_name))
	refresh()


func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	return l


func _make_slot(id: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(72, 72)
	p.set_meta("slot_id", id)
	var slot_tex := _Pixel.texture("ui_inv_slot.png")
	if slot_tex != null:
		var frame := TextureRect.new()
		frame.texture = slot_tex
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(frame)
	else:
		var frame_cr := ColorRect.new()
		frame_cr.color = Color(0.1, 0.11, 0.16, 0.95)
		frame_cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame_cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(frame_cr)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(56, 56)
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.add_child(icon)
	return p


func _make_equip_slot(slot_name: String) -> VBoxContainer:
	var vb := VBoxContainer.new()
	var cap := Label.new()
	cap.text = slot_name.capitalize()
	cap.add_theme_font_size_override("font_size", 10)
	vb.add_child(cap)
	var slot := _make_slot("equip_%s" % slot_name)
	slot.custom_minimum_size = Vector2(64, 64)
	vb.add_child(slot)
	vb.set_meta("equip_slot", slot_name)
	return vb


func refresh() -> void:
	if _bag_grid == null:
		return
	var session: RefCounted = SaveManager.active_session
	if session == null:
		_gold_label.text = "Gold: 0"
		_clear_grid(_bag_grid)
		return
	_gold_label.text = "Gold: %d" % int(session.inventory.gold)
	_clear_grid(_bag_grid)
	for i in 12:
		_bag_grid.add_child(_make_slot("bag_%d" % i))
	var bag_idx := 0
	for slot: Variant in session.inventory.bag_slots:
		if slot == null:
			continue
		if bag_idx >= _bag_grid.get_child_count():
			break
		var panel := _bag_grid.get_child(bag_idx) as PanelContainer
		bag_idx += 1
		_apply_item_to_slot(panel, slot)
	if session.equipment.has_method("equipped_summary_lines"):
		_paint_equipment_icons(session)


func _clear_grid(grid: GridContainer) -> void:
	for c in grid.get_children():
		c.queue_free()


func _apply_item_to_slot(panel: PanelContainer, item: Variant) -> void:
	var icon := panel.find_child("Icon", false, false) as TextureRect
	if icon == null:
		return
	icon.texture = _loot_texture_for(item)
	var tip := "item"
	if item.has_method("display_label"):
		tip = String(item.call("display_label"))
	panel.tooltip_text = tip


func _loot_texture_for(item: Variant) -> Texture2D:
	var name := _Pixel.item_icon_for_instance(item)
	return _Pixel.texture(name)


func _paint_equipment_icons(session: RefCounted) -> void:
	var eq: RefCounted = session.equipment
	for child in _equip_grid.get_children():
		if child is VBoxContainer:
			var slot_name: String = String(child.get_meta("equip_slot", ""))
			var slot_panel := child.get_child(1) as PanelContainer
			if slot_panel == null:
				continue
			var item: Variant = eq.equipped.get(slot_name, null) if eq != null else null
			if item != null:
				_apply_item_to_slot(slot_panel, item)


func _process(_delta: float) -> void:
	if visible:
		refresh()