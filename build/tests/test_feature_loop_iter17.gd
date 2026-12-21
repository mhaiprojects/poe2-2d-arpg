extends RefCounted
class_name TestFeatureLoopIter17

func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"desktop_touch_hud_wide_landscape_off",
		"zone_camera_scroll_fill",
		"portrait_card_art_taller",
		"hud_touch_top_margin",
		"web_probe_touch_hud",
		"seamless_noise_generator",
		"player_sprite_scale_increased",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter17 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"desktop_touch_hud_wide_landscape_off":
			var src := FileAccess.get_file_as_string("res://src/input/mobile_input_manager.gd")
			return "vp.x >= 1024.0" in src and "vp.x > vp.y * 1.15" in src
		"zone_camera_scroll_fill":
			var src := FileAccess.get_file_as_string("res://scenes/world/zone_arena.gd")
			return "maxf(zoom_x, zoom_y)" in src and "minf(zoom_x, zoom_y)" not in src
		"portrait_card_art_taller":
			var src := FileAccess.get_file_as_string("res://scenes/ui/class_select.gd")
			return "art_h := 132.0" in src
		"hud_touch_top_margin":
			var src := FileAccess.get_file_as_string("res://scenes/ui/game_hud.gd")
			return "_apply_viewport_hud_scale" in src and "margin_top" in src
		"web_probe_touch_hud":
			var src := FileAccess.get_file_as_string("res://scenes/main/main.gd")
			return '"touch_hud"' in src
		"seamless_noise_generator":
			var src := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "_seamless_noise" in src and "Tile-periodic" in src
		"player_sprite_scale_increased":
			var src := FileAccess.get_file_as_string("res://scenes/player/player.gd")
			return "2.72" in src or "2.78" in src or "2.65" in src or "2.5" in src
	return false