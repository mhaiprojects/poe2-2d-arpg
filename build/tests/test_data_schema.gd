extends RefCounted
class_name TestDataSchema

const _PackLoader = preload("res://src/data/data_pack_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0

	var reg: RefCounted = _PackLoader.new()
	reg.load_all()

	if reg.loaded:
		passed += 1
	else:
		failed += 1
		print("FAIL data registry loaded")

	if reg.classes_by_id.size() == 12:
		passed += 1
	else:
		failed += 1
		print("FAIL expected 12 classes got %d" % reg.classes_by_id.size())

	if reg.skill_gems_by_id.has("heavy_strike") and reg.support_gems_by_id.has("added_fire_damage_support"):
		passed += 1
	else:
		failed += 1
		print("FAIL gem index")

	if reg.passive_nodes_by_id.has("warrior_start") and reg.ascendancies_by_id.size() >= 24:
		passed += 1
	else:
		failed += 1
		print("FAIL passive index ascendancies=%d" % reg.ascendancies_by_id.size())

	var warrior: Dictionary = reg.get_character_class("warrior")
	if warrior.get("primary_attribute") == "strength":
		passed += 1
	else:
		failed += 1
		print("FAIL warrior primary attr")

	if reg.base_items_by_id.has("iron_sword") and reg.base_items_by_id.size() >= 15:
		passed += 1
	else:
		failed += 1
		print("FAIL base_items count=%d" % reg.base_items_by_id.size())

	if reg.affix_prefixes.size() >= 5 and reg.affix_suffixes.size() >= 5:
		passed += 1
	else:
		failed += 1
		print("FAIL affix tables prefixes=%d suffixes=%d" % [reg.affix_prefixes.size(), reg.affix_suffixes.size()])

	if reg.uniques_by_id.size() >= 10:
		passed += 1
	else:
		failed += 1
		print("FAIL uniques count=%d" % reg.uniques_by_id.size())

	if reg.currencies_by_id.has("chaos_orb") and reg.essences_by_id.size() >= 2 and reg.omens_by_id.size() >= 3:
		passed += 1
	else:
		failed += 1
		print("FAIL currencies/essences/omens")

	if reg.runes_by_id.size() >= 3 and reg.soul_cores_by_id.size() >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL runes/soul cores")

	if reg.flask_defs_by_id.size() >= 2 and reg.charm_defs_by_id.size() >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL flasks_charms defs")

	if reg.zones_by_id.size() == 9 and reg.zone_order.size() == 9:
		passed += 1
	else:
		failed += 1
		print("FAIL campaign zones count=%d order=%d" % [reg.zones_by_id.size(), reg.zone_order.size()])

	if reg.zones_by_id.has("a1_clearfell") and reg.zones_by_id.has("a3_doryani_arena"):
		passed += 1
	else:
		failed += 1
		print("FAIL zone ids")

	if reg.bosses_by_id.size() == 3:
		passed += 1
	else:
		failed += 1
		print("FAIL bosses count=%d" % reg.bosses_by_id.size())

	var bosses_ok := true
	for boss_id in ["count_geonor", "jamanra", "doryani"]:
		if not reg.bosses_by_id.has(boss_id):
			bosses_ok = false
			print("FAIL missing boss %s" % boss_id)
	if bosses_ok:
		passed += 1
	else:
		failed += 1

	if reg.xp_to_next.size() >= 50:
		passed += 1
	else:
		failed += 1
		print("FAIL xp table len=%d" % reg.xp_to_next.size())

	var geonor: Dictionary = reg.bosses_by_id.get("count_geonor", {})
	if int(geonor.get("phases", []).size()) >= 2:
		passed += 1
	else:
		failed += 1
		print("FAIL geonor phases")

	var prog: Dictionary = reg.campaign_acts.get("progression_unlocks", {})
	if prog.get("ascendancy_after_flag") == "boss_jamanra_defeated":
		passed += 1
	else:
		failed += 1
		print("FAIL ascendancy unlock flag")

	if prog.get("map_device_after_flag") == "boss_doryani_defeated":
		passed += 1
	else:
		failed += 1
		print("FAIL map device unlock flag")

	if reg.waystone_tiers_by_tier.size() == 15:
		passed += 1
	else:
		failed += 1
		print("FAIL waystone tiers %d" % reg.waystone_tiers_by_tier.size())

	var t15: Dictionary = reg.get_waystone_tier(15)
	if int(t15.get("monster_level", 0)) == 80 and int(t15.get("area_level", 0)) == 82:
		passed += 1
	else:
		failed += 1
		print("FAIL T15 tier row")

	if reg.waystone_prefixes.size() >= 8 and reg.waystone_suffixes.size() >= 6:
		passed += 1
	else:
		failed += 1
		print("FAIL waystone affix pools")

	if reg.precursor_tablets_by_id.size() >= 5:
		passed += 1
	else:
		failed += 1
		print("FAIL precursor tablets %d" % reg.precursor_tablets_by_id.size())

	if reg.atlas_passive_nodes_by_id.size() >= 20:
		passed += 1
	else:
		failed += 1
		print("FAIL atlas passives %d" % reg.atlas_passive_nodes_by_id.size())

	var breach_cfg: Dictionary = reg.get_endgame_config("breach")
	if float(breach_cfg.get("timer_max_sec", 0)) > 0:
		passed += 1
	else:
		failed += 1
		print("FAIL endgame breach config")

	var pinnacle: Dictionary = reg.endgame_mechanics.get("pinnacle", {})
	if String(pinnacle.get("id", "")) == "arbiter_of_ash":
		passed += 1
	else:
		failed += 1
		print("FAIL pinnacle config")

	return { "passed": passed, "failed": failed }