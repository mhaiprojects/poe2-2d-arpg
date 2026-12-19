extends RefCounted
class_name DamageEngine

class HitContext:
	var base_damage: Dictionary = {}
	var added_flat: Dictionary = {}
	var conversion_edges: Array = []
	var attacker_stats: StatAggregator = StatAggregator.new()
	var accuracy: float = 100.0
	var evasion: float = 0.0
	var crit_chance: float = 5.0
	var crit_damage_bonus: float = 100.0
	var armour: float = 0.0
	var resists: Dictionary = {}
	var penetration: Dictionary = {}
	var max_res_cap: float = 90.0
	var block_chance: float = 0.0
	var blocked: bool = false
	var entropy: CombatRng.EvasionEntropy = null
	var rng: CombatRng = null
	var life_pool: DefenceResolver.LifePool = null
	var es_pool: DefenceResolver.EnergyShieldPool = null
	var chaos_bypass_armour: bool = false


class HitResult:
	var missed: bool = false
	var blocked_hit: bool = false
	var crit: bool = false
	var pre_mitigation: DamagePacket = DamagePacket.new()
	var final_packet: DamagePacket = DamagePacket.new()
	var total_damage: float = 0.0
	var life_damage: float = 0.0
	var es_absorbed: float = 0.0


static func resolve_hit(ctx: HitContext) -> HitResult:
	var result := HitResult.new()
	var rng := ctx.rng if ctx.rng != null else CombatRng.new(1)

	var pkt := DamagePacket.from_base_added(ctx.base_damage, ctx.added_flat)
	pkt = ConversionResolver.apply(pkt, ctx.conversion_edges)

	var inc: Dictionary = {}
	var red: Dictionary = {}
	for type in DamageTypes.ORDER:
		var key := DamageTypes.key_for(type)
		inc[key] = ctx.attacker_stats.increased_for_type(type)
		red[key] = 0.0
	pkt = ModifierBuckets.apply_increased(pkt, inc, red)
	pkt = ModifierBuckets.apply_more(pkt, ctx.attacker_stats.stats.get("more", []), ctx.attacker_stats.stats.get("less", []))

	result.pre_mitigation = pkt.duplicate_packet()

	var hit_chance := DefenceResolver.clamped_hit_chance(ctx.accuracy, ctx.evasion)
	var did_hit: bool
	if ctx.entropy != null:
		did_hit = ctx.entropy.roll_hit(hit_chance, rng)
	else:
		did_hit = rng.roll_fraction(hit_chance)

	if not did_hit:
		result.missed = true
		return result

	if ctx.block_chance > 0.0 and rng.roll_percent(ctx.block_chance):
		result.blocked_hit = true
		ctx.blocked = true
		result.final_packet = DamagePacket.new()
		return result

	var crit_roll := rng.roll_percent(clampf(ctx.crit_chance, 0.0, 100.0))
	result.crit = crit_roll
	var crit_mult := DefenceResolver.roll_crit(ctx.crit_chance, ctx.crit_damage_bonus, crit_roll)
	if crit_mult > 1.0:
		for type in DamageTypes.ORDER:
			pkt.set_amount(type, pkt.get_amount(type) * crit_mult)

	for type in DamageTypes.ORDER:
		var d := pkt.get_amount(type)
		if type == DamageTypes.Type.PHYSICAL and not ctx.chaos_bypass_armour:
			d = DefenceResolver.mitigate_armour(d, type, ctx.armour)
		var res := float(ctx.resists.get(DamageTypes.key_for(type), 0.0))
		var pen := float(ctx.penetration.get(DamageTypes.key_for(type), 0.0))
		d = DefenceResolver.apply_resistance(d, res, pen)
		pkt.set_amount(type, d)

	result.final_packet = pkt.duplicate_packet()
	result.total_damage = pkt.sum()

	if ctx.es_pool != null:
		var es_out := ctx.es_pool.absorb(pkt)
		pkt = es_out["packet"]
		result.es_absorbed = es_out["absorbed"]

	if ctx.life_pool != null:
		result.life_damage = ctx.life_pool.apply(pkt)

	return result