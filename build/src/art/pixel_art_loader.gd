extends RefCounted
class_name PixelArtLoader

const BASE := "res://assets/pixel/"

static var _cache: Dictionary = {}


static func texture(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name] as Texture2D
	var path := BASE + name
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_cache[name] = tex
	return tex


static func sprite_node(name: String, scale: float = 2.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture(name)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(scale, scale)
	s.centered = true
	return s


static func player_sheet_path(class_id: String) -> String:
	var cid := class_id if not class_id.is_empty() else "warrior"
	var sheet := "player_%s_sheet.png" % cid
	if texture(sheet) != null:
		return sheet
	return "player_warrior_sheet.png"


static func enemy_sheet_path(tex_stem: String) -> String:
	var sheet := tex_stem.replace(".png", "_sheet.png")
	if texture(sheet) != null:
		return sheet
	return tex_stem


static func loot_texture_for_rarity(rarity: String) -> String:
	match rarity:
		"weapon", "normal":
			return "loot_weapon.png"
		"magic":
			return "loot_ring.png"
		"rare":
			return "loot_armor.png"
		"unique":
			return "loot_flask.png"
		_:
			return "loot_drop.png"


static func loot_texture_for_item(item: Dictionary) -> String:
	var slot := String(item.get("base_type", item.get("item_class", ""))).to_lower()
	if slot.contains("weapon") or slot.contains("sword") or slot.contains("axe"):
		return "loot_weapon.png"
	if slot.contains("ring") or slot.contains("amulet"):
		return "loot_ring.png"
	if slot.contains("armour") or slot.contains("armor") or slot.contains("body"):
		return "loot_armor.png"
	if slot.contains("flask") or slot.contains("charm"):
		return "loot_flask.png"
	return loot_texture_for_rarity(String(item.get("rarity", "normal")))


static func floor_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_floor_desert.png"
		"vaal_ruins", "vaal_streets":
			return "tile_floor_vaal.png"
		_:
			return "tile_floor_ogham.png"


static func player_texture_for_class(class_id: String) -> String:
	var cid := class_id if not class_id.is_empty() else "warrior"
	var path := "player_%s.png" % cid
	if texture(path) != null:
		return path
	return "player_warrior.png"


static func portrait_texture_for_class(class_id: String) -> String:
	var cid := class_id if not class_id.is_empty() else "warrior"
	var path := "portrait_%s.png" % cid
	if texture(path) != null:
		return path
	return player_texture_for_class(cid)


static func all_required_assets() -> Array[String]:
	return [
		"player_warrior.png",
		"player_druid.png",
		"portrait_warrior.png",
		"portrait_druid.png",
		"map_player_pin.png",
		"enemy_melee.png",
		"enemy_ranged.png",
		"enemy_boss.png",
		"tile_floor_ogham.png",
		"loot_drop.png",
		"poi_waypoint.png",
		"ui_panel_corner.png",
	]