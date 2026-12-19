extends RefCounted
class_name TestIntegrationE2E

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Session = preload("res://src/player/player_session.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")
const _Breach = preload("res://src/endgame/mechanics/breach_mechanic.gd")
const _Ritual = preload("res://src/endgame/mechanics/ritual_mechanic.gd")
const _Delirium = preload("res://src/endgame/mechanics/delirium_mechanic.gd")
const _Expedition = preload("res://src/endgame/mechanics/expedition_mechanic.gd")
const _BossProg = preload("res://src/endgame/mechanics/map_boss_progression.gd")
const _GemHost = preload("res://src/gems/gem_host.gd")
const _SaveMgr = preload("res://src/autoload/save_manager.gd")

const SAVE_SLOT := "poe2_test_e2e"


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _Loader.new()
	loader.load_all()

	var session: RefCounted = _Session.create_new("warrior", loader, 424242)
	var craft: RefCounted = _Craft.new(loader, 424242)

	# Gear crafting chain
	var weapon: RefCounted = _Factory.from_base(loader, "iron_sword", 40)
	if not craft.apply_currency(weapon, "orb_of_transmutation").get("ok", false):
		failed += 1
		print("FAIL e2e transmute")
	else:
		passed += 1
	if not craft.apply_currency(weapon, "orb_of_augmentation").get("ok", false):
		failed += 1
		print("FAIL e2e augment")
	else:
		passed += 1
	if not craft.apply_currency(weapon, "regal_orb").get("ok", false):
		failed += 1
		print("FAIL e2e regal")
	else:
		passed += 1
	if not craft.apply_currency(weapon, "chaos_orb").get("ok", false):
		failed += 1
		print("FAIL e2e chaos")
	else:
		passed += 1
	if not craft.apply_currency(weapon, "exalted_orb").get("ok", false):
		failed += 1
		print("FAIL e2e exalt")
	else:
		passed += 1
	if not craft.apply_currency(weapon, "artificers_orb").get("ok", false):
		failed += 1
		print("FAIL e2e rune socket")
	else:
		passed += 1
	if not session.equipment.equip(weapon, session.sheet):
		failed += 1
		print("FAIL e2e equip")
	else:
		passed += 1

	# Gems + spirit
	var host: RefCounted = _GemHost.new("heavy_strike", session.spirit)
	var sup_def: Dictionary = loader.support_gems_by_id.get("melee_splash_support", {})
	if host.link_support(sup_def):
		passed += 1
	else:
		failed += 1
		print("FAIL e2e support link")
	session.gem_hosts.append({
		"skill_gem_id": host.skill_gem_id,
		"support_gem_ids": host.support_gem_ids.duplicate(),
		"socket_count": host.socket_count,
		"equipped": true,
	})

	session.passives.allocate("w_str_travel_1")
	if session.passives.allocated.size() >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL e2e passives")

	_run_campaign_to_endgame(session, loader)
	if session.campaign.map_device_unlocked and session.campaign.ascendancy_unlocked:
		passed += 1
	else:
		failed += 1
		print("FAIL e2e campaign unlocks")

	session.passives.select_ascendancy("warrior", "titan")
	session.passives.allocate_ascendancy("titan_root")
	session.endgame_unlocked = true

	var ws_t1: RefCounted = _Waystone.create(loader, 1)
	var ws_t15: RefCounted = _Waystone.create(loader, 15)
	_Waystone.apply_crafted_currency(ws_t1, loader, "orb_of_transmutation", 1)
	_Waystone.apply_crafted_currency(ws_t15, loader, "orb_of_alchemy", 2)
	session.inventory.add_item(ws_t1)
	session.inventory.add_item(ws_t15)
	if _Waystone.map_tier(ws_t1) == 1 and _Waystone.map_tier(ws_t15) == 15:
		passed += 1
	else:
		failed += 1
		print("FAIL e2e waystone tiers")

	var tower_id := _complete_tower_and_tablet(session, loader)
	if tower_id != "":
		passed += 1
	else:
		failed += 1
		print("FAIL e2e tower tablet")

	session.atlas_passives.earn_from_tier_clear(1)
	session.atlas_passives.allocate("atlas_start")
	if session.atlas_passives.allocate("ws_drop_1"):
		passed += 1
	else:
		failed += 1
		print("FAIL e2e atlas passives")

	session.map_device.slot_waystone(ws_t15)
	var map_target := _first_reachable_map_node(session)
	if map_target.is_empty():
		failed += 1
		print("FAIL e2e map target")
	else:
		session.map_device.open_portals(map_target, 9009)
		session.map_device.enter_portal()

	if _run_all_mechanics(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL e2e mechanics FSM")

	var boss_prog: RefCounted = _BossProg.new(loader, 424242)
	if boss_prog.boss_waystone_drop(10) != null:
		passed += 1
	else:
		failed += 1
		print("FAIL e2e map boss drop")

	for citadel_node in ["citadel_iron", "citadel_copper", "citadel_stone"]:
		session.atlas.complete_node(citadel_node)
		var citadel_key := String(citadel_node).replace("citadel_", "")
		session.atlas_passives.earn_citadel_clear(citadel_key)
		var frag: String = boss_prog.citadel_fragment_drop(citadel_key, 15)
		if not frag.is_empty():
			session.add_crisis_fragment(frag)

	if session.crisis_fragments.size() >= 3:
		passed += 1
	else:
		failed += 1
		print("FAIL e2e fragments %d" % session.crisis_fragments.size())

	var pinnacle: Dictionary = session.map_device.try_open_pinnacle(session.crisis_fragments)
	if pinnacle.get("ok", false):
		passed += 1
	else:
		failed += 1
		print("FAIL e2e arbiter gate")

	session.atlas.complete_node("burning_monolith")
	if boss_prog.can_open_arbiter(session.crisis_fragments):
		passed += 1
	else:
		failed += 1
		print("FAIL e2e arbiter validation")

	var save_node: Node = _SaveMgr.new()
	save_node.bind_session(session)
	var fingerprint: Dictionary = _invariants(session)
	if not save_node.save_session(session, SAVE_SLOT):
		failed += 1
		print("FAIL e2e save")
	else:
		passed += 1

	var restored: RefCounted = save_node.load_session(SAVE_SLOT, loader)
	if restored == null:
		failed += 1
		print("FAIL e2e reload")
	else:
		var after: Dictionary = _invariants(restored)
		if fingerprint == after:
			passed += 1
		else:
			failed += 1
			print("FAIL e2e invariants after reload")

	save_node.delete_save(SAVE_SLOT)
	return { "passed": passed, "failed": failed }


func _run_campaign_to_endgame(session: RefCounted, loader: RefCounted) -> void:
	var cm = session.campaign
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


func _grind(cm: Object, loader: RefCounted, zone_id: String) -> void:
	var zone: Dictionary = loader.get_zone(zone_id)
	var area_level := int(zone.get("area_level", 1))
	for _i in 60:
		cm.progression.grant_xp(cm.progression.kill_xp(area_level, cm.progression.level))


func _complete_tower_and_tablet(session: RefCounted, loader: RefCounted) -> String:
	for nid: Variant in session.atlas.nodes_by_id.keys():
		var n: Dictionary = session.atlas.nodes_by_id[nid]
		if bool(n.get("lost_tower", false)):
			var tower_id := String(nid)
			session.atlas.complete_node(tower_id)
			if session.atlas.socket_tower_tablet(tower_id, "tablet_breach"):
				return tower_id
	return ""


func _first_reachable_map_node(session: RefCounted) -> String:
	for nid: Variant in session.atlas.nodes_by_id.keys():
		var nd: Dictionary = session.atlas.nodes_by_id[nid]
		if bool(nd.get("revealed", false)) and String(nid) != session.atlas.hideout_id:
			if not bool(nd.get("citadel", false)) and not bool(nd.get("lost_tower", false)):
				if session.atlas.is_reachable(session.atlas.hideout_id, String(nid)):
					return String(nid)
	return ""


func _run_all_mechanics(loader: RefCounted) -> bool:
	var breach: RefCounted = _Breach.new(loader)
	breach.touch_hand()
	breach.on_kill_inside_ring()
	breach.tick(50.0)

	var ritual: RefCounted = _Ritual.new(loader, 3)
	if not ritual.activate_altar(0):
		return false
	ritual.record_damage(60000.0)
	ritual.tick(80.0)

	var del: RefCounted = _Delirium.new(loader)
	del.cross_mirror()
	del.tick(20.0)

	var exp: RefCounted = _Expedition.new(loader)
	if not exp.place_charge(Vector2i(1, 0)):
		return false
	exp.tick(5.0)
	exp.complete_combat()
	return breach.state != _Breach.State.DORMANT and del.depth >= 1


func _invariants(session: RefCounted) -> Dictionary:
	return {
		"class": session.class_id,
		"level": session.campaign.progression.level,
		"weapon": session.equipment.get_equipped("weapon") != null,
		"asc": session.passives.ascendancy_id,
		"fragments": session.crisis_fragments.duplicate(),
		"atlas_seed": session.atlas.seed,
		"tier15": session.map_device.slotted_waystone != null
			and _Waystone.map_tier(session.map_device.slotted_waystone) == 15,
		"rng": session.rng_seed,
	}