extends Control

signal class_picked(class_id: String)
signal endgame_sandbox_picked(class_id: String)

const CLASSES: Array[String] = ["warrior", "ranger", "witch"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	center.add_child(box)
	var title := Label.new()
	title.text = "Choose Your Class"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for cid in CLASSES:
		var btn := Button.new()
		btn.text = cid.capitalize()
		btn.pressed.connect(_on_pick.bind(cid))
		box.add_child(btn)
	var sep := Label.new()
	sep.text = "— Endgame testing —"
	sep.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sep)
	var sandbox := Button.new()
	sandbox.text = "Endgame Sandbox / Map Device (T1–T15)"
	sandbox.pressed.connect(_on_sandbox)
	box.add_child(sandbox)


func _on_pick(class_id: String) -> void:
	class_picked.emit(class_id)
	queue_free()


func _on_sandbox() -> void:
	endgame_sandbox_picked.emit("warrior")
	queue_free()