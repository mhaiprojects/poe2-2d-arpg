extends RefCounted
class_name TestFeatureLoopIter8

const _ArenaCfg = preload("res://src/world/zone_arena_config.gd")
const _TerrainGen = preload("res://src/world/arena_terrain_generator.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _SheetAnim = preload("res://src/art/sprite_sheet_anim.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"arena_larger_than_hd_viewport",
		"touch_world_nav_autoload",
		"touch_move_in_mobile_input",
		"terrain_generator_kinds",
		"terrain_pixel_tiles_exist",
		"player_sprite_frames_not_empty",
		"enemy_sprite_frames_not_empty",
		"loot_texture_by_item_type",
		"portrait_close_relayout",
		"map_textured_terrain_draw",
		"soft_fog_helpers",
		"follow_camera_pan_script",
		"portrait_camera_fill_zoom",
		"web_static_sprite_fallback",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter8 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"arena_larger_than_hd_viewport":
			return (
				_ArenaCfg.DEFAULT_ARENA_SIZE.x > 1280.0
				and _ArenaCfg.DEFAULT_ARENA_SIZE.y > 720.0
			)
		"touch_world_nav_autoload":
			return "TouchWorldNav" in FileAccess.get_file_as_string("res://project.godot")
		"touch_move_in_mobile_input":
			var src := FileAccess.get_file_as_string("res://src/input/mobile_input_manager.gd")
			return "TouchWorldNav" in src and "consume_walk_direction" in src
		"terrain_generator_kinds":
			var data: Dictionary = _TerrainGen.generate(_ArenaCfg.DEFAULT_ARENA_SIZE, 42)
			var cells: PackedInt32Array = data.get("cells", PackedInt32Array())
			var grass := 0
			for v in cells:
				if v == _TerrainGen.Kind.GRASS:
					grass += 1
			return grass > 100
		"terrain_pixel_tiles_exist":
			return (
				_Pixel.texture("tile_grass.png") != null
				and _Pixel.texture("tile_dirt.png") != null
				and _Pixel.texture("tile_water.png") != null
			)
		"player_sprite_frames_not_empty":
			var frames := _SheetAnim.grid_sheet(
				_Pixel.texture("player_warrior_sheet.png"),
				48,
				48,
				PackedStringArray(["idle", "walk", "attack"]),
				8.0
			)
			return frames.get_frame_count("idle") > 0
		"enemy_sprite_frames_not_empty":
			var ef := _SheetAnim.horizontal_strip(_Pixel.texture("enemy_melee_sheet.png"), 40, 40, "move")
			return ef.get_frame_count("move") > 0
		"loot_texture_by_item_type":
			return (
				_Pixel.loot_texture_for_item({ "base_type": "weapon_sword" }) == "loot_weapon.png"
				and _Pixel.loot_texture_for_item({ "rarity": "magic" }) == "loot_ring.png"
			)
		"portrait_close_relayout":
			var overlay := FileAccess.get_file_as_string("res://scenes/ui/zone_map_overlay.gd")
			return "_relayout_close_button" in overlay and "PRESET_BOTTOM_WIDE" in overlay
		"map_textured_terrain_draw":
			var draw := FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
			return "draw_texture_rect" in draw and "_terrain_tex_for_cell" in draw
		"soft_fog_helpers":
			return "_fog_corner_strength" in FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
		"follow_camera_pan_script":
			return FileAccess.file_exists("res://scenes/world/follow_camera_2d.gd")
		"portrait_camera_fill_zoom":
			var arena := FileAccess.get_file_as_string("res://scenes/world/zone_arena.gd")
			return "maxf(zoom_x, zoom_y)" in arena
		"web_static_sprite_fallback":
			var player_src := FileAccess.get_file_as_string("res://scenes/player/player.gd")
			var enemy_src := FileAccess.get_file_as_string("res://scenes/enemies/campaign_enemy.gd")
			return 'OS.has_feature("web")' in player_src and 'OS.has_feature("web")' in enemy_src
	return false