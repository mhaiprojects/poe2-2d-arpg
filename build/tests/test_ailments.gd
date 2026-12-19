extends RefCounted
class_name TestAilments

const PKT = preload("res://src/combat/damage_packet.gd")
const DT = preload("res://src/combat/damage_types.gd")
const AIL = preload("res://src/combat/ailment_processor.gd")
const STUN = preload("res://src/combat/stun_meter.gd")
const RNG = preload("res://src/combat/combat_rng.gd")
const DOT = preload("res://src/combat/dot_resolver.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	if _test_threshold():
		passed += 1
	else:
		failed += 1
	if _test_ignite_threshold():
		passed += 1
	else:
		failed += 1
	if _test_chill_always():
		passed += 1
	else:
		failed += 1
	if _test_bleed_chance():
		passed += 1
	else:
		failed += 1
	if _test_avoid_100():
		passed += 1
	else:
		failed += 1
	if _test_stun_buildup():
		passed += 1
	else:
		failed += 1
	if _test_stun_iframes():
		passed += 1
	else:
		failed += 1
	if _test_dot_tick():
		passed += 1
	else:
		failed += 1
	return { "passed": passed, "failed": failed }


func _test_threshold() -> bool:
	var ctx := AIL.DefenderAilmentContext.new()
	ctx.max_life = 200.0
	var t := AIL.ailment_threshold(ctx)
	if t != 100.0:
		print("FAIL threshold t=%s" % t)
		return false
	return true


func _test_ignite_threshold() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.FIRE, 40.0)
	var ctx := AIL.DefenderAilmentContext.new()
	ctx.max_life = 100.0
	var rng := RNG.new(1)
	var low := AIL.apply_from_hit(pkt, ctx, rng)
	if low["applied"].has("ignite"):
		print("FAIL ignite below threshold")
		return false
	pkt.set_amount(DT.Type.FIRE, 55.0)
	var high := AIL.apply_from_hit(pkt, ctx, rng)
	if not high["applied"].has("ignite"):
		print("FAIL ignite above threshold")
		return false
	return true


func _test_chill_always() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.COLD, 10.0)
	var ctx := AIL.DefenderAilmentContext.new()
	var out := AIL.apply_from_hit(pkt, ctx, RNG.new(3))
	if not out["applied"].has("chill"):
		print("FAIL chill")
		return false
	return true


func _test_bleed_chance() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.PHYSICAL, 50.0)
	var ctx := AIL.DefenderAilmentContext.new()
	var rng := RNG.new(99)
	var got_bleed := false
	for i in 40:
		var out := AIL.apply_from_hit(pkt, ctx, rng, 1.0, 0.0)
		if out["applied"].has("bleed"):
			got_bleed = true
			break
	if not got_bleed:
		print("FAIL bleed chance")
		return false
	return true


func _test_avoid_100() -> bool:
	var pkt := PKT.new()
	pkt.set_amount(DT.Type.FIRE, 200.0)
	var ctx := AIL.DefenderAilmentContext.new()
	ctx.max_life = 100.0
	ctx.avoid_ailment_chance = 100.0
	var out := AIL.apply_from_hit(pkt, ctx, RNG.new(1))
	if out["applied"].size() != 0:
		print("FAIL avoid 100")
		return false
	return true


func _test_stun_buildup() -> bool:
	var meter := STUN.new(90.0, 2.0)
	if meter.add_from_hit(100.0, 1.0):
		print("FAIL stun too early")
		return false
	if not meter.add_from_hit(100.0, 1.0):
		print("FAIL stun threshold")
		return false
	return true


func _test_stun_iframes() -> bool:
	var meter := STUN.new(10.0, 1.0)
	if meter.add_from_hit(500.0, 1.0, true):
		print("FAIL stun iframes")
		return false
	return true


func _test_dot_tick() -> bool:
	var out := DOT.tick_damage(20.0, 3.0, 1.0)
	if absf(out["damage"] - 20.0) > 0.01 or absf(out["remaining"] - 2.0) > 0.01:
		print("FAIL dot tick")
		return false
	return true