extends RefCounted
class_name AilmentProcessor

const MIN_CHILL_HIT := 1.0
const DEFAULT_CHILL_MAG := 10.0
const CHILL_MAG_CAP := 30.0


class AilmentState:
	var ignites: Array[Dictionary] = []
	var bleed_stacks: Array[Dictionary] = []
	var poison_stacks: Array[Dictionary] = []
	var chilled: bool = false
	var chill_magnitude: float = 0.0
	var frozen: bool = false
	var shocked: bool = false
	var shock_magnitude: float = 0.0
	var electrocuted: bool = false


class DefenderAilmentContext:
	var max_life: float = 100.0
	var poise: float = 1.0
	var ailment_threshold_mult: float = 1.0
	var avoid_ailment_chance: float = 0.0
	var blocked: bool = false
	var iframes: bool = false


static func ailment_threshold(ctx: DefenderAilmentContext) -> float:
	return maxf(1.0, floor(ctx.max_life * 0.5 * ctx.ailment_threshold_mult))


static func rolled_avoid(avoid_percent: float, rng: CombatRng) -> bool:
	if avoid_percent >= 100.0:
		return true
	if avoid_percent <= 0.0:
		return false
	return rng.roll_percent(avoid_percent)


static func apply_from_hit(
	pre_mit: DamagePacket,
	ctx: DefenderAilmentContext,
	rng: CombatRng,
	bleed_chance: float = 0.25,
	poison_chance: float = 0.3,
) -> Dictionary:
	var applied: Array[String] = []
	if ctx.blocked or ctx.iframes:
		return { "applied": applied, "state": AilmentState.new() }
	var state := AilmentState.new()
	if rolled_avoid(ctx.avoid_ailment_chance, rng):
		return { "applied": applied, "state": state }

	var T := ailment_threshold(ctx)
	var fire_hit := pre_mit.get_amount(DamageTypes.Type.FIRE)
	var cold_hit := pre_mit.get_amount(DamageTypes.Type.COLD)
	var lightning_hit := pre_mit.get_amount(DamageTypes.Type.LIGHTNING)
	var phys_hit := pre_mit.get_amount(DamageTypes.Type.PHYSICAL)

	if fire_hit >= T:
		state.ignites.append({ "magnitude": fire_hit * 0.9, "duration": 4.0 })
		applied.append("ignite")

	if cold_hit >= MIN_CHILL_HIT:
		state.chilled = true
		var mag := minf(CHILL_MAG_CAP, DEFAULT_CHILL_MAG * T / maxf(cold_hit, 1.0))
		state.chill_magnitude = mag
		applied.append("chill")

	if cold_hit >= T and phys_hit + cold_hit >= T * ctx.poise:
		state.frozen = true
		applied.append("freeze")

	if lightning_hit >= T:
		state.shocked = true
		state.shock_magnitude = 15.0
		applied.append("shock")

	if lightning_hit >= T * maxf(1.0, ctx.poise * 0.5):
		state.electrocuted = true
		applied.append("electrocute")

	if phys_hit > 0.0 and rng.roll_fraction(bleed_chance):
		state.bleed_stacks.append({
			"magnitude": phys_hit,
			"duration": 5.0,
			"uses_pre_mitigation": true,
		})
		applied.append("bleed")

	if rng.roll_fraction(poison_chance):
		var chaos := pre_mit.get_amount(DamageTypes.Type.CHAOS)
		state.poison_stacks.append({
			"magnitude": maxf(chaos, 10.0),
			"duration": 2.0,
		})
		applied.append("poison")

	return { "applied": applied, "state": state }