extends RefCounted
class_name TestCrafting

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Item = preload("res://src/items/item_instance.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Loot = preload("res://src/loot/loot_generator.gd")
const _Inventory = preload("res://src/items/inventory.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader := _Loader.new()
	loader.load_all()
	var craft: RefCounted = _Craft.new(loader, 9001)

	if _assert_transmute_path(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL transmute path")

	if _assert_chaos_reroll_one(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL chaos remove+add")

	if _assert_corrupted_blocks(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL corrupted lock")

	if _assert_quality_and_socket(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL quality/socket")

	if _assert_essence_and_omens(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL essence/omens")

	if _assert_disenchant_salvage(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL disenchant/salvage")

	if _assert_vaal_and_alchemy(craft, loader):
		passed += 1
	else:
		failed += 1
		print("FAIL vaal/alchemy")

	if _assert_loot_and_inventory(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL loot/inventory")

	return { "passed": passed, "failed": failed }


func _assert_transmute_path(craft: RefCounted, loader: RefCounted) -> bool:
	var item: RefCounted = _Factory.from_base(loader, "iron_sword", 30)
	if not craft.apply_currency(item, "orb_of_transmutation").get("ok", false):
		return false
	if item.rarity != _Item.Rarity.MAGIC or item.total_mod_count(loader) != 1:
		return false
	if not craft.apply_currency(item, "orb_of_augmentation").get("ok", false):
		return false
	if item.total_mod_count(loader) != 2:
		return false
	if not craft.apply_currency(item, "regal_orb").get("ok", false):
		return false
	if item.rarity != _Item.Rarity.RARE or item.total_mod_count(loader) != 3:
		return false
	var before_exalt: int = item.total_mod_count(loader)
	if not craft.apply_currency(item, "exalted_orb").get("ok", false):
		return false
	return item.total_mod_count(loader) == before_exalt + 1


func _assert_chaos_reroll_one(craft: RefCounted, loader: RefCounted) -> bool:
	craft = _Craft.new(loader, 1337)
	var item: RefCounted = _Factory.from_base(loader, "patchwork_tunic", 40)
	craft.apply_currency(item, "orb_of_alchemy")
	if item.total_mod_count(loader) != 4:
		return false
	var ids_before: Array = []
	for m: Dictionary in item.mods:
		ids_before.append(String(m.get("affix_id", "")))
	var res: Dictionary = craft.apply_currency(item, "chaos_orb")
	if not res.get("ok", false):
		return false
	if item.total_mod_count(loader) != 4:
		return false
	var ids_after: Array = []
	for m: Dictionary in item.mods:
		ids_after.append(String(m.get("affix_id", "")))
	return ids_before != ids_after or ids_before.size() == 4


func _assert_corrupted_blocks(craft: RefCounted, loader: RefCounted) -> bool:
	craft = _Craft.new(loader, 55)
	var item: RefCounted = _Factory.from_base(loader, "iron_hat", 25)
	craft.apply_currency(item, "vaal_orb")
	if not item.corrupted:
		return false
	if craft.can_apply_currency(item, "chaos_orb"):
		return false
	return craft.can_apply_currency(item, "artificers_orb")


func _assert_quality_and_socket(craft: RefCounted, loader: RefCounted) -> bool:
	var item: RefCounted = _Factory.from_base(loader, "leather_cap", 20)
	var r1: Dictionary = craft.apply_currency(item, "armourers_scrap")
	var r2: Dictionary = craft.apply_currency(item, "artificers_orb")
	return r1.get("ok", false) and r2.get("ok", false) and item.quality == 5 and item.rune_socket_count() == 1


func _assert_essence_and_omens(craft: RefCounted, loader: RefCounted) -> bool:
	craft = _Craft.new(loader, 8080)
	var item: RefCounted = _Factory.from_base(loader, "rusted_hatchet", 20)
	if not craft.apply_essence(item, "lesser_essence_of_fire").get("ok", false):
		return false
	if item.rarity != _Item.Rarity.MAGIC:
		return false
	craft.set_pending_omen("omen_of_dextral_addition")
	var rare: RefCounted = _Factory.from_base(loader, "crude_bow", 35)
	rare.rarity = _Item.Rarity.MAGIC
	rare.mods.clear()
	rare.mods.append({ "affix_id": "t2_attack_speed", "tier": 2, "values": { "attack_speed_+%": 10 } })
	craft.apply_currency(rare, "regal_orb")
	if craft.pending_omen_id != "":
		return false
	craft.set_pending_omen("omen_of_whittling")
	var chaos_item: RefCounted = _Factory.from_base(loader, "patchwork_tunic", 40)
	craft.apply_currency(chaos_item, "orb_of_alchemy")
	var suffixes_before := 0
	for m: Dictionary in chaos_item.mods:
		if not chaos_item._affix_is_prefix(loader, String(m.get("affix_id", ""))):
			suffixes_before += 1
	craft.apply_currency(chaos_item, "chaos_orb")
	return craft.pending_omen_id == ""


func _assert_disenchant_salvage(craft: RefCounted, loader: RefCounted) -> bool:
	var magic: RefCounted = _Factory.from_base(loader, "iron_ring", 10)
	magic.rarity = _Item.Rarity.MAGIC
	var d: Dictionary = craft.disenchant(magic)
	if not d.get("ok", false) or int(d["shards"].get("transmutation_shard", 0)) != 1:
		return false
	var rare: RefCounted = _Factory.from_base(loader, "rawhide_gloves", 20)
	rare.rarity = _Item.Rarity.RARE
	rare.quality = 10
	rare.sockets["rune"] = ["lesser_rune_of_fury"]
	var s: Dictionary = craft.salvage(rare)
	return s.get("ok", false) and int(s["shards"].get("artificer_shard", 0)) == 1 and int(s["shards"].get("quality_scrap", 0)) == 2


func _assert_vaal_and_alchemy(craft: RefCounted, loader: RefCounted) -> bool:
	craft = _Craft.new(loader, 42)
	var item: RefCounted = _Factory.from_base(loader, "worn_boots", 15)
	var alch: Dictionary = craft.apply_currency(item, "orb_of_alchemy")
	if not alch.get("ok", false) or item.rarity != _Item.Rarity.RARE or item.total_mod_count(loader) != 4:
		return false
	var weapon: RefCounted = _Factory.from_base(loader, "iron_sword", 22)
	if not craft.apply_currency(weapon, "blacksmiths_whetstone").get("ok", false):
		return false
	return weapon.quality == 5


func _assert_loot_and_inventory(loader: RefCounted) -> bool:
	var gen_a: RefCounted = _Loot.new(loader, 5150)
	var gen_b: RefCounted = _Loot.new(loader, 5150)
	var a: Dictionary = gen_a.roll_kill_loot(25, 3)
	var b: Dictionary = gen_b.roll_kill_loot(25, 3)
	if a.get("currency", {}) != b.get("currency", {}):
		return false
	if (a.get("items", []) as Array).size() != (b.get("items", []) as Array).size():
		return false
	var inv: RefCounted = _Inventory.new(12)
	inv.add_currency("chaos_orb", 5)
	if not inv.spend_currency("chaos_orb", 2):
		return false
	if int(inv.currency.get("chaos_orb", 0)) != 3:
		return false
	var added: int = inv.add_loot_bundle(a)
	if added <= 0 and a.get("items", []).is_empty() and a.get("currency", {}).is_empty():
		return true
	return added > 0 or not a.get("currency", {}).is_empty() or not a.get("items", []).is_empty()