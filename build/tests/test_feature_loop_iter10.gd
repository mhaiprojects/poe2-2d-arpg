extends RefCounted
class_name TestFeatureLoopIter10

const _ArenaCfg = preload("res://src/world/zone_arena_config.gd")
const _TerrainGen = preload("res://src/world/arena_terrain_generator.gd")
const _Autotile = preload("res://src/world/arena_terrain_autotile.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"terrain_autotile_atlases_exist",
		"terrain_autotile_neighbor_mask",
		"biome_wall_tiles_exist",
		"zone_arena_size_variants",
		"renderer_uses_autotile",
		"seamless_floor_atlas_dimensions",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter10 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"terrain_autotile_atlases_exist":
			return (
				_Pixel.texture("tile_grass_atlas.png") != null
				and _Pixel.texture("tile_floor_desert_atlas.png") != null
				and _Pixel.texture("tile_path_atlas.png") != null
			)
		"terrain_autotile_neighbor_mask":
			var data: Dictionary = _TerrainGen.generate(_ArenaCfg.DEFAULT_ARENA_SIZE, 7)
			var tw: int = int(data.get("tw", 0))
			var th: int = int(data.get("th", 0))
			var cells: PackedInt32Array = data.get("cells", PackedInt32Array())
			if tw < 4 or cells.is_empty():
				return false
			var cx := tw / 2
			var cy := th / 2
			var mask := _Autotile.neighbor_mask(cells, tw, th, cx, cy, cells[cy * tw + cx])
			return mask >= 0 and mask <= 15
		"biome_wall_tiles_exist":
			return (
				_Pixel.texture("tile_wall_ogham.png") != null
				and _Pixel.texture("tile_wall_desert.png") != null
				and _Pixel.wall_tile_for_biome("vastiri_desert") == "tile_wall_desert.png"
			)
		"zone_arena_size_variants":
			var boss := _ArenaCfg.arena_size_for_zone({ "is_boss_arena": true })
			var large := _ArenaCfg.arena_size_for_zone({ "id": "a2_sands", "area_level": 19 })
			return (
				boss.x < _ArenaCfg.DEFAULT_ARENA_SIZE.x
				and large.x >= _ArenaCfg.DEFAULT_ARENA_SIZE.x
			)
		"renderer_uses_autotile":
			var src := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "_Autotile" in src and "_autotile_texture" in src
		"seamless_floor_atlas_dimensions":
			var t := _Pixel.texture("tile_grass_atlas.png")
			var px := _Autotile.tile_px()
			return t != null and t.get_width() == px * 4 and t.get_height() == px * 4
	return false