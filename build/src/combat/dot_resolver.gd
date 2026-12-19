extends RefCounted
class_name DotResolver

## DoT ticks without conversion (ignite/bleed/poison).

static func tick_damage(magnitude: float, duration_remaining: float, delta: float) -> Dictionary:
	var consumed := minf(delta, duration_remaining)
	var damage := magnitude * consumed
	return { "damage": damage, "remaining": maxf(0.0, duration_remaining - consumed) }