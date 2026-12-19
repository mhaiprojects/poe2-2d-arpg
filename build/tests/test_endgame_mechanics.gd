extends RefCounted
class_name TestEndgameMechanics

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Breach = preload("res://src/endgame/mechanics/breach_mechanic.gd")
const _Ritual = preload("res://src/endgame/mechanics/ritual_mechanic.gd")
const _Delirium = preload("res://src/endgame/mechanics/delirium_mechanic.gd")
const _Expedition = preload("res://src/endgame/mechanics/expedition_mechanic.gd")
const _BossProg = preload("res://src/endgame/mechanics/map_boss_progression.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _Loader.new()
	loader.load_all()

	# Breach
	var breach: RefCounted = _Breach.new(loader)
	breach.touch_hand()
	if breach.state == _Breach.State.EXPANDING:
		passed += 1
	else:
		failed += 1
		print("FAIL breach expand")
	breach.on_kill_inside_ring()
	breach.tick(30.0)
	breach.tick(20.0)
	if breach.state == _Breach.State.CLOSED or breach.state == _Breach.State.COLLAPSING:
		passed += 1
	else:
		failed += 1
		print("FAIL breach timer close state=%d" % breach.state)

	# Ritual
	var ritual: RefCounted = _Ritual.new(loader, 1)
	if ritual.activate_altar(0):
		passed += 1
	else:
		failed += 1
		print("FAIL ritual activate")
	ritual.record_damage(55000.0)
	if ritual.tribute >= 50:
		passed += 1
	else:
		failed += 1
		print("FAIL ritual tribute")
	ritual.tick(80.0)
	if ritual.altar_states[0] == _Ritual.AltarState.TRIBUTE_PENDING:
		passed += 1
	else:
		failed += 1
		print("FAIL ritual waves")
	var buy: Dictionary = ritual.spend_tribute_on_reward(0)
	if buy.get("ok", false):
		passed += 1
	else:
		failed += 1
		print("FAIL ritual shop")

	return { "passed": passed, "failed": failed }


func _run_pack_b(loader: RefCounted, passed: int, failed: int) -> Dictionary:
	# Delirium
	var del: RefCounted = _Delirium.new(loader)
	del.cross_mirror()
	del.tick(17.0)
	if del.depth >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL delirium depth")
	if del.monster_damage_scale() > 1.0:
		passed += 1
	else:
		failed += 1
		print("FAIL delirium scale")

	# Expedition
	var exp: RefCounted = _Expedition.new(loader)
	if exp.place_charge(Vector2i(1, 0)) and exp.place_charge(Vector2i(2, 0)) and exp.place_charge(Vector2i(3, 0)):
		passed += 1
	else:
		failed += 1
		print("FAIL expedition place")
	exp.tick(4.0)
	if exp.state == _Expedition.State.COMBAT:
		passed += 1
	else:
		failed += 1
		print("FAIL expedition detonate state=%d" % exp.state)
	exp.complete_combat()
	if int(exp.rewards.get("expedition_artifact", 0)) > 0:
		passed += 1
	else:
		failed += 1
		print("FAIL expedition rewards")

	# Map boss + pinnacle
	var boss: RefCounted = _BossProg.new(loader, 77)
	var drop_ws: RefCounted = boss.boss_waystone_drop(5)
	if _Waystone.map_tier(drop_ws) >= 6:
		passed += 1
	else:
		failed += 1
		print("FAIL boss waystone tier")

	var frags: Array = [
		"crisis_fragment_faded",
		"crisis_fragment_ancient",
		"crisis_fragment_weathered",
	]
	if boss.can_open_arbiter(frags):
		passed += 1
	else:
		failed += 1
		print("FAIL arbiter fragments")

	return { "passed": passed, "failed": failed }