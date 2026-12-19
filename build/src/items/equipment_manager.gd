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
	equipped[slot] = item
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
	return out


static func from_save_dict(loader: RefCounted, data: Dictionary) -> RefCounted:
	var em: RefCounted = load("res://src/items/equipment_manager.gd").new(loader)
	for slot in ALL_GEAR_SLOTS:
		var raw: Variant = data.get(slot, null)
		em.equipped[slot] = _ItemInstance.from_dict(raw) if raw != null else null
	return em