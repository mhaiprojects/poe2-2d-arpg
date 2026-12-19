extends Area2D

signal portal_entered(next_zone_id: String)

@export var next_zone_id: String = ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and not next_zone_id.is_empty():
		portal_entered.emit(next_zone_id)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 20.0, Color(0.3, 0.85, 1.0, 0.5))
	draw_arc(Vector2.ZERO, 24.0, 0, TAU, 32, Color(0.5, 0.95, 1.0), 2.0)