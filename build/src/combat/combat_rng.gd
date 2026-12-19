extends RefCounted
class_name CombatRng

var _seed: int = 1


func _init(seed_value: int = 1) -> void:
	_seed = seed_value


func get_seed() -> int:
	return _seed


func set_seed(seed_value: int) -> void:
	_seed = seed_value


func _next_unit() -> float:
	# LCG 0..1
	_seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF
	return float(_seed) / 2147483647.0


func roll_percent(threshold_percent: float) -> bool:
	return _next_unit() * 100.0 < threshold_percent


func roll_fraction(threshold: float) -> bool:
	return _next_unit() < threshold


class EvasionEntropy:
	var counter: int = 0

	func roll_hit(hit_chance: float, rng: CombatRng) -> bool:
		var hc := clampf(hit_chance, 0.0, 1.0)
		if hc >= 1.0:
			return true
		if hc <= 0.0:
			return false
		var force_after := int(ceil(1.0 / hc))
		if counter >= force_after:
			counter = 0
			return true
		var hit := rng.roll_fraction(hc)
		if not hit:
			counter += 1
		else:
			counter = 0
		return hit