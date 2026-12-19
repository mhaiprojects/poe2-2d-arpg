extends RefCounted
class_name ItemFactory

const _Item = preload("res://src/items/item_instance.gd")


static func from_base(loader: RefCounted, base_id: String, item_level: int) -> RefCounted:
	var item: RefCounted = _Item.new()
	item.instance_id = _Item.make_uuid()
	item.base_id = base_id
	item.ilvl = item_level
	var base_def: Dictionary = loader.get_base_item(base_id)
	for imp: Variant in base_def.get("implicit", []):
		var d: Dictionary = imp
		item.implicits.append({
			"stat": String(d.get("stat", "")),
			"value": float(d.get("value", 0)),
		})
	var cap := int(base_def.get("rune_socket_cap", 0))
	item.sockets = { "rune": [] }
	for _i in range(cap):
		item.sockets["rune"].append(null)
	return item


static func from_unique(loader: RefCounted, unique_id: String, item_level: int) -> RefCounted:
	var udef: Dictionary = loader.get_unique(unique_id)
	var item: RefCounted = from_base(loader, String(udef.get("base_id", "")), item_level)
	item.rarity = _Item.Rarity.UNIQUE
	item.unique_id = unique_id
	item.mods.clear()
	for m: Variant in udef.get("mods", []):
		var md: Dictionary = m
		item.mods.append({
			"affix_id": "unique_%s_%s" % [unique_id, md.get("stat", "")],
			"tier": 1,
			"values": { String(md["stat"]): float(md.get("value", 0)) },
		})
	return item