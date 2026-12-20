extends RefCounted
class_name TestFeatureLoopIter16

const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _TerrainGen = preload("res://src/world/arena_terrain_generator.gd")
const _ArenaCfg = preload("res://src/world/zone_arena_config.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"pinnacle_boss_assets",
		"pinnacle_texture_resolver",
		"citadel_floor_tile",
		"biome_path_tiles",
		"terrain_biome_cohesive_ogham",
		"desktop_touch_hud_landscape_guard",
		"endgame_citadel_biome",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter16 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"pinnacle_boss_assets":
			return (
				_Pixel.texture("enemy_pinnacle_breach.png") != null
				and _Pixel.texture("enemy_pinnacle_arbiter.png") != null
				and _Pixel.texture("enemy_pinnacle_arbiter.png").get_width() >= 100
			)
		"pinnacle_texture_resolver":
			return (
				_Pixel.pinnacle_boss_texture_for_id("arbiter_of_ash") == "enemy_pinnacle_arbiter.png"
				and _Pixel.boss_texture_for_archetype("xesht_we_that_are_one")
				== "enemy_pinnacle_breach.png"
			)
		"citadel_floor_tile":
			return (
				_Pixel.texture("tile_floor_citadel.png") != null
				and _Pixel.floor_tile_for_biome("citadel_ashen") == "tile_floor_citadel.png"
			)
		"biome_path_tiles":
			return (
				_Pixel.path_tile_for_biome("ogham_dark_gothic") == "tile_path_ogham.png"
				and _Pixel.water_tile_for_biome("vastiri_desert") == "tile_water_desert.png"
			)
		"terrain_biome_cohesive_ogham":
			var data: Dictionary = _TerrainGen.generate(_ArenaCfg.DEFAULT_ARENA_SIZE, 11, "ogham_dark_gothic")
			var cells: PackedInt32Array = data.get("cells", PackedInt32Array())
			var tw: int = int(data.get("tw", 0))
			var water := 0
			for c: int in cells:
				if c == _TerrainGen.Kind.WATER:
					water += 1
			var grass_tex := _TerrainGen.kind_texture_name(_TerrainGen.Kind.GRASS, "ogham_dark_gothic")
			var dirt_tex := _TerrainGen.kind_texture_name(_TerrainGen.Kind.DIRT, "ogham_dark_gothic")
			return water == 0 and grass_tex == dirt_tex and grass_tex == "tile_floor_ogham.png"
		"desktop_touch_hud_landscape_guard":
			var src := FileAccess.get_file_as_string("res://src/input/mobile_input_manager.gd")
			return "vp.x >= 1180.0" in src and "maxTouchPoints" in src
		"endgame_citadel_biome":
			var src := FileAccess.get_file_as_string("res://scenes/world/zone_arena.gd")
			return "citadel_ashen" in src and "endgame_map" in src
	return false