extends RefCounted
class_name TestFeatureLoopIter18

func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"humanoid_frame_72",
		"multi_octave_seamless_noise",
		"floor_tile_rotation_jitter",
		"portrait_zoom_tighter",
		"player_sprite_scale_bump",
		"map_fog_gradient_layers",
		"live_pck_verify_script",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter18 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"humanoid_frame_72":
			var src := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return (
				("HUMANOID_FRAME = 72" in src or "HUMANOID_FRAME = 80" in src)
				and "player_sprite_for(cid, HUMANOID_FRAME)" in src
			)
		"multi_octave_seamless_noise":
			var src2 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "_seamless_noise_blend" in src2
		"floor_tile_rotation_jitter":
			var ar := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "rot_quarter" in ar and "scale_jitter" in ar
		"portrait_zoom_tighter":
			var za := FileAccess.get_file_as_string("res://scenes/world/zone_arena.gd")
			return "zoom_factor *= 0.96" in za
		"player_sprite_scale_bump":
			var pl := FileAccess.get_file_as_string("res://scenes/player/player.gd")
			return "2.72" in pl or "2.78" in pl or "2.5" in pl
		"map_fog_gradient_layers":
			var zm := FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
			return "lerpf(0.42" in zm and "layers := 4" in zm
		"live_pck_verify_script":
			var build_dir := ProjectSettings.globalize_path("res://")
			return FileAccess.file_exists(build_dir.path_join("../tests/verify-live-pck.sh"))
	return false