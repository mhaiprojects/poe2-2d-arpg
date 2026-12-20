extends RefCounted
class_name GamblingVendor

## Simplified Finn / Risu / Alva gambling — random base + rarity for gold.
## https://www.poe2wiki.net/wiki/Vendor#Gambling

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Item = preload("res://src/items/item_instance.gd")

const MAX_CHARGES := 100
const VENDOR_MAX_ILVL: Dictionary = {
	1: 15,
	2: 32,
	3: 44,
	4: 53,
	5: 60,
	6: 64,
	99: 82,
}

const ITEM_CLASS_COST: Dictionary = {
	"gloves": 771,
	"boots": 771,
	"helmet": 785,
	"shield": 785,
	"body": 1099,
	"weapon_1h": 867,
	"weapon_2h": 1099,
	"belt": 2420,
	"ring": 3025,
	"amulet": 4537,
}

var _loader: RefCounted
var _craft: RefCounted
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var purchase_charges: int = 3


func _init(loader: RefCounted = null, seed: int = 0) -> void:
	_loader = loader if loader != null else _Loader.new()
	if not _loader.loaded:
		_loader.load_all()
	_craft = _Craft.new(_loader, seed)
	rng.seed = seed


static func max_ilvl_for_act(act: int) -> int:
	if VENDOR_MAX_ILVL.has(act):
		return int(VENDOR_MAX_ILVL[act])
	return int(VENDOR_MAX_ILVL[99])


func on_unique_monster_slain() -> void:
	purchase_charges = mini(MAX_CHARGES, purchase_charges + 1)


func gamble_cost_gold(item_class: String, ilvl: int) -> int:
	var base := int(ITEM_CLASS_COST.get(item_class, 900))
	return int(float(base) * (1.0 + float(maxi(1, ilvl)) / 80.0))


func gamble(
	item_class: String,
	char_level: int,
	act: int,
	gold_available: int
) -> Dictionary:
	if purchase_charges <= 0:
		return { "ok": false, "reason": "no_charges" }
	var ilvl := mini(char_level, max_ilvl_for_act(act))
	var cost := gamble_cost_gold(item_class, ilvl)
	if gold_available < cost:
		return { "ok": false, "reason": "insufficient_gold", "cost": cost }
	var base_id := _pick_base(item_class, ilvl)
	if base_id.is_empty():
		return { "ok": false, "reason": "no_base" }
	var item: RefCounted = _Factory.from_base(_loader, base_id, ilvl)
	_roll_rarity(item)
	purchase_charges -= 1
	return {
		"ok": true,
		"item": item,
		"cost": cost,
		"ilvl": ilvl,
		"charges_remaining": purchase_charges,
	}


func _pick_base(item_class: String, ilvl: int) -> String:
	var candidates: Array[String] = []
	for bid: Variant in _loader.base_items_by_id:
		var b: Dictionary = _loader.base_items_by_id[bid]
		if int(b.get("req_level", 99)) > ilvl:
			continue
		var slot := String(b.get("slot", ""))
		if _slot_matches_class(slot, item_class):
			candidates.append(String(bid))
	if candidates.is_empty():
		return ""
	return candidates[rng.randi_range(0, candidates.size() - 1)]


func _slot_matches_class(slot: String, item_class: String) -> bool:
	return slot == item_class


func _roll_rarity(item: RefCounted) -> void:
	var r := rng.randf()
	if r < 0.01:
		item.rarity = _Item.Rarity.UNIQUE
	elif r < 0.12:
		item.rarity = _Item.Rarity.RARE
		_craft.apply_currency(item, "orb_of_alchemy")
	elif r < 0.45:
		item.rarity = _Item.Rarity.MAGIC
		_craft.apply_currency(item, "orb_of_transmutation")