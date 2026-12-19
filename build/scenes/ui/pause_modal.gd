extends Control

signal save_requested
signal resume_requested

@export var title: String = "Paused [ESC]"


func _ready() -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.position = Vector2(24, 24)
	add_child(lbl)
	var save_btn := Button.new()
	save_btn.text = "Save Game"
	save_btn.position = Vector2(24, 56)
	save_btn.pressed.connect(_on_save)
	add_child(save_btn)
	var hint := Label.new()
	hint.text = "Press ESC to resume"
	hint.position = Vector2(24, 96)
	add_child(hint)


func _on_save() -> void:
	save_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause_menu"):
			resume_requested.emit()
			get_viewport().set_input_as_handled()