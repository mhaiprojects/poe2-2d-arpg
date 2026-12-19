extends Area2D
class_name CombatHitbox

signal hit_landed(target: Node, damage: float, packet: Dictionary)

@export var team: StringName = &"player"
@export var base_damage: float = 10.0
@export var damage_types: Dictionary = { "physical": 1.0 }
@export var one_shot: bool = true
@export var lifetime: float = 0.15

var _hit_targets: Dictionary = {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if lifetime > 0.0:
		get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _on_body_entered(body: Node) -> void:
	_try_hit(body)


func _on_area_entered(area: Area2D) -> void:
	var parent := area.get_parent()
	if parent != null:
		_try_hit(parent)


func _try_hit(target: Node) -> void:
	if target == get_parent():
		return
	if not target.has_method("receive_combat_hit"):
		return
	if one_shot and _hit_targets.has(target.get_instance_id()):
		return
	_hit_targets[target.get_instance_id()] = true
	var pkt := { "damage": base_damage, "types": damage_types, "team": team }
	var dmg: float = float(target.call("receive_combat_hit", pkt, global_position))
	hit_landed.emit(target, dmg, pkt)