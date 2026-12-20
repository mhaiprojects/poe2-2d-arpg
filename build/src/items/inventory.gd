extends RefCounted
class_name Inventory

const DEFAULT_BAG_SLOTS := 40

var bag_slots: Array = []
var currency: Dictionary = {}
var stash_items: Array = []
var gold: int = 0


func _init(bag_size: int = DEFAULT_BAG_SLOTS) -> void:
	bag_slots.resize(bag_size)
	for i in bag_size:
		bag_slots[i] = null


func add_currency(currency_id: String, amount: int) -> void:
	if amount <= 0:
		return
	currency[currency_id] = int(currency.get(currency_id, 0)) + amount


func add_gold(amount: int) -> void:
	if amount > 0:
		gold += amount


func spend_gold(amount: int) -> bool:
	if amount <= 0 or gold < amount:
		return false
	gold -= amount
	return true


func spend_currency(currency_id: String, amount: int) -> bool:
	var have := int(currency.get(currency_id, 0))
	if have < amount:
		return false
	currency[currency_id] = have - amount
	if int(currency[currency_id]) == 0:
		currency.erase(currency_id)
	return true


func first_empty_bag_slot() -> int:
	for i in bag_slots.size():
		if bag_slots[i] == null:
			return i
	return -1


func add_item(item: RefCounted) -> bool:
	var idx := first_empty_bag_slot()
	if idx < 0:
		return false
	bag_slots[idx] = item
	return true


func add_loot_bundle(bundle: Dictionary) -> int:
	var added := 0
	for cid: Variant in bundle.get("currency", {}):
		add_currency(String(cid), int(bundle["currency"][cid]))
		added += 1
	for item: Variant in bundle.get("items", []):
		if add_item(item):
			added += 1
	var ws: Variant = bundle.get("waystone", null)
	if ws != null and add_item(ws):
		added += 1
	add_gold(int(bundle.get("gold", 0)))
	return added


func to_save_dict() -> Dictionary:
	var bag: Array = []
	for slot: Variant in bag_slots:
		if slot == null:
			bag.append(null)
		else:
			bag.append((slot as RefCounted).to_dict())
	var stash: Array = []
	for item: Variant in stash_items:
		if item == null:
			stash.append(null)
		else:
			stash.append((item as RefCounted).to_dict())
	return {
		"bag": bag,
		"currency": currency.duplicate(true),
		"stash": stash,
		"gold": gold,
	}


static func from_save_dict(data: Dictionary) -> RefCounted:
	const _Item = preload("res://src/items/item_instance.gd")
	var inv: RefCounted = load("res://src/items/inventory.gd").new()
	inv.currency = data.get("currency", {}).duplicate(true)
	inv.gold = int(data.get("gold", 0))
	inv.bag_slots.clear()
	for entry: Variant in data.get("bag", []):
		if entry == null:
			inv.bag_slots.append(null)
		else:
			inv.bag_slots.append(_Item.from_dict(entry as Dictionary))
	inv.stash_items.clear()
	for entry: Variant in data.get("stash", []):
		if entry == null:
			inv.stash_items.append(null)
		else:
			inv.stash_items.append(_Item.from_dict(entry as Dictionary))
	if inv.bag_slots.is_empty():
		inv.bag_slots.resize(DEFAULT_BAG_SLOTS)
		for i in DEFAULT_BAG_SLOTS:
			inv.bag_slots[i] = null
	return inv