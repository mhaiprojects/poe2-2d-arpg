extends Control

@export var title: String = "Passive Tree & Ascendancy [P]"

var _body_label: Label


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
	var pts: int = int(session.campaign.progression.passive_points)
	lines.append("Unspent passive points: %d" % pts)
	lines.append("Allocated nodes (%d):" % session.passives.allocated.size())
	var show_max := 16
	for i in session.passives.allocated.size():
		if i >= show_max:
			lines.append("  … + %d more" % (session.passives.allocated.size() - show_max))
			break
		var nid: String = session.passives.allocated[i]
		lines.append("  • %s" % nid.replace("_", " "))
	if not session.passives.ascendancy_id.is_empty():
		lines.append("")
		lines.append("Ascendancy: %s" % session.passives.ascendancy_id)
		for an: String in session.passives.ascendancy_allocated:
			lines.append("  ◆ %s" % an.replace("_", " "))
	_body_label.text = "\n".join(lines)


func _process(_delta: float) -> void:
	if visible:
		refresh()