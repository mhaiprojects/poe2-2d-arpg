extends Control

@export var title: String = "Modal"


func _ready() -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.position = Vector2(24, 24)
	add_child(lbl)
	var hint := Label.new()
	hint.text = "Press same key or ESC to close"
	hint.position = Vector2(24, 48)
	add_child(hint)