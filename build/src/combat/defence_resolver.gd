extends RefCounted
class_name DefenceResolver

const MIN_HIT_CHANCE := 0.05
const MAX_EVADE_CHANCE := 0.95
const PHYS_DR_CAP := 0.90
const MAX_RES_CAP := 90.0
const MIN_RES := -200.0


static func uncapped_hit_chance(accuracy: float, evasion: float) -> float:
	if accuracy <= 0.0 and evasion > 0.0:
		return 0.0
	if accuracy <= 0.0 and evasion <= 0.0:
		return 100.0
	return (accuracy * 1.25 * 100.0) / (accuracy + evasion * 0.3)


static func clamped_hit_chance(accuracy: float, evasion: float) -> float:
	var uncapped := uncapped_hit_chance(accuracy, evasion)
	var hit := clampf(uncapped / 100.0, MIN_HIT_CHANCE, 1.0)
	var evade_cap := 1.0 - MAX_EVADE_CHANCE
	return maxf(hit, evade_cap) if evasion > 0.0 else hit


static func roll_crit(crit_chance_percent: float, crit_damage_bonus_percent: float, is_crit_roll: bool) -> float:
	if not is_crit_roll:
		return 1.0
	var mult := 1.0 + crit_damage_bonus_percent / 100.0
	return mult


static func armour_dr(armour: float, raw_phys: float) -> float:
	if raw_phys <= 0.0:
		return 0.0
	var dr := armour / (armour + 10.0 * raw_phys)
	return minf(dr, PHYS_DR_CAP)


static func mitigate_armour(damage: float, type: DamageTypes.Type, armour: float) -> float:
	if type != DamageTypes.Type.PHYSICAL:
		return damage
	var dr := armour_dr(armour, damage)
	return damage * (1.0 - dr)


static func effective_resistance(base_res_percent: float, penetration_percent: float, max_res_cap: float = MAX_RES_CAP) -> float:
	return clampf(base_res_percent - penetration_percent, MIN_RES, max_res_cap)


static func resist_multiplier(res_percent: float) -> float:
	return (100.0 - res_percent) / 100.0


static func apply_resistance(damage: float, res_percent: float, pen_percent: float = 0.0) -> float:
	var eff := effective_resistance(res_percent, pen_percent)
	return damage * resist_multiplier(eff)


class EnergyShieldPool:
	var current: float
	var chaos_bypasses_es: bool = false

	func _init(es: float) -> void:
		current = es

	func absorb(packet: DamagePacket, chaos_on_hit: bool = false) -> Dictionary:
		var absorbed := 0.0
		if chaos_on_hit and chaos_bypasses_es:
			return { "packet": packet, "absorbed": 0.0 }
		var rem := packet.duplicate_packet()
		for type in DamageTypes.ORDER:
			var d := rem.get_amount(type)
			if d <= 0.0:
				continue
			var take := minf(d, current)
			current -= take
			absorbed += take
			rem.set_amount(type, d - take)
			if current <= 0.0:
				break
		return { "packet": rem, "absorbed": absorbed }


class LifePool:
	var current: float

	func _init(life: float) -> void:
		current = life

	func apply(packet: DamagePacket) -> float:
		var total := packet.sum()
		current = maxf(0.0, current - total)
		return total