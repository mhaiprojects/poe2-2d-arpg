extends RefCounted
class_name StunMeter

## Heavy stun buildup + light stun chance (PoE2 Stun wiki).

const LIGHT_STUN_DURATION_SEC := 0.53
const MIN_LIGHT_STUN_CHANCE := 0.15
const PLAYER_HEAVY_STUN_SEC := 3.0

var buildup: float = 0.0
var threshold: float = 100.0
var poise: float = 1.0
var stun_resistance: float = 0.0
var stunned: bool = false
var heavy_stun_seconds_remaining: float = 0.0
var enemy_rarity: String = "normal"
var decay_idle_sec: float = 0.0
var buildup_decay_per_sec: float = 8.0


func _init(stun_threshold: float = 100.0, poise_value: float = 1.0) -> void:
	threshold = stun_threshold
	poise = maxf(1.0, poise_value)


static func light_stun_chance(
	hit_damage: float,
	max_life: float,
	is_physical: bool,
	is_melee: bool,
	attacker_is_player: bool
) -> float:
	if max_life <= 0.0 or hit_damage <= 0.0:
		return 0.0
	var mult := 1.0
	if is_physical:
		mult *= 1.5
	if is_melee:
		mult *= 1.5 if attacker_is_player else 1.33
	var ratio := hit_damage / max_life * mult
	var chance := clampf(ratio, 0.0, 1.0)
	if chance < MIN_LIGHT_STUN_CHANCE:
		return 0.0
	return chance


static func heavy_buildup_mult(is_physical: bool, is_melee: bool, attacker_is_player: bool) -> float:
	var mult := 1.0
	if is_physical:
		mult *= 1.5
	if is_melee:
		mult *= 1.5 if attacker_is_player else 1.33
	return mult


func primed_threshold_percent() -> float:
	match enemy_rarity:
		"magic":
			return 50.0
		"rare":
			return 60.0
		"unique":
			return 70.0
		_:
			return 40.0


func is_primed_for_stun() -> bool:
	if threshold <= 0.0:
		return false
	return (buildup / threshold) * 100.0 >= primed_threshold_percent()


func add_from_hit(physical_damage: float, buildup_mult: float = 1.0, iframes_active: bool = false) -> bool:
	return add_heavy_from_damage(
		physical_damage,
		buildup_mult,
		iframes_active,
		false,
		false,
		false
	)


func add_heavy_from_damage(
	damage: float,
	buildup_mult: float = 1.0,
	iframes_active: bool = false,
	is_cold: bool = false,
	is_physical: bool = false,
	is_melee: bool = false,
	attacker_is_player: bool = true
) -> bool:
	if iframes_active or stunned or heavy_stun_seconds_remaining > 0.0:
		return false
	if is_cold or damage <= 0.0:
		return false
	decay_idle_sec = 0.0
	var mult := buildup_mult * heavy_buildup_mult(is_physical, is_melee, attacker_is_player)
	var delta := damage * mult / poise
	delta *= maxf(0.0, 1.0 - stun_resistance)
	buildup += delta
	if buildup >= threshold:
		stunned = true
		buildup = threshold
		heavy_stun_seconds_remaining = PLAYER_HEAVY_STUN_SEC
		return true
	return false


func tick(delta_sec: float) -> void:
	if heavy_stun_seconds_remaining > 0.0:
		heavy_stun_seconds_remaining = maxf(0.0, heavy_stun_seconds_remaining - delta_sec)
		if heavy_stun_seconds_remaining <= 0.0:
			stunned = false
			buildup = 0.0
		return
	if stunned:
		return
	decay_idle_sec += delta_sec
	if decay_idle_sec >= 2.0 and buildup > 0.0:
		buildup = maxf(0.0, buildup - buildup_decay_per_sec * delta_sec)


func reset() -> void:
	buildup = 0.0
	stunned = false
	heavy_stun_seconds_remaining = 0.0
	decay_idle_sec = 0.0