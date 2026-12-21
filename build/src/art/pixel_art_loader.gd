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


static func boss_texture_for_archetype(archetype_id: String) -> String:
	var pinnacle := pinnacle_boss_texture_for_id(archetype_id)
	if pinnacle != "enemy_boss.png":
		return pinnacle
	match archetype_id:
		"count_geonor":
			return "enemy_boss_geonor.png"
		"jamanra":
			return "enemy_boss_jamanra.png"
		"doryani":
			return "enemy_boss_doryani.png"
		_:
			return "enemy_boss.png"


static func pinnacle_boss_texture_for_id(boss_id: String) -> String:
	var tag := ""
	match boss_id:
		"xesht_we_that_are_one":
			tag = "breach"
		"king_in_the_mists":
			tag = "ritual"
		"olroth_origin_of_the_fall":
			tag = "expedition"
		"kosis_omniphobia_simulacrum":
			tag = "delirium"
		"arbiter_of_ash":
			tag = "arbiter"
		_:
			if boss_id.contains("xesht") or boss_id.contains("breach"):
				tag = "breach"
			elif boss_id.contains("mists") or boss_id.contains("ritual"):
				tag = "ritual"
			elif boss_id.contains("olroth") or boss_id.contains("expedition"):
				tag = "expedition"
			elif boss_id.contains("kosis") or boss_id.contains("delirium"):
				tag = "delirium"
			elif boss_id.contains("arbiter"):
				tag = "arbiter"
	if tag.is_empty():
		return "enemy_boss.png"
	var path := "enemy_pinnacle_%s.png" % tag
	if texture(path) != null:
		return path
	return "enemy_boss.png"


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
	var base_id := String(item.get("base_id", ""))
	if not base_id.is_empty():
		var resolved := item_icon_for_base_id(base_id)
		if texture(resolved) != null:
			return resolved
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


static func currency_texture_for_id(currency_id: String) -> String:
	var path := "currency_%s.png" % currency_id
	if texture(path) != null:
		return path
	return "loot_drop.png"


static func gem_texture_for_id(gem_id: String) -> String:
	var path := "gem_%s.png" % gem_id
	if texture(path) != null:
		return path
	return "ui_skill_slot.png"


static func item_icon_for_base_id(base_id: String) -> String:
	if base_id.is_empty():
		return "loot_drop.png"
	var inv := "inv_%s.png" % base_id
	if texture(inv) != null:
		return inv
	var cur := "currency_%s.png" % base_id
	if texture(cur) != null:
		return cur
	return "loot_drop.png"


static func item_icon_for_instance(item: Variant) -> String:
	if item == null:
		return "loot_drop.png"
	if item is Dictionary:
		return loot_texture_for_item(item as Dictionary)
	var base_id := ""
	if "base_id" in item:
		base_id = String(item.base_id)
	elif item.has_method("get"):
		var got: Variant = item.get("base_id")
		if got != null:
			base_id = String(got)
	if not base_id.is_empty():
		return item_icon_for_base_id(base_id)
	return "loot_drop.png"


static func floor_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_floor_desert.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_floor_vaal.png"
		"citadel_ashen":
			return "tile_floor_citadel.png"
		_:
			return "tile_floor_ogham.png"


static func floor_macro_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_floor_desert_macro.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_floor_vaal_macro.png"
		"citadel_ashen":
			return "tile_floor_citadel_macro.png"
		_:
			return "tile_floor_ogham_macro.png"


static func dirt_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_floor_desert.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_floor_vaal.png"
		"citadel_ashen":
			return "tile_floor_citadel.png"
		_:
			return "tile_floor_ogham.png"


static func path_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_path_desert.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_path_vaal.png"
		"citadel_ashen":
			return "tile_path_citadel.png"
		_:
			return "tile_path_ogham.png"


static func water_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_water_desert.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_water_vaal.png"
		"citadel_ashen":
			return "tile_water_citadel.png"
		_:
			return "tile_water_ogham.png"


static func stone_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_stone_floor.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_stone_floor.png"
		_:
			return "tile_stone_floor.png"


static func poi_world_icon_for_type(poi_type: String) -> String:
	var key := "poi_world_%s.png" % poi_type
	if texture(key) != null:
		return key
	if poi_type == "exit":
		var portal := "poi_world_portal.png"
		if texture(portal) != null:
			return portal
	return "poi_%s.png" % poi_type if texture("poi_%s.png" % poi_type) != null else "poi_waypoint.png"


static func prop_pool_for_biome(biome_id: String) -> Array[String]:
	match biome_id:
		"vastiri_desert":
			return [
				"prop_rock.png",
				"prop_cactus_desert.png",
				"prop_bones_desert.png",
				"prop_cart.png",
				"prop_bush.png",
			]
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return [
				"prop_pillar_vaal.png",
				"prop_rock.png",
				"prop_bush.png",
				"prop_tree_ogham.png",
			]
		_:
			return [
				"prop_tree_ogham.png",
				"prop_bush.png",
				"prop_rock.png",
				"prop_cart.png",
			]


static func pick_prop_texture(biome_id: String, rng: RandomNumberGenerator) -> String:
	var pool := prop_pool_for_biome(biome_id)
	var picks: Array[String] = []
	for name in pool:
		if texture(name) != null:
			picks.append(name)
	if picks.is_empty():
		return "prop_rock.png"
	return picks[rng.randi_range(0, picks.size() - 1)]


static func wall_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_wall_desert.png"
		"vaal_jungle_ruins", "vaal_ruins", "vaal_streets":
			return "tile_wall_vaal.png"
		"citadel_ashen":
			return "tile_wall_citadel.png"
		"ogham_dark_gothic":
			return "tile_wall_ogham.png"
		_:
			return "tile_wall.png"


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


static func projectile_texture_for_element(element: String) -> String:
	var key := element.to_lower()
	var path := "proj_%s.png" % key
	if texture(path) != null:
		return path
	return "proj_physical.png"


static func telegraph_texture_for_kind(kind: String) -> String:
	match kind.to_lower():
		"cone":
			return "effect_telegraph_cone.png"
		"beam":
			return "effect_telegraph_beam.png"
		_:
			return "effect_telegraph_ring.png"


static func ailment_overlay_texture(ailment: String) -> String:
	var path := "fx_ailment_%s.png" % ailment.to_lower()
	if texture(path) != null:
		return path
	return ""


static func zone_basemap_for_zone(zone_id: String) -> String:
	var path := "map_zone_%s.png" % zone_id
	if texture(path) != null:
		return path
	return "map_zone_a1_clearfell.png"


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
		"ui_orb_life.png",
		"ui_orb_mana.png",
		"ui_skill_slot.png",
		"currency_chaos_orb.png",
		"gem_heavy_strike.png",
		"ui_bitmap_font.png",
	]