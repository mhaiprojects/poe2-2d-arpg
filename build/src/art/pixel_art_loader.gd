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


static func floor_tile_for_biome(biome_id: String) -> String:
	match biome_id:
		"vastiri_desert":
			return "tile_floor_desert.png"
		"vaal_ruins", "vaal_streets":
			return "tile_floor_vaal.png"
		_:
			return "tile_floor_ogham.png"


static func all_required_assets() -> Array[String]:
	return [
		"player_warrior.png",
		"enemy_melee.png",
		"enemy_ranged.png",
		"enemy_boss.png",
		"tile_floor_ogham.png",
		"loot_drop.png",
		"poi_waypoint.png",
		"ui_panel_corner.png",
	]