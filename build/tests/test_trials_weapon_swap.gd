extends RefCounted
class_name TestTrialsWeaponSwap

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Session = preload("res://src/player/player_session.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Trials = preload("res://src/endgame/ascendancy_trials.gd")
const _SaveManagerScript = preload("res://src/autoload/save_manager.gd")
const _GemHost = preload("res://src/gems/gem_host.gd")

const SAVE_SLOT := "poe2_test_weapon_swap"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _Loader.new()
	loader.load_all()

	if _test_sekhemas_honour_boons(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL sekhemas honour/boons")

	if _test_sekhemas_ascendancy_points(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL sekhemas ascendancy points")

	if _test_chaos_ultimatum(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL chaos ultimatum")

	if _test_weapon_swap_loadouts(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL weapon swap loadouts")

	if _test_skill_bound_swap(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL skill bound swap")

	if _test_weapon_set_passives(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL weapon set passives")

	if _test_save_round_trip(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL weapon/trials save round-trip")

	return { "passed": passed, "failed": failed }


func _test_sekhemas_honour_boons(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 77)
	var trials: RefCounted = session.ascendancy_trials
	var start: Dictionary = trials.start_sekhemas(session.sheet, 1)
	if not start.get("ok", false):
		return false
	if trials.honour_max <= 0.0:
		return false
	trials.sekhemas_take_damage(10.0)
	if trials.honour_current >= trials.honour_max:
		return false
	if not trials.grant_boon("boon_fury"):
		return false
	var stats: Dictionary = trials.aggregated_trial_stats()
	if float(stats.get("physical_damage_+%", 0.0)) < 15.0:
		return false
	trials.apply_affliction("afflict_weak")
	stats = trials.aggregated_trial_stats()
	return float(stats.get("damage_+%", 0.0)) < 0.0


func _test_sekhemas_ascendancy_points(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 88)
	var trials: RefCounted = session.ascendancy_trials
	session.passives.ascendancy_points_available = 0
	trials.start_sekhemas(session.sheet, 1)
	for _i in 3:
		trials.sekhemas_advance_room("boon_vigor")
	var res: Dictionary = trials.sekhemas_complete_boss(session.passives)
	if not res.get("ok", false):
		return false
	return session.passives.ascendancy_points_available == 2


func _test_chaos_ultimatum(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 99)
	var trials: RefCounted = session.ascendancy_trials
	var start: Dictionary = trials.start_chaos()
	if not start.get("ok", false):
		return false
	var choices: Array = start.get("choices", [])
	if choices.is_empty():
		return false
	if not trials.chaos_pick_modifier(String(choices[0])):
		return false
	var round_res: Dictionary = trials.chaos_complete_round(true)
	if not round_res.get("ok", false):
		return false
	if int(round_res.get("reward", {}).get("round", 0)) != 1:
		return false
	session.passives.ascendancy_points_available = 0
	trials.chaos_round = 3
	trials.chaos_milestones_claimed["3"] = true
	var cash: Dictionary = trials.chaos_cash_out(session.passives)
	return cash.get("ok", false) and session.passives.ascendancy_points_available >= 2


func _test_weapon_swap_loadouts(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 101)
	var w1: RefCounted = _Factory.from_base(loader, "iron_sword", 5)
	var w2: RefCounted = _Factory.from_base(loader, "rusty_dagger", 5)
	session.equipment.equip_weapon_to_set(w1, session.sheet, 1)
	session.equipment.equip_weapon_to_set(w2, session.sheet, 2)
	if session.equipment.get_weapon_for_set(1).base_id != "iron_sword":
		return false
	if session.equipment.active_weapon_set != 1:
		return false
	session.swap_weapon_sets()
	if session.equipment.active_weapon_set != 2:
		return false
	return session.equipment.get_equipped("weapon").base_id == "rusty_dagger"


func _test_skill_bound_swap(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 102)
	var w1: RefCounted = _Factory.from_base(loader, "iron_sword", 5)
	var w2: RefCounted = _Factory.from_base(loader, "rusty_dagger", 5)
	session.equipment.equip_weapon_to_set(w1, session.sheet, 1)
	session.equipment.equip_weapon_to_set(w2, session.sheet, 2)
	session.equipment.set_active_weapon_set(1)
	session.passives.set_active_weapon_set(1)
	var host: RefCounted = _GemHost.new("heavy_strike")
	host.bind_weapon_set("2")
	var need: int = session.prepare_skill_cast(host)
	return need == 2 and session.equipment.active_weapon_set == 2


func _test_weapon_set_passives(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 103)
	if not session.passives.allocate_weapon_set("ws_set_damage_1", 1):
		return false
	if not session.passives.allocate_weapon_set("ws_set_spell_2", 2):
		return false
	session.passives.set_active_weapon_set(1)
	session.equipment.set_active_weapon_set(1)
	var s1: Dictionary = session.passives.aggregated_stats()
	session.passives.set_active_weapon_set(2)
	session.equipment.set_active_weapon_set(2)
	var s2: Dictionary = session.passives.aggregated_stats()
	if float(s1.get("physical_damage_+%", 0.0)) < 12.0:
		return false
	return float(s2.get("spell_damage_+%", 0.0)) >= 14.0


func _test_save_round_trip(loader: RefCounted) -> bool:
	var save_node: Node = _SaveManagerScript.new()
	var session: RefCounted = _Session.create_new("warrior", loader, 104)
	var w1: RefCounted = _Factory.from_base(loader, "iron_sword", 10)
	var w2: RefCounted = _Factory.from_base(loader, "rusty_dagger", 10)
	session.equipment.equip_weapon_to_set(w1, session.sheet, 1)
	session.equipment.equip_weapon_to_set(w2, session.sheet, 2)
	session.swap_weapon_sets()
	session.passives.allocate_weapon_set("ws_set_damage_1", 1)
	session.ascendancy_trials.start_sekhemas(session.sheet, 1)
	session.audio_muted = true
	if not save_node.save_session(session, SAVE_SLOT):
		return false
	var reloaded: RefCounted = save_node.load_session(SAVE_SLOT, loader)
	save_node.delete_save(SAVE_SLOT)
	if reloaded == null:
		return false
	if reloaded.equipment.active_weapon_set != 2:
		return false
	if reloaded.equipment.get_weapon_for_set(1).base_id != "iron_sword":
		return false
	if not reloaded.passives.weapon_set_allocated["1"].has("ws_set_damage_1"):
		return false
	if not reloaded.audio_muted:
		return false
	return (
		reloaded.ascendancy_trials.is_active()
		and reloaded.ascendancy_trials.active_trial_id == "trial_sekhemas"
	)