extends Area2D
class_name CombatProjectile

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

@export var speed: float = 420.0
@export var direction: Vector2 = Vector2.RIGHT
@export var base_damage: float = 12.0
@export var team: StringName = &"player"
@export var max_range: float = 500.0
@export var element: String = "physical"

var _travelled: float = 0.0
var _start: Vector2
var _visual: Sprite2D


func _ready() -> void:
	_start = global_position
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	var tex_name := _Pixel.projectile_texture_for_element(element)
	_visual = _Pixel.sprite_node(tex_name, 2.0)
	_visual.z_index = 6
	add_child(_visual)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	var motion := direction.normalized() * speed * delta
	global_position += motion
	_travelled += motion.length()
	if _travelled >= max_range:
		queue_free()


func _on_body_entered(body: Node) -> void:
	_apply_hit(body)


func _on_area_entered(area: Area2D) -> void:
	var parent := area.get_parent()
	if parent != null:
		_apply_hit(parent)


func _apply_hit(target: Node) -> void:
	if not target.has_method("receive_combat_hit"):
		return
	var types := { "physical": 1.0 }
	match element.to_lower():
		"fire":
			types = { "fire": 1.0 }
		"cold":
			types = { "cold": 1.0 }
		"lightning":
			types = { "lightning": 1.0 }
		"chaos":
			types = { "chaos": 1.0 }
	var pkt := {
		"damage": base_damage,
		"types": types,
		"team": team,
	}
	target.call("receive_combat_hit", pkt, global_position)
	queue_free()