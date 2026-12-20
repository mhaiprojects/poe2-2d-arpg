extends Area2D

signal portal_entered(next_zone_id: String)

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

@export var next_zone_id: String = ""
var _sprite: Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 22.0
	col.shape = shape
	add_child(col)
	var portal_tex := "poi_world_portal.png"
	if _Pixel.texture(portal_tex) == null:
		portal_tex = _Pixel.poi_world_icon_for_type("exit")
	_sprite = _Pixel.sprite_node(portal_tex, 3.5)
	add_child(_sprite)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and not next_zone_id.is_empty():
		portal_entered.emit(next_zone_id)


func _process(delta: float) -> void:
	if _sprite != null:
		_sprite.modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 220.0)