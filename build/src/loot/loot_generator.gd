extends RefCounted
class_name LootGenerator

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Item = preload("res://src/items/item_instance.gd")

var _loader: RefCounted
var _craft: RefCounted
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## zone_level drives ilvl; map_tier optional for waystone hooks
var currency_drop_weight: float = 1.0
var rarity_bonus: float = 0.0


func _init(loader: RefCounted = null, seed: int = 0) -> void:
	_loader = loader if loader != null else _Loader.new()
	if not _loader.loaded:
		_loader.load_all()
	_craft = _Craft.new(_loader, seed)
	rng.seed = seed


func roll_kill_loot(zone_level: int, map_tier: int = 0) -> Dictionary:
	var out := {
		"items": [],
		"currency": {},
		"waystone": null,
	}
	if rng.randf() < 0.15 * currency_drop_weight:
		_add_currency_drop(out, zone_level)
	if rng.randf() < 0.08:
		out["gold"] = int(out.get("gold", 0)) + rng.randi_range(2, 12) * maxi(1, zone_level / 5)
	var item_roll := rng.randf()
	var magic_thresh := 0.25 + rarity_bonus * 0.01
	var rare_thresh := 0.08 + rarity_bonus * 0.005
	var unique_thresh := 0.01 + rarity_bonus * 0.002
	if item_roll < unique_thresh:
		var u := _roll_unique(zone_level)
		if u != null:
			out["items"].append(u)
	elif item_roll < rare_thresh + unique_thresh:
		out["items"].append(_roll_rare_gear(zone_level))
	elif item_roll < magic_thresh + rare_thresh + unique_thresh:
		out["items"].append(_roll_magic_gear(zone_level))
	elif item_roll < magic_thresh + rare_thresh + unique_thresh + 0.35:
		out["items"].append(_roll_normal_gear(zone_level))
	if rng.randf() < 0.06:
		out["items"].append(_roll_uncut_gem(zone_level))
	if map_tier > 0:
		out["waystone"] = _maybe_waystone(map_tier)
	return out


func _add_currency_drop(out: Dictionary, zone_level: int) -> void:
	var pool := ["orb_of_transmutation", "orb_of_augmentation", "orb_of_alchemy"]
	if zone_level > 20:
		pool.append("chaos_orb")
	if zone_level > 35:
		pool.append("regal_orb")
	var pick: String = pool[rng.randi_range(0, pool.size() - 1)]
	out["currency"][pick] = int(out["currency"].get(pick, 0)) + rng.randi_range(1, 2)


func _roll_normal_gear(ilvl: int) -> RefCounted:
	var base_id := _pick_weighted_base(ilvl)
	return _Factory.from_base(_loader, base_id, ilvl)


func _roll_magic_gear(ilvl: int) -> RefCounted:
	var item: RefCounted = _roll_normal_gear(ilvl)
	item.rarity = _Item.Rarity.MAGIC
	_craft.apply_currency(item, "orb_of_transmutation")
	return item


func _roll_rare_gear(ilvl: int) -> RefCounted:
	var item: RefCounted = _roll_normal_gear(ilvl)
	_craft.apply_currency(item, "orb_of_alchemy")
	return item


func _roll_unique(ilvl: int) -> RefCounted:
	var pool: Array[String] = []
	var weights: Array[int] = []
	for uid: Variant in _loader.uniques_by_id:
		pool.append(String(uid))
		var u: Dictionary = _loader.uniques_by_id[uid]
		weights.append(int(u.get("drop_weight", 1)))
	if pool.is_empty():
		return null
	var idx := _weighted_index(weights)
	return _Factory.from_unique(_loader, pool[idx], ilvl)


func _pick_weighted_base(ilvl: int) -> String:
	var ids: Array[String] = []
	var weights: Array[int] = []
	for bid: Variant in _loader.base_items_by_id:
		var b: Dictionary = _loader.base_items_by_id[bid]
		if String(b.get("slot", "")) in ["flask", "charm", "waystone"]:
			continue
		if int(b.get("req_level", 1)) > ilvl + 5:
			continue
		ids.append(String(bid))
		weights.append(maxi(1, 50 - int(b.get("req_level", 1))))
	if ids.is_empty():
		return "iron_ring"
	return ids[_weighted_index(weights)]


func _maybe_waystone(map_tier: int) -> RefCounted:
	var p := clampf(1.0 - 0.04 * float(map_tier - 1), 0.15, 1.0)
	if rng.randf() > p:
		return null
	var ws: RefCounted = _Factory.from_base(_loader, "waystone_t1", 50 + map_tier)
	ws.waystone = { "map_tier": map_tier }
	return ws


func _roll_uncut_gem(ilvl: int) -> RefCounted:
	var bases: Array[String] = ["uncut_skill_gem", "uncut_support_gem", "uncut_spirit_gem"]
	var pick: String = bases[rng.randi_range(0, bases.size() - 1)]
	return _Factory.from_base(_loader, pick, ilvl)


func _weighted_index(weights: Array[int]) -> int:
	var total := 0
	for w: int in weights:
		total += w
	var roll := rng.randi_range(1, total)
	var acc := 0
	for i in weights.size():
		acc += int(weights[i])
		if roll <= acc:
			return i
	return weights.size() - 1