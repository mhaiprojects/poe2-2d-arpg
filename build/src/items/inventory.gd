extends RefCounted
class_name Inventory

const DEFAULT_BAG_SLOTS := 40

var bag_slots: Array = []
var currency: Dictionary = {}
var stash_items: Array = []


func _init(bag_size: int = DEFAULT_BAG_SLOTS) -> void:
	bag_slots.resize(bag_size)
	for i in bag_size:
		bag_slots[i] = null


func add_currency(currency_id: String, amount: int) -> void:
	if amount <= 0:
		return
	currency[currency_id] = int(currency.get(currency_id, 0)) + amount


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
	return added


func to_save_dict() -> Dictionary:
	return {
		"bag": bag_slots.duplicate(true),
		"currency": currency.duplicate(true),
		"stash": stash_items.duplicate(true),
	}