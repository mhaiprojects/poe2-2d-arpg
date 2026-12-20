extends RefCounted
class_name EquipmentManager

const _DataPackLoader = preload("res://src/data/data_pack_loader.gd")
const _ItemInstance = preload("res://src/items/item_instance.gd")
const _StatAggregator = preload("res://src/combat/stat_aggregator.gd")

const SLOT_WEAPON := "weapon"
const SLOT_HELMET := "helmet"
const SLOT_BODY := "body"
const SLOT_GLOVES := "gloves"
const SLOT_BOOTS := "boots"
const SLOT_BELT := "belt"
const SLOT_AMULET := "amulet"
const SLOT_RING_1 := "ring_1"
const SLOT_RING_2 := "ring_2"

const ALL_GEAR_SLOTS: Array[String] = [
	SLOT_WEAPON, SLOT_HELMET, SLOT_BODY, SLOT_GLOVES, SLOT_BOOTS,
	SLOT_BELT, SLOT_AMULET, SLOT_RING_1, SLOT_RING_2,
]

var _loader: RefCounted
var equipped: Dictionary = {}
var weapon_sets: Dictionary = { "1": null, "2": null }
var active_weapon_set: int = 1


func _init(loader: RefCounted = null) -> void:
	_loader = loader if loader != null else _DataPackLoader.new()
	if not _loader.loaded:
		_loader.load_all()
	for slot in ALL_GEAR_SLOTS:
		equipped[slot] = null


func equip(item: RefCounted, sheet: RefCounted) -> bool:
	if item == null:
		return false
	var slot := resolve_slot(item)
	if slot.is_empty():
		return false
	if not item.meets_requirements(sheet, _loader):
		return false
	if slot == SLOT_WEAPON:
		weapon_sets[str(active_weapon_set)] = item
		equipped[slot] = item
		return true
	equipped[slot] = item
	return true


func swap_weapon_sets() -> void:
	active_weapon_set = 2 if active_weapon_set == 1 else 1
	equipped[SLOT_WEAPON] = weapon_sets[str(active_weapon_set)]


func set_active_weapon_set(set_num: int) -> bool:
	if set_num != 1 and set_num != 2:
		return false
	active_weapon_set = set_num
	equipped[SLOT_WEAPON] = weapon_sets[str(set_num)]
	return true


func get_weapon_for_set(set_num: int) -> RefCounted:
	return weapon_sets.get(str(set_num), null)


func equip_weapon_to_set(item: RefCounted, sheet: RefCounted, set_num: int) -> bool:
	if set_num != 1 and set_num != 2:
		return false
	if item == null:
		return false
	var base: Dictionary = item.get_base_def(_loader)
	var base_slot := String(base.get("slot", ""))
	if base_slot not in ["weapon_1h", "weapon_2h"]:
		return false
	if not item.meets_requirements(sheet, _loader):
		return false
	weapon_sets[str(set_num)] = item
	if active_weapon_set == set_num:
		equipped[SLOT_WEAPON] = item
	return true


func unequip(slot: String) -> RefCounted:
	if not equipped.has(slot):
		return null
	var prev: RefCounted = equipped[slot]
	equipped[slot] = null
	return prev


func get_equipped(slot: String) -> RefCounted:
	return equipped.get(slot, null)


func resolve_slot(item: RefCounted) -> String:
	var base: Dictionary = item.get_base_def(_loader)
	var base_slot := String(base.get("slot", ""))
	match base_slot:
		"weapon_1h", "weapon_2h":
			return SLOT_WEAPON
		"helmet":
			return SLOT_HELMET
		"body":
			return SLOT_BODY
		"gloves":
			return SLOT_GLOVES
		"boots":
			return SLOT_BOOTS
		"belt":
			return SLOT_BELT
		"amulet":
			return SLOT_AMULET
		"ring":
			if equipped[SLOT_RING_1] == null:
				return SLOT_RING_1
			return SLOT_RING_2
		_:
			return ""


func aggregate_stats() -> RefCounted:
	var agg: RefCounted = _StatAggregator.new()
	for slot in ALL_GEAR_SLOTS:
		var item: RefCounted = equipped[slot]
		if item == null:
			continue
		agg.merge(item.collect_stats(_loader))
	return agg


func equipped_summary_lines() -> Array[String]:
	var out: Array[String] = []
	for slot in ALL_GEAR_SLOTS:
		var item: RefCounted = equipped.get(slot, null)
		if item == null:
			continue
		var label: String = String(item.call("display_label")) if item.has_method("display_label") else slot
		out.append("%s: %s" % [slot, label])
	out.append("Active weapon set: %s" % ("I" if active_weapon_set == 1 else "II"))
	return out


func apply_to_character_sheet(sheet: RefCounted) -> void:
	var agg := aggregate_stats()
	sheet.strength += int(agg.get_float("strength", 0))
	sheet.dexterity += int(agg.get_float("dexterity", 0))
	sheet.intelligence += int(agg.get_float("intelligence", 0))
	sheet.max_life += agg.get_float("max_life", 0)
	sheet.max_mana += agg.get_float("max_mana", 0)
	sheet.max_energy_shield += agg.get_float("energy_shield", 0)
	sheet.accuracy += agg.get_float("accuracy", 0)
	sheet.evasion += agg.get_float("evasion", 0)


func to_save_dict() -> Dictionary:
	var out: Dictionary = {}
	for slot in ALL_GEAR_SLOTS:
		var item: RefCounted = equipped[slot]
		out[slot] = item.to_dict() if item != null else null
	out["weapon_sets"] = {
		"1": weapon_sets.get("1").to_dict() if weapon_sets.get("1") != null else null,
		"2": weapon_sets.get("2").to_dict() if weapon_sets.get("2") != null else null,
		"active": active_weapon_set,
	}
	return out


static func from_save_dict(loader: RefCounted, data: Dictionary) -> RefCounted:
	var em: RefCounted = load("res://src/items/equipment_manager.gd").new(loader)
	for slot in ALL_GEAR_SLOTS:
		var raw: Variant = data.get(slot, null)
		em.equipped[slot] = _ItemInstance.from_dict(raw) if raw != null else null
	var ws_blob: Dictionary = data.get("weapon_sets", {})
	if not ws_blob.is_empty():
		em.weapon_sets["1"] = _ItemInstance.from_dict(ws_blob["1"]) if ws_blob.get("1") != null else null
		em.weapon_sets["2"] = _ItemInstance.from_dict(ws_blob["2"]) if ws_blob.get("2") != null else null
		em.active_weapon_set = int(ws_blob.get("active", 1))
		em.equipped[SLOT_WEAPON] = em.weapon_sets[str(em.active_weapon_set)]
	else:
		em.weapon_sets[str(em.active_weapon_set)] = em.equipped[SLOT_WEAPON]
	return em