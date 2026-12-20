extends RefCounted
class_name EnergyShieldRecharge

## PoE2 ES recharge: 4s default delay, 12.5% of max ES per second while recharging.
## See https://www.poe2wiki.net/wiki/Energy_Shield

const BASE_DELAY_SEC := 4.0
const BASE_RECHARGE_FRACTION_PER_SEC := 0.125

var current: float = 0.0
var maximum: float = 0.0
var seconds_since_damage: float = 999.0
var faster_start_percent: float = 0.0
var recharge_rate_increased_percent: float = 0.0


func _init(max_es: float, cur_es: float = -1.0) -> void:
	maximum = maxf(0.0, max_es)
	current = cur_es if cur_es >= 0.0 else maximum


func delay_seconds() -> float:
	return 400.0 / (100.0 + faster_start_percent)


func on_damage_to_es_or_life() -> void:
	seconds_since_damage = 0.0


func is_recharging(elapsed_sec: float) -> bool:
	if current >= maximum - 0.001:
		return false
	return elapsed_sec >= delay_seconds()


func tick(delta_sec: float) -> float:
	if maximum <= 0.0 or current >= maximum:
		return 0.0
	seconds_since_damage += delta_sec
	if seconds_since_damage < delay_seconds():
		return 0.0
	var rate_mult := 1.0 + recharge_rate_increased_percent / 100.0
	var gain := maximum * BASE_RECHARGE_FRACTION_PER_SEC * rate_mult * delta_sec
	var before := current
	current = minf(maximum, current + gain)
	return current - before


func sync_max(new_max: float) -> void:
	maximum = maxf(0.0, new_max)
	current = minf(current, maximum)