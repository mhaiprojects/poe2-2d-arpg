extends Area2D
class_name CombatProjectile

@export var speed: float = 420.0
@export var direction: Vector2 = Vector2.RIGHT
@export var base_damage: float = 12.0
@export var team: StringName = &"player"
@export var max_range: float = 500.0

var _travelled: float = 0.0
var _start: Vector2


func _ready() -> void:
	_start = global_position
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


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
	var pkt := {
		"damage": base_damage,
		"types": { "physical": 1.0 },
		"team": team,
	}
	target.call("receive_combat_hit", pkt, global_position)
	queue_free()