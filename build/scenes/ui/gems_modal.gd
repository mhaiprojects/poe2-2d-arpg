extends Control

@export var title: String = "Gems & Sockets [G]"

var _body_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 380)
	panel.offset_left = -260
	panel.offset_top = -190
	panel.offset_right = 260
	panel.offset_bottom = 190
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var ttl := Label.new()
	ttl.text = title
	vb.add_child(ttl)
	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(480, 320)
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
	lines.append("Spirit %d / %d reserved" % [session.spirit.spirit_reserved, session.spirit.spirit_max])
	lines.append("Socketed skill hosts:")
	if session.gem_hosts.is_empty():
		lines.append("  (starting weapon skill from class)")
	else:
		for h: Variant in session.gem_hosts:
			if h is Dictionary:
				var d: Dictionary = h
				lines.append("  • %s" % String(d.get("skill_gem_id", "?")))
				for s: Variant in d.get("support_gem_ids", []):
					lines.append("      + %s" % String(s))
	if session.gem_stash_ids.size() > 0:
		lines.append("")
		lines.append("Uncut / stash gems:")
		for gid: String in session.gem_stash_ids:
			lines.append("  • %s" % gid.replace("_", " "))
	_body_label.text = "\n".join(lines)


func _process(_delta: float) -> void:
	if visible:
		refresh()