extends RefCounted
class_name ItemInstance

const _DataPackLoader = preload("res://src/data/data_pack_loader.gd")

enum Rarity { NORMAL, MAGIC, RARE, UNIQUE }

const MAX_MAGIC_PREFIX := 1
const MAX_MAGIC_SUFFIX := 1
const MAX_RARE_PREFIX := 3
const MAX_RARE_SUFFIX := 3
const MAX_QUALITY := 20

var instance_id: String = ""
var base_id: String = ""
var ilvl: int = 1
var rarity: int = Rarity.NORMAL
var quality: int = 0
var corrupted: bool = false
var mirrored: bool = false
var identified: bool = true
var mods: Array[Dictionary] = []
var implicits: Array[Dictionary] = []
var unique_id: String = ""
var sockets: Dictionary = { "rune": [] }
var waystone: Dictionary = {}


static func make_uuid() -> String:
	return "%d-%d" % [Time.get_ticks_usec(), randi()]


func display_label() -> String:
	return base_id.replace("_", " ").capitalize()


static func from_dict(data: Dictionary) -> RefCounted:
	var item: RefCounted = load("res://src/items/item_instance.gd").new()
	item.instance_id = String(data.get("instance_id", make_uuid()))
	item.base_id = String(data.get("base_id", ""))
	item.ilvl = int(data.get("ilvl", 1))
	item.rarity = _rarity_from_string(String(data.get("rarity", "normal")))
	item.quality = clampi(int(data.get("quality", 0)), 0, MAX_QUALITY)
	item.corrupted = bool(data.get("corrupted", false))
	item.mirrored = bool(data.get("mirrored", false))
	item.identified = bool(data.get("identified", true))
	item.unique_id = String(data.get("unique_id", ""))
	item.waystone = data.get("waystone", {}).duplicate(true)
	item.implicits.clear()
	for imp: Variant in data.get("implicits", []):
		item.implicits.append((imp as Dictionary).duplicate(true))
	item.mods.clear()
	for mod: Variant in data.get("mods", []):
		item.mods.append((mod as Dictionary).duplicate(true))
	item.sockets = data.get("sockets", { "rune": [] }).duplicate(true)
	return item


func to_dict() -> Dictionary:
	return {
		"instance_id": instance_id,
		"base_id": base_id,
		"ilvl": ilvl,
		"rarity": rarity_string(),
		"quality": quality,
		"corrupted": corrupted,
		"mirrored": mirrored,
		"identified": identified,
		"mods": mods.duplicate(true),
		"implicits": implicits.duplicate(true),
		"sockets": sockets.duplicate(true),
		"unique_id": unique_id,
		"waystone": waystone.duplicate(true),
	}


func rarity_string() -> String:
	match rarity:
		Rarity.MAGIC:
			return "magic"
		Rarity.RARE:
			return "rare"
		Rarity.UNIQUE:
			return "unique"
		_:
			return "normal"


static func _rarity_from_string(s: String) -> int:
	match s:
		"magic":
			return Rarity.MAGIC
		"rare":
			return Rarity.RARE
		"unique":
			return Rarity.UNIQUE
		_:
			return Rarity.NORMAL


func get_base_def(loader: RefCounted) -> Dictionary:
	return loader.get_base_item(base_id)


func item_tags(loader: RefCounted) -> Array:
	var base := get_base_def(loader)
	var tags: Array = base.get("tags", []).duplicate()
	return tags


func _affix_is_prefix(loader: RefCounted, affix_id: String) -> bool:
	for a: Dictionary in loader.affix_prefixes:
		if String(a.get("id", "")) == affix_id:
			return true
	return false


func prefix_count(loader: RefCounted) -> int:
	var n := 0
	for mod: Dictionary in mods:
		if _affix_is_prefix(loader, String(mod.get("affix_id", ""))):
			n += 1
	return n


func suffix_count(loader: RefCounted) -> int:
	var n := 0
	for mod: Dictionary in mods:
		if not _affix_is_prefix(loader, String(mod.get("affix_id", ""))):
			# unique mods use affix_id prefix unique_
			var aid := String(mod.get("affix_id", ""))
			if aid.begins_with("unique_") or rarity == Rarity.UNIQUE:
				continue
			n += 1
	return n


