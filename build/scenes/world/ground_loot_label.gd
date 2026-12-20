extends Area2D

signal picked_up(item_data: Dictionary)

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

@export var pickup_radius: float = 48.0
var item_data: Dictionary = {}
var label_text: String = "Loot"

var _player_near: bool = false
var _sprite: Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	input_event.connect(_on_input_event)
	input_pickable = true
	var rarity := String(item_data.get("rarity", "normal"))
	_sprite = _Pixel.sprite_node(_Pixel.loot_texture_for_rarity(rarity), 2.0)
	add_child(_sprite)


func refresh_loot_visual() -> void:
	if _sprite == null:
		return
	var rarity := String(item_data.get("rarity", "normal"))
	_sprite.texture = _Pixel.texture(_Pixel.loot_texture_for_rarity(rarity))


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
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-30, -20), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.9, 0.65))