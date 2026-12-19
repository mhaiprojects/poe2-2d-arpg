extends RefCounted
class_name TestMath

const PKT = preload("res://src/combat/damage_packet.gd")
const DT = preload("res://src/combat/damage_types.gd")
const CONV = preload("res://src/combat/conversion_resolver.gd")
const MODS = preload("res://src/combat/modifier_buckets.gd")
const DEF = preload("res://src/combat/defence_resolver.gd")
const RNG = preload("res://src/combat/combat_rng.gd")
const ENGINE = preload("res://src/combat/damage_engine.gd")
const DODGE = preload("res://src/combat/dodge_roll.gd")

const EPS := 0.01


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var tests: Array[Callable] = [
		_test_conversion_normalize_130,
		_test_increased_floor,
		_test_more_less_stack,
		_test_armour_zero_damage,
		_test_armour_formula,
		_test_resist_negative,
		_test_resist_penetration,
		_test_hit_chance_floor,
		_test_hit_chance_dummy,
		_test_crit_multiplier,
		_test_entropy_evade_then_hit,
		_test_es_absorption,
		_test_block_stops_damage,
		_test_dodge_iframe_fraction,
		_test_converted_uses_final_modifiers,
	]
	for t in tests:
		if t.call():
			passed += 1
		else:
			failed += 1
	return { "passed": passed, "failed": failed }


func _approx(a: float, b: float, eps: float = EPS) -> bool:
	return absf(a - b) <= eps


func _test_conversion_normalize_130() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.PHYSICAL, 100.0)
	var e1 := CONV.Edge.new(DT.Type.PHYSICAL, DT.Type.FIRE, 70.0)
	var e2 := CONV.Edge.new(DT.Type.PHYSICAL, DT.Type.COLD, 60.0)
	var out := CONV.apply(pkt, [e1, e2])
	var phys := out.get_amount(DT.Type.PHYSICAL)
	var fire := out.get_amount(DT.Type.FIRE)
	var cold := out.get_amount(DT.Type.COLD)
	# 130% normalized → 0 phys left, 53.846 fire, 46.154 cold
	if not _approx(phys, 0.0):
		print("FAIL conv130 phys=%s" % phys)
		return false
	if not _approx(fire, 100.0 * 70.0 / 130.0):
		print("FAIL conv130 fire")
		return false
	if not _approx(cold, 100.0 * 60.0 / 130.0):
		print("FAIL conv130 cold")
		return false
	return true


func _test_increased_floor() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.FIRE, 100.0)
	var out := MODS.apply_increased(pkt, { "fire": 0.0 }, { "fire": 199.0 })
	# 1 + 0 - 1.99 = -0.99 → floor 0.01
	if not _approx(out.get_amount(DT.Type.FIRE), 1.0):
		print("FAIL inc floor")
		return false
	return true


func _test_more_less_stack() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.PHYSICAL, 100.0)
	var out := MODS.apply_more(pkt, [50.0], [20.0])
	# 100 * 1.5 * 0.8 = 120
	if not _approx(out.get_amount(DT.Type.PHYSICAL), 120.0):
		print("FAIL more less")
		return false
	return true


func _test_armour_zero_damage() -> bool:
	if DEF.armour_dr(500.0, 0.0) != 0.0:
		print("FAIL armour D=0")
		return false
	return true


func _test_armour_formula() -> bool:
	var d := 100.0
	var a := 1000.0
	var dr := DEF.armour_dr(a, d)
	var expected := a / (a + 10.0 * d)
	if not _approx(dr, expected):
		print("FAIL armour formula")
		return false
	var mit := DEF.mitigate_armour(d, DT.Type.PHYSICAL, a)
	if not _approx(mit, d * (1.0 - dr)):
		print("FAIL armour mit")
		return false
	return true


func _test_resist_negative() -> bool:
	# −100% → ×2 damage
	var out := DEF.apply_resistance(100.0, -100.0)
	if not _approx(out, 200.0):
		print("FAIL resist neg")
		return false
	return true


func _test_resist_penetration() -> bool:
	var out := DEF.apply_resistance(100.0, 75.0, 50.0)
	# eff res 25 → 75 damage
	if not _approx(out, 75.0):
		print("FAIL pen")
		return false
	return true


func _test_hit_chance_floor() -> bool:
	var hc := DEF.clamped_hit_chance(0.0, 1000.0)
	if not _approx(hc, 0.05):
		print("FAIL hit floor hc=%s" % hc)
		return false
	return true


func _test_hit_chance_dummy() -> bool:
	var hc := DEF.clamped_hit_chance(0.0, 0.0)
	if not _approx(hc, 1.0):
		print("FAIL dummy hit")
		return false
	return true


func _test_crit_multiplier() -> bool:
	var mult := DEF.roll_crit(100.0, 100.0, true)
	if not _approx(mult, 2.0):
		print("FAIL crit mult")
		return false
	return true


func _test_entropy_evade_then_hit() -> bool:
	var entropy := RNG.EvasionEntropy.new()
	var rng := RNG.new(42)
	var hit_chance := 0.25
	var evades := 0
	var got_forced_hit := false
	for i in 50:
		# Bias rng to always "miss" hit roll when not forced — use extreme entropy path
		if entropy.counter >= int(ceil(1.0 / hit_chance)):
			got_forced_hit = true
			break
		var h := entropy.roll_hit(hit_chance, rng)
		if not h:
			evades += 1
	if evades < 3 and not got_forced_hit:
		print("FAIL entropy evades=%d" % evades)
		return false
	return true


func _test_es_absorption() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.FIRE, 80.0)
	pkt.set_amount(DT.Type.PHYSICAL, 30.0)
	var es := DEF.EnergyShieldPool.new(50.0)
	var out := es.absorb(pkt)
	if not _approx(out["absorbed"], 50.0):
		print("FAIL es absorbed")
		return false
	if not _approx(out["packet"].sum(), 60.0):
		print("FAIL es remainder")
		return false
	return true


func _test_block_stops_damage() -> bool:
	var ctx := ENGINE.HitContext.new()
	ctx.base_damage = { "physical": { "min": 100.0, "max": 100.0 } }
	ctx.block_chance = 100.0
	ctx.rng = RNG.new(7)
	ctx.life_pool = DEF.LifePool.new(100.0)
	var res := ENGINE.resolve_hit(ctx)
	if not res.blocked_hit or res.life_damage != 0.0:
		print("FAIL block")
		return false
	return true


func _test_dodge_iframe_fraction() -> bool:
	if not _approx(DODGE.IFRAME_FRACTION, 0.529):
		print("FAIL dodge fraction")
		return false
	if not DODGE.is_iframe_active(0.5 * 0.529, 0.5):
		print("FAIL iframe active")
		return false
	if DODGE.is_iframe_active(0.5 * 0.529 + 0.01, 0.5):
		print("FAIL iframe inactive")
		return false
	return true


func _test_converted_uses_final_modifiers() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.PHYSICAL, 100.0)
	var edge := CONV.Edge.new(DT.Type.PHYSICAL, DT.Type.FIRE, 100.0)
	pkt = CONV.apply(pkt, [edge])
	var inc := MODS.apply_increased(pkt, { "fire": 100.0 }, { "fire": 0.0 })
	if not _approx(inc.get_amount(DT.Type.FIRE), 200.0):
		print("FAIL converted inc on fire")
		return false
	if not _approx(inc.get_amount(DT.Type.PHYSICAL), 0.0):
		print("FAIL converted phys zero")
		return false
	return true