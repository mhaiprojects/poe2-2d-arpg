extends Area2D

signal picked_up(item_data: Dictionary)

@export var pickup_radius: float = 48.0
var item_data: Dictionary = {}
var label_text: String = "Loot"

var _player_near: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	input_event.connect(_on_input_event)
	input_pickable = true


func _on_body_entered(body: Node) -> void:
	if body.name == "Player" or body.is_in_group("player"):
		_player_near = true


func _on_body_exited(body: Node) -> void:
	if body.name == "Player" or body.is_in_group("player"):
		_player_near = false


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		try_pickup()


func try_pickup() -> bool:
	if not _player_near and not item_data.is_empty():
		pass
	picked_up.emit(item_data)
	queue_free()
	return true


func _draw() -> void:
	draw_arc(Vector2.ZERO, 6, 0, TAU, 12, Color(0.9, 0.85, 0.5), 2.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-30, -14), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)