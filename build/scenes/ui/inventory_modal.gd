extends Control

@export var title: String = "Inventory & Equipment [I]"

var _title_label: Label
var _body_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560, 420)
	panel.offset_left = -280
	panel.offset_top = -210
	panel.offset_right = 280
	panel.offset_bottom = 210
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_title_label = Label.new()
	_title_label.text = title
	vb.add_child(_title_label)
	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(520, 340)
	vb.add_child(_body_label)
	refresh()


func refresh() -> void:
	if _body_label == null:
		return
	var session: RefCounted = SaveManager.active_session
	if session == null:
		_body_label.text = "No active session."
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Gold: %d" % int(session.inventory.gold))
	lines.append("Bag (%d slots):" % session.inventory.bag_slots.size())
	var shown := 0
	for i in session.inventory.bag_slots.size():
		var slot: Variant = session.inventory.bag_slots[i]
		if slot == null:
			continue
		if slot.has_method("display_label"):
			lines.append("  [%d] %s" % [i + 1, slot.call("display_label")])
		else:
			lines.append("  [%d] item" % [i + 1])
		shown += 1
		if shown >= 12:
			lines.append("  … + more")
			break
	if shown == 0:
		lines.append("  (empty — loot drops in zones)")
	lines.append("")
	lines.append("Equipped:")
	if session.equipment.has_method("equipped_summary_lines"):
		for ln: Variant in session.equipment.call("equipped_summary_lines"):
			lines.append("  %s" % String(ln))
	else:
		lines.append("  weapon set I / II")
	_body_label.text = "\n".join(lines)


func _process(_delta: float) -> void:
	if visible:
		refresh()