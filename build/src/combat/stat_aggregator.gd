extends RefCounted
class_name StatAggregator

## Flat stat bag for combat resolution (gear + passives + buffs).

var stats: Dictionary = {}


func _init(from: Dictionary = {}) -> void:
	stats = from.duplicate(true)


func merge(other: Dictionary) -> void:
	for k: Variant in other:
		var key := String(k)
		if typeof(other[k]) == TYPE_FLOAT or typeof(other[k]) == TYPE_INT:
			stats[key] = float(stats.get(key, 0.0)) + float(other[k])
		else:
			stats[key] = other[k]


func get_float(key: String, default: float = 0.0) -> float:
	return float(stats.get(key, default))


func increased_for_type(type: DamageTypes.Type) -> float:
	return get_float("%s_damage_+%%" % DamageTypes.key_for(type), get_float("damage_+%%", 0.0))


func reduced_for_type(_type: DamageTypes.Type) -> float:
	return get_float("damage_taken_+%%", 0.0)


func resist(type: DamageTypes.Type) -> float:
	return get_float("%s_resistance_%%" % DamageTypes.key_for(type), 0.0)


func penetration(type: DamageTypes.Type) -> float:
	return get_float("%s_penetration_%%" % DamageTypes.key_for(type), 0.0)