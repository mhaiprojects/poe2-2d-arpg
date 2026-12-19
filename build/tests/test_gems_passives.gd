extends RefCounted
class_name TestGemsPassives

const PACK = preload("res://src/data/data_pack_loader.gd")
const TREE = preload("res://src/passives/passive_tree_service.gd")
const CHAR = preload("res://src/character/character_sheet.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var data: RefCounted = PACK.new()
	data.load_all()

	if _test_passive_connectivity(data):
		passed += 1
	else:
		failed += 1
		print("FAIL passive connectivity")

	if _test_allocate_warrior(data):
		passed += 1
	else:
		failed += 1
		print("FAIL allocate warrior")

	if _test_ascendancy_pick(data):
		passed += 1
	else:
		failed += 1
		print("FAIL ascendancy")

	if _test_attribute_requirements(data):
		passed += 1
	else:
		failed += 1
		print("FAIL attribute req")

	if _test_tree_node_count(data):
		passed += 1
	else:
		failed += 1
		print("FAIL tree count")

	if _test_warrior_class(data):
		passed += 1
	else:
		failed += 1
		print("FAIL warrior class")

	return { "passed": passed, "failed": failed }


func _test_passive_connectivity(data) -> bool:
	var svc := TREE.new(data)
	return svc.validate_graph()


func _test_allocate_warrior(data) -> bool:
	var svc := TREE.new(data)
	if not svc.allocate("warrior_start"):
		return false
	return svc.allocate("w_str_travel_1")


func _test_ascendancy_pick(data) -> bool:
	var svc := TREE.new(data)
	return svc.select_ascendancy("warrior", "titan") and svc.allocate_ascendancy("titan_root")


func _test_attribute_requirements(data) -> bool:
	var spark: Dictionary = data.skill_gems_by_id["spark"]
	var sheet := { "strength": 10, "dexterity": 10, "intelligence": 20 }
	return TREE.meets_attribute_requirements(spark, sheet)


func _test_tree_node_count(data) -> bool:
	return data.passive_nodes_by_id.size() >= 45


func _test_warrior_class(data) -> bool:
	var sheet := CHAR.from_class_def(data.get_character_class("warrior"))
	return sheet.strength >= 20 and sheet.max_life >= 100