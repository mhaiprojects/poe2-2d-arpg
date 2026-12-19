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

	return { "passed": passed, "failed": failed }