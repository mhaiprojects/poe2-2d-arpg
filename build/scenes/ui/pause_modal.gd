extends Control

signal save_requested
signal resume_requested

@export var title: String = "Paused [ESC]"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.65)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(320, 220)
	panel.offset_left = -160
	panel.offset_top = -110
	panel.offset_right = 160
	panel.offset_bottom = 110
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var lbl := Label.new()
	lbl.text = title
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)
	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.pressed.connect(func() -> void: resume_requested.emit())
	vb.add_child(resume_btn)
	var save_btn := Button.new()
	save_btn.text = "Save Game"
	save_btn.pressed.connect(_on_save)
	vb.add_child(save_btn)
	var hint := Label.new()
	hint.text = "Press ESC to resume"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)


func _on_save() -> void:
	save_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause_menu"):
			resume_requested.emit()
			get_viewport().set_input_as_handled()