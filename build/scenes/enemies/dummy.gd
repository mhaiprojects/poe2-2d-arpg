extends CharacterBody2D

@export var max_life: float = 500.0
var current_life: float = 500.0


func _ready() -> void:
	current_life = max_life


func take_damage(amount: float) -> void:
	current_life = maxf(0.0, current_life - amount)
	if current_life <= 0.0:
		queue_free()