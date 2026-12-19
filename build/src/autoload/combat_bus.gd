extends Node
## Typed combat events for loot/flask/UI subscribers.

signal hit_resolved(result: Dictionary)
signal ailment_applied(target_id: StringName, ailment: StringName, data: Dictionary)
signal stun_threshold(target_id: StringName)
signal enemy_killed(enemy_id: StringName, position: Vector2)