extends RefCounted
class_name TestSaveLoad

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Session = preload("res://src/player/player_session.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")
const _Campaign = preload("res://src/campaign/campaign_manager.gd")
const SAVE_SLOT := "poe2_test_save_load"

const _SaveManagerScript = preload("res://src/autoload/save_manager.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _Loader.new()
	loader.load_all()

	var save_node: Node = _SaveManagerScript.new()
	var session: RefCounted = _Session.create_new("warrior", loader, 9001)
	save_node.bind_session(session)

	_bootstrap_endgame_state(session, loader)

	var before: Dictionary = session.to_save_dict()
	if not save_node.save_session(session, SAVE_SLOT):
		failed += 1
		print("FAIL save write")
	else:
		passed += 1

	var reloaded: RefCounted = save_node.load_session(SAVE_SLOT, loader)
	if reloaded == null:
		failed += 1
		print("FAIL load session null")
		return _cleanup(save_node, passed, failed)

	var after: Dictionary = reloaded.to_save_dict()
	if _save_dicts_equal(before, after):
		passed += 1
	else:
		failed += 1
		print("FAIL save round-trip payload mismatch")

	if reloaded.class_id == "warrior" and reloaded.campaign.progression.level >= 45:
		passed += 1
	else:
		failed += 1
		print("FAIL character level restore")

	if reloaded.equipment.get_equipped("weapon") != null:
		passed += 1
	else:
		failed += 1
		print("FAIL equipped weapon")

	if reloaded.passives.allocated.has("warrior_start") and reloaded.passives.ascendancy_id != "":
		passed += 1
	else:
		failed += 1
		print("FAIL passives ascendancy")

	if reloaded.crisis_fragments.size() == 3:
		passed += 1
	else:
		failed += 1
		print("FAIL crisis fragments count=%d" % reloaded.crisis_fragments.size())

	if reloaded.atlas.seed == 9001 and reloaded.atlas.nodes_by_id.size() >= 40:
		passed += 1
	else:
		failed += 1
		print("FAIL atlas graph restore")

	if reloaded.map_device.slotted_waystone != null:
		passed += 1
	else:
		failed += 1
		print("FAIL slotted waystone")

	if reloaded.gem_hosts.size() >= 1:
		passed += 1
	else:
		failed += 1
		print("FAIL gem hosts")

	if int(reloaded.rng_seed) == 9001 and int(reloaded.combat_rng_seed) == 9001:
		passed += 1
	else:
		failed += 1
		print("FAIL rng seed")

	save_node.delete_save(SAVE_SLOT)
	if not save_node.has_save(SAVE_SLOT):
		passed += 1
	else:
		failed += 1
		print("FAIL test slot cleanup")

	return { "passed": passed, "failed": failed }


func _cleanup(save_node: Node, passed: int, failed: int) -> Dictionary:
	save_node.delete_save(SAVE_SLOT)
	return { "passed": passed, "failed": failed }


func _bootstrap_endgame_state(session: RefCounted, loader: RefCounted) -> void:
	var craft: RefCounted = _Craft.new(loader, session.rng_seed)
	var weapon: RefCounted = _Factory.from_base(loader, "iron_sword", 40)
	craft.apply_currency(weapon, "orb_of_transmutation")
	craft.apply_currency(weapon, "orb_of_augmentation")
	craft.apply_currency(weapon, "regal_orb")
	craft.apply_currency(weapon, "chaos_orb")
	craft.apply_currency(weapon, "exalted_orb")
	craft.apply_currency(weapon, "artificers_orb")
	session.equipment.equip(weapon, session.sheet)

	session.gem_hosts.append({
		"skill_gem_id": "heavy_strike",
		"support_gem_ids": ["melee_splash_support"],
		"socket_count": 3,
		"equipped": true,
	})

	var cm = session.campaign
	_simulate_full_campaign(cm, loader)
	session.passives.allocate("w_str_travel_1")
	session.passives.select_ascendancy("warrior", "titan")
	session.endgame_unlocked = true

	var ws1: RefCounted = _Waystone.create(loader, 1)
	var ws15: RefCounted = _Waystone.create(loader, 15)
	session.inventory.add_item(ws1)
	session.inventory.add_item(ws15)
	session.inventory.add_currency("chaos_orb", 12)

	var tower_id := ""
	for nid: Variant in session.atlas.nodes_by_id.keys():
		var n: Dictionary = session.atlas.nodes_by_id[nid]
		if bool(n.get("lost_tower", false)):
			tower_id = String(nid)
			break
	if not tower_id.is_empty():
		session.atlas.complete_node(tower_id)
		session.atlas.socket_tower_tablet(tower_id, "tablet_breach")

	session.atlas_passives.allocate("atlas_start")
	session.atlas_passives.allocate("ws_drop_1")
	session.map_device.slot_waystone(ws15)

	session.crisis_fragments.clear()
	session.add_crisis_fragment("crisis_fragment_faded")
	session.add_crisis_fragment("crisis_fragment_ancient")
	session.add_crisis_fragment("crisis_fragment_weathered")


func _simulate_full_campaign(cm: Object, loader: RefCounted) -> void:
	cm.complete_quest_stage("a1_clearfell", "cleared")
	cm.enter_zone("a1_cemetery")
	_grind(cm, loader, "a1_cemetery")
	cm.complete_quest_stage("a1_cemetery", "key")
	cm.defeat_boss("count_geonor")
	cm.enter_zone("a2_sands")
	_grind(cm, loader, "a2_sands")
	cm.complete_quest_stage("a2_hub", "caravan")
	cm.complete_quest_stage("a2_sands", "crossed")
	cm.complete_quest_stage("a2_dreadnought", "breached")
	_grind(cm, loader, "a2_dreadnought")
	cm.defeat_boss("jamanra")
	cm.enter_zone("a3_jungle")
	_grind(cm, loader, "a3_jungle")
	cm.complete_quest_stage("a3_mid", "depths")
	cm.complete_quest_stage("a3_jungle", "cleared")
	cm.complete_quest_stage("a3_vaal", "core")
	_grind(cm, loader, "a3_vaal_streets")
	cm.defeat_boss("doryani")
	cm.enter_zone("a3_vaal_streets")


func _save_dicts_equal(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(_normalize_save(a)) == JSON.stringify(_normalize_save(b))


func _normalize_save(d: Variant) -> Variant:
	if d is Dictionary:
		var keys: Array = (d as Dictionary).keys()
		keys.sort()
		var out: Dictionary = {}
		for k: Variant in keys:
			out[String(k)] = _normalize_save((d as Dictionary)[k])
		return out
	if d is Array:
		var arr: Array = []
		for v: Variant in d:
			arr.append(_normalize_save(v))
		return arr
	if typeof(d) == TYPE_FLOAT:
		var f := float(d)
		if is_equal_approx(f, floorf(f)):
			return int(f)
		return f
	return d


func _grind(cm: Object, loader: RefCounted, zone_id: String) -> void:
	var zone: Dictionary = loader.get_zone(zone_id)
	var area_level := int(zone.get("area_level", 1))
	for _i in 60:
		cm.progression.grant_xp(cm.progression.kill_xp(area_level, cm.progression.level))