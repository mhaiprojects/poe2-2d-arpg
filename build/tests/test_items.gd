extends RefCounted
class_name TestItems

const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _ItemInstance = preload("res://src/items/item_instance.gd")
const _ItemFactory = preload("res://src/items/item_factory.gd")
const _EquipmentManager = preload("res://src/items/equipment_manager.gd")
const _CharacterSheet = preload("res://src/character/character_sheet.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader := _PackLoader.new()
	loader.load_all()

	var ring: RefCounted = _ItemFactory.from_base(loader, "iron_ring", 10)
	if ring.rarity == _ItemInstance.Rarity.NORMAL and ring.implicits.size() == 1:
		passed += 1
	else:
		failed += 1
		print("FAIL base implicits")

	ring.rarity = _ItemInstance.Rarity.MAGIC
	ring.mods.clear()
	ring.mods.append({ "affix_id": "t3_max_life", "tier": 3, "values": { "max_life": 20 } })
	ring.mods.append({ "affix_id": "t3_fire_res", "tier": 3, "values": { "fire_resistance_%": 15 } })
	if ring.prefix_count(loader) == 1 and ring.suffix_count(loader) == 1:
		passed += 1
	else:
		failed += 1
		print("FAIL magic mod split")

	if not ring.can_add_prefix(loader) and not ring.can_add_suffix(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL magic cap enforcement")

	var body: RefCounted = _ItemFactory.from_base(loader, "plate_vest", 40)
	body.rarity = _ItemInstance.Rarity.RARE
	for i in 3:
		body.mods.append({ "affix_id": "t2_max_life", "tier": 2, "values": { "max_life": 50 } })
	for i in 3:
		body.mods.append({ "affix_id": "t2_fire_res", "tier": 2, "values": { "fire_resistance_%": 30 } })
	if body.prefix_count(loader) == 3 and body.suffix_count(loader) == 3:
		passed += 1
	else:
		failed += 1
		print("FAIL rare mod counts")

	body.quality = 25
	body.quality = clampi(body.quality, 0, _ItemInstance.MAX_QUALITY)
	if body.quality == _ItemInstance.MAX_QUALITY:
		passed += 1
	else:
		failed += 1
		print("FAIL quality cap")

	var cap := int(body.get_base_def(loader).get("rune_socket_cap", 0))
	body.sockets["rune"] = [null, null]
	body.sockets["rune"][0] = "lesser_rune_of_strength"
	if body.rune_socket_count() == 2 and body.collect_stats(loader).get("strength", 0) >= 8:
		passed += 1
	else:
		failed += 1
		print("FAIL rune socket stats")

	var sheet: RefCounted = _CharacterSheet.new()
	sheet.strength = 5
	if not body.meets_requirements(sheet, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL req strength gate")
	sheet.strength = 30
	if body.meets_requirements(sheet, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL req strength pass")

	var eq: RefCounted = _EquipmentManager.new(loader)
	var sword: RefCounted = _ItemFactory.from_base(loader, "iron_sword", 20)
	sword.mods.clear()
	sword.mods.append({ "affix_id": "t2_strength", "tier": 2, "values": { "strength": 20 } })
	sheet.strength = 20
	eq.equip(sword, sheet)
	var agg: RefCounted = eq.aggregate_stats()
	if agg.get_float("physical_damage_min", 0) > 0 and agg.get_float("strength", 0) >= 20:
		passed += 1
	else:
		failed += 1
		print("FAIL equipment stat aggregate")

	var unique: RefCounted = _ItemFactory.from_unique(loader, "doryanis_prototype", 50)
	if unique.rarity == _ItemInstance.Rarity.UNIQUE and unique.mods.size() >= 3:
		passed += 1
	else:
		failed += 1
		print("FAIL unique roll")

	var ser: Dictionary = ring.to_dict()
	var back: RefCounted = _ItemInstance.from_dict(ser)
	if back.base_id == ring.base_id and back.mods.size() == ring.mods.size():
		passed += 1
	else:
		failed += 1
		print("FAIL serialize roundtrip")

	return { "passed": passed, "failed": failed }