func mod_groups_present(loader: RefCounted) -> Array[String]:
	var groups: Array[String] = []
	for mod: Dictionary in mods:
		var aid := String(mod.get("affix_id", ""))
		if aid.begins_with("unique_"):
			continue
		var adef: Dictionary = loader.get_affix(aid)
		if not adef.is_empty():
			groups.append(String(adef.get("group", aid)))
	return groups


func can_add_prefix(loader: RefCounted) -> bool:
	if rarity == Rarity.UNIQUE or rarity == Rarity.NORMAL:
		return false
	var max_p := MAX_MAGIC_PREFIX if rarity == Rarity.MAGIC else MAX_RARE_PREFIX
	return prefix_count(loader) < max_p


func can_add_suffix(loader: RefCounted) -> bool:
	if rarity == Rarity.UNIQUE or rarity == Rarity.NORMAL:
		return false
	var max_s := MAX_MAGIC_SUFFIX if rarity == Rarity.MAGIC else MAX_RARE_SUFFIX
	return suffix_count(loader) < max_s


func total_mod_count(loader: RefCounted) -> int:
	if rarity == Rarity.UNIQUE:
		return mods.size()
	return prefix_count(loader) + suffix_count(loader)


func meets_requirements(sheet: RefCounted, loader: RefCounted) -> bool:
	var base: Dictionary = get_base_def(loader)
	if sheet.strength < int(base.get("req_strength", 0)):
		return false
	if sheet.dexterity < int(base.get("req_dexterity", 0)):
		return false
	if sheet.intelligence < int(base.get("req_intelligence", 0)):
		return false
	return true


func collect_stats(loader: RefCounted) -> Dictionary:
	var out: Dictionary = {}
	var base: Dictionary = get_base_def(loader)
	var base_stats: Dictionary = base.get("base_stats", {})
	for k: Variant in base_stats:
		var key := String(k)
		var val: Variant = base_stats[k]
		if typeof(val) == TYPE_FLOAT or typeof(val) == TYPE_INT:
			out[key] = float(val)
	for imp: Dictionary in implicits:
		var stat := String(imp.get("stat", ""))
		if stat == "all_attributes":
			out["strength"] = float(out.get("strength", 0.0)) + float(imp["value"])
			out["dexterity"] = float(out.get("dexterity", 0.0)) + float(imp["value"])
			out["intelligence"] = float(out.get("intelligence", 0.0)) + float(imp["value"])
		elif not stat.is_empty():
			out[stat] = float(out.get(stat, 0.0)) + float(imp.get("value", 0))
	for mod: Dictionary in mods:
		var values: Dictionary = mod.get("values", {})
		for stat: Variant in values:
			out[String(stat)] = float(out.get(stat, 0.0)) + float(values[stat])
	var rune_list: Array = sockets.get("rune", [])
	for socketed: Variant in rune_list:
		if socketed == null:
			continue
		var rid := String(socketed)
		var rdef: Dictionary = loader.get_rune(rid)
		if rdef.is_empty():
			rdef = loader.get_soul_core(rid)
		for sd: Variant in rdef.get("stats", []):
			var s: Dictionary = sd
			var stat_id := String(s.get("stat", ""))
			out[stat_id] = float(out.get(stat_id, 0.0)) + float(s.get("value", 0))
	if quality > 0:
		_apply_quality_bonus(out)
	return out


func _apply_quality_bonus(stats: Dictionary) -> void:
	var mult := 1.0 + float(quality) / 100.0
	for key: String in ["armour", "evasion", "physical_damage_min", "physical_damage_max"]:
		if stats.has(key):
			stats[key] = float(stats[key]) * mult


func rune_socket_count() -> int:
	return int(sockets.get("rune", []).size())


func free_rune_sockets() -> int:
	var n := 0
	for s: Variant in sockets.get("rune", []):
		if s == null:
			n += 1
	return n


func socket_rune_or_core(loader: RefCounted, rune_id: String) -> bool:
	if rune_id.is_empty():
		return false
	var rdef: Dictionary = loader.get_rune(rune_id)
	var is_core := rdef.is_empty()
	if is_core:
		rdef = loader.get_soul_core(rune_id)
	if rdef.is_empty():
		return false
	var rune_arr: Array = sockets.get("rune", [])
	for i in rune_arr.size():
		if rune_arr[i] == null:
			rune_arr[i] = rune_id
			sockets["rune"] = rune_arr
			return true
	return false