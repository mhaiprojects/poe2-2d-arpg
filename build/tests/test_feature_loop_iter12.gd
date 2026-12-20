extends RefCounted
class_name TestFeatureLoopIter12

const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _TerrainGen = preload("res://src/world/arena_terrain_generator.gd")
const _Autotile = preload("res://src/world/arena_terrain_autotile.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"campaign_boss_sprites",
		"player_sheet_has_cast_row",
		"terrain_tile_px_64",
		"organic_floor_blend_group",
		"boss_texture_resolver",
		"player_cast_anim_loop_flag",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter12 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"campaign_boss_sprites":
			return (
				_Pixel.texture("enemy_boss_geonor.png") != null
				and _Pixel.texture("enemy_boss_jamanra.png") != null
				and _Pixel.texture("enemy_boss_doryani.png") != null
				and _Pixel.texture("enemy_boss_geonor.png").get_width() >= 96
			)
		"player_sheet_has_cast_row":
			var t := _Pixel.texture("player_warrior_sheet.png")
			return t != null and t.get_height() >= t.get_width() / 4.0 * 6.0 - 1.0
		"terrain_tile_px_64":
			return int(_TerrainGen.TILE_PX) == 64 and _Autotile.tile_px() == 64
		"organic_floor_blend_group":
			var g_path := _Autotile.blend_group(_TerrainGen.Kind.PATH)
			var g_grass := _Autotile.blend_group(_TerrainGen.Kind.GRASS)
			var g_dirt := _Autotile.blend_group(_TerrainGen.Kind.DIRT)
			return g_path == g_grass and g_grass == g_dirt
		"boss_texture_resolver":
			return (
				_Pixel.boss_texture_for_archetype("count_geonor") == "enemy_boss_geonor.png"
				and _Pixel.boss_texture_for_archetype("jamanra") == "enemy_boss_jamanra.png"
			)
		"player_cast_anim_loop_flag":
			var src := FileAccess.get_file_as_string("res://src/art/sprite_sheet_anim.gd")
			return '"cast"' in src and '"death"' in src
	return false