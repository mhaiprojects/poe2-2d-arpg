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

	if reg.classes_by_id.size() == 3:
		passed += 1
	else:
		failed += 1
		print("FAIL expected 3 classes got %d" % reg.classes_by_id.size())

	if reg.skill_gems_by_id.has("heavy_strike") and reg.support_gems_by_id.has("added_fire_damage_support"):
		passed += 1
	else:
		failed += 1
		print("FAIL gem index")

	if reg.passive_nodes_by_id.has("warrior_start") and reg.ascendancies_by_id.size() == 9:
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

	return { "passed": passed, "failed": failed }