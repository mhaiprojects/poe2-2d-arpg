extends RefCounted
class_name StunMeter

var buildup: float = 0.0
var threshold: float = 100.0
var poise: float = 1.0
var stun_resistance: float = 0.0
var stunned: bool = false


func _init(stun_threshold: float = 100.0, poise_value: float = 1.0) -> void:
	threshold = stun_threshold
	poise = maxf(1.0, poise_value)


func add_from_hit(physical_damage: float, buildup_mult: float = 1.0, iframes_active: bool = false) -> bool:
	if iframes_active or stunned:
		return false
	var delta := physical_damage * buildup_mult / poise
	delta *= maxf(0.0, 1.0 - stun_resistance)
	buildup += delta
	if buildup >= threshold:
		stunned = true
		buildup = threshold
		return true
	return false


func reset() -> void:
	buildup = 0.0
	stunned = false