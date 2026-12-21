extends RefCounted
class_name TestFeatureLoopIter21


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"macro_tile_render_256",
		"macro_feather_alpha",
		"floor_macro_render_px",
		"floor_interior_detail_skip",
		"humanoid_stride_gap",
		"boss_geonor_cape_blade",
		"capture_swr_flags",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter21 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"macro_tile_render_256":
			var src := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "MACRO_TILE_RENDER = 256" in src and "_feather_macro_alpha" in src
		"macro_feather_alpha":
			var src2 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "def _feather_macro_alpha" in src2
		"floor_macro_render_px":
			var ar := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "FLOOR_MACRO_RENDER_PX := 256" in ar and "_build_macro_floor_underlay" in ar
		"floor_interior_detail_skip":
			var ar2 := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "FLOOR_DETAIL_INTERIOR_SKIP" in ar2 and "mask == 0" in ar2
		"humanoid_stride_gap":
			var src3 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "stride gap" in src3
		"boss_geonor_cape_blade":
			var src4 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return 'kind == "geonor"' in src4 and "cape" not in src4 and "bx + 1" in src4
		"capture_swr_flags":
			var build_dir := ProjectSettings.globalize_path("res://")
			var cap := FileAccess.get_file_as_string(build_dir.path_join("../scripts/capture_screens.mjs"))
			return "swiftshader-webgl" in cap and "disable-dev-shm-usage" in cap
	return false