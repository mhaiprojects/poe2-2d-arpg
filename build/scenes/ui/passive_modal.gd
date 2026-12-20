extends Control

@export var title: String = "Passive Tree & Ascendancy [P]"

const _TreeCanvas = preload("res://scenes/ui/passive_tree_canvas.gd")

var _body_label: Label
var _tree_canvas: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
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
	var ttl := Label.new()
	ttl.text = title
	vb.add_child(ttl)
	_tree_canvas = _TreeCanvas.new()
	_tree_canvas.custom_minimum_size = Vector2(520, 300)
	_tree_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_tree_canvas)
	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(520, 72)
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
	if not session.passives.ascendancy_id.is_empty():
		lines.append("Ascendancy: %s" % session.passives.ascendancy_id)
	else:
		lines.append("Ascendancy: (unlock at Lv 12)")
	_body_label.text = "\n".join(lines)
	if _tree_canvas != null:
		_tree_canvas.queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		refresh()