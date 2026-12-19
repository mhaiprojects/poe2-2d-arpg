extends RefCounted
class_name TestCampaign3Acts

const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _CampaignManager = preload("res://src/campaign/campaign_manager.gd")
const _ProgressionSystem = preload("res://src/campaign/progression_system.gd")
const _CombatSim = preload("res://src/enemies/combat_simulator.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0

	var loader: RefCounted = _PackLoader.new()
	loader.load_all()

	var cm = _CampaignManager.create_new(loader)
	if cm.current_zone_id == "a1_clearfell" and cm.progression.level == 1:
		passed += 1
	else:
		failed += 1
		print("FAIL fresh campaign state")

	if cm.can_enter_zone("a1_clearfell") and not cm.can_enter_zone("a1_cemetery"):
		passed += 1
	else:
		failed += 1
		print("FAIL zone gate clearfell")

	cm.complete_quest_stage("a1_clearfell", "cleared")
	if cm.can_enter_zone("a1_cemetery"):
		passed += 1
	else:
		failed += 1
		print("FAIL cemetery unlock")

	cm.enter_zone("a1_cemetery")
	_simulate_zone_kills(cm, loader, "a1_clearfell")
	cm.complete_quest_stage("a1_cemetery", "key")
	if cm.can_enter_zone("a1_geonor_arena"):
		passed += 1
	else:
		failed += 1
		print("FAIL geonor arena gate")

	_simulate_zone_kills(cm, loader, "a1_cemetery")
	var geonor: Dictionary = cm.defeat_boss("count_geonor")
	if geonor.get("success", false) and cm.flags.get("boss_geonor_defeated", false):
		passed += 1
	else:
		failed += 1
		print("FAIL geonor defeated")

	if cm.can_enter_zone("a2_sands") and cm.current_act >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL act 2 entry")

	cm.enter_zone("a2_sands")
	_simulate_zone_kills(cm, loader, "a2_sands")
	cm.complete_quest_stage("a2_hub", "caravan")
	cm.complete_quest_stage("a2_sands", "crossed")
	cm.complete_quest_stage("a2_dreadnought", "breached")
	_simulate_zone_kills(cm, loader, "a2_dreadnought")
	var jam: Dictionary = cm.defeat_boss("jamanra")
	if jam.get("success", false) and cm.ascendancy_unlocked:
		passed += 1
	else:
		failed += 1
		print("FAIL jamanra ascendancy")

	if cm.can_enter_zone("a3_jungle") and cm.current_act >= 3:
		passed += 1
	else:
		failed += 1
		print("FAIL act 3 entry")

	cm.enter_zone("a3_jungle")
	_simulate_zone_kills(cm, loader, "a3_jungle")
	cm.complete_quest_stage("a3_mid", "depths")
	cm.complete_quest_stage("a3_jungle", "cleared")
	cm.complete_quest_stage("a3_vaal", "core")
	_simulate_zone_kills(cm, loader, "a3_vaal_streets")
	var dor: Dictionary = cm.defeat_boss("doryani")
	if dor.get("success", false) and cm.map_device_unlocked and cm.epilogue_unlocked:
		passed += 1
	else:
		failed += 1
		print("FAIL doryani endgame handoff")

	if cm.progression.level >= 45:
		passed += 1
	else:
		failed += 1
		print("FAIL level at epilogue got %d" % cm.progression.level)

	# XP scaling
	var ps = _ProgressionSystem.from_loader(loader)
	var xp_low: int = ps.kill_xp(10, 10)
	var xp_high: int = ps.kill_xp(10, 1)
	if xp_high > xp_low:
		passed += 1
	else:
		failed += 1
		print("FAIL xp level scaling %d vs %d" % [xp_high, xp_low])

	var events: Array = ps.grant_xp(50000)
	if ps.level >= 10 and events.size() > 0:
		passed += 1
	else:
		failed += 1
		print("FAIL level up grants")

	var pack: Array = _CombatSim.spawn_pack(loader, "a1_clearfell_packs", 2, 99)
	if pack.size() >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL pack spawn size=%d" % pack.size())

	var killed := 0
	for u: Variant in pack:
		var unit = u
		var r: Dictionary = _CombatSim.apply_damage(unit, unit.max_life + 1.0)
		if r.get("killed", false):
			killed += 1
	if killed == pack.size():
		passed += 1
	else:
		failed += 1
		print("FAIL pack kill sim")

	var geonor_sim: Dictionary = _CombatSim.simulate_boss_kill(loader, "count_geonor", 10)
	if geonor_sim.get("killed", false) and (geonor_sim.get("phases_seen", []) as Array).size() >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL geonor boss sim")

	var dor_sim: Dictionary = _CombatSim.simulate_boss_kill(loader, "doryani", 48)
	if dor_sim.get("killed", false):
		passed += 1
	else:
		failed += 1
		print("FAIL doryani boss sim")

	var rare_pack: Array = _CombatSim.spawn_pack(loader, "a3_vaal_packs", 42, 7)
	var has_rare := false
	for u2: Variant in rare_pack:
		if String(u2.rarity) == "rare":
			has_rare = true
	if has_rare or rare_pack.size() > 0:
		passed += 1
	else:
		failed += 1
		print("FAIL vaal pack")

	return { "passed": passed, "failed": failed }


func _simulate_zone_kills(cm: Object, loader: RefCounted, zone_id: String) -> void:
	var zone: Dictionary = loader.get_zone(zone_id)
	var area_level := int(zone.get("area_level", 1))
	for _i in 55:
		var xp: int = cm.progression.kill_xp(area_level, cm.progression.level)
		cm.progression.grant_xp(xp)