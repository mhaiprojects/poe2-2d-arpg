extends RefCounted
class_name TestFeatureLoopIter20


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"humanoid_frame_80",
		"illustration_detail_drawer",
		"macro_floor_tile_generator",
		"macro_floor_underlay_renderer",
		"floor_tile_overlap_scale",
		"floor_macro_biome_loader",
		"player_sprite_scale_250",
		"capture_panel_resilient",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter20 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"humanoid_frame_80":
			var src := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "HUMANOID_FRAME = 80" in src
		"illustration_detail_drawer":
			var src2 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "_draw_illustration_detail" in src2
		"macro_floor_tile_generator":
			var src3 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "macro_floor_tile" in src3 and "MACRO_TILE_SZ = 128" in src3
		"macro_floor_underlay_renderer":
			var ar := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "_build_macro_floor_underlay" in ar and "FLOOR_MACRO_PX := 128" in ar
		"floor_tile_overlap_scale":
			var ar2 := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "FLOOR_TILE_OVERLAP := 1.08" in ar2 and "pos_jx" in ar2
		"floor_macro_biome_loader":
			var px := FileAccess.get_file_as_string("res://src/art/pixel_art_loader.gd")
			return "floor_macro_for_biome" in px
		"player_sprite_scale_250":
			var pl := FileAccess.get_file_as_string("res://scenes/player/player.gd")
			return "2.5" in pl
		"capture_panel_resilient":
			var build_dir := ProjectSettings.globalize_path("res://")
			var cap := FileAccess.get_file_as_string(build_dir.path_join("../scripts/capture_screens.mjs"))
			return (
				"panel flow partial" in cap
				and "__POE2_SCREEN" in cap
				and "domcontentloaded" in cap
			)
	return false