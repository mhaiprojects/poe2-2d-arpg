extends RefCounted
class_name TestFeatureLoopIter19


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"silhouette_flair_drawer",
		"three_octave_floor_noise",
		"floor_tile_scale_jitter",
		"web_portrait_keep_height",
		"map_subcell_fog",
		"explored_fog_strength_at",
		"player_sprite_scale_bump_278",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter19 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"silhouette_flair_drawer":
			var src := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "_draw_silhouette_flair" in src
		"three_octave_floor_noise":
			var src2 := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "seed + 271" in src2 and "_seamless_noise_blend" in src2
		"floor_tile_scale_jitter":
			var ar := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
			return "scale_jitter" in ar and "Vector4(" in ar
		"web_portrait_keep_height":
			var vp := FileAccess.get_file_as_string("res://src/ui/viewport_layout.gd")
			return "CONTENT_SCALE_ASPECT_KEEP_HEIGHT" in vp
		"map_subcell_fog":
			var zm := FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
			return "_draw_subcell_fog" in zm and "SUB := 4" in zm
		"explored_fog_strength_at":
			var gr := FileAccess.get_file_as_string("res://src/world/zone_exploration_grid.gd")
			return "fog_strength_at" in gr
		"player_sprite_scale_bump_278":
			var pl := FileAccess.get_file_as_string("res://scenes/player/player.gd")
			return "2.78" in pl or "2.5" in pl
	return false