extends RefCounted
class_name TestFeatureLoopIter5

const _Grid = preload("res://src/world/zone_exploration_grid.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _Draw = preload("res://src/world/zone_map_drawing.gd")
const _PassiveTree = preload("res://scenes/ui/passive_tree_canvas.gd")
const _GemSockets = preload("res://scenes/ui/gem_socket_canvas.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"capture_script_no_autostart",
		"capture_script_real_click",
		"capture_script_screen_probe",
		"main_web_screen_probe",
		"autostart_url_removed",
		"exploration_organic_seed",
		"map_fog_neighbor_helper",
		"viewport_layout_autoload",
		"mobile_map_button_api",
		"player_body_width_pixels",
		"enemy_not_circle_only",
		"passive_tree_canvas",
		"gem_socket_canvas",
		"inventory_slot_72px",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter5 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"capture_script_no_autostart":
			var src := FileAccess.get_file_as_string("res://../scripts/capture_screens.mjs")
			return "autostart:" not in src and "autostart=" not in src
		"capture_script_real_click":
			var cap := FileAccess.get_file_as_string("res://../scripts/capture_screens.mjs")
			return "mouse.down" in cap and "waitPhase" in cap
		"capture_script_screen_probe":
			var cap2 := FileAccess.get_file_as_string("res://../scripts/capture_screens.mjs")
			return "__POE2_SCREEN" in cap2
		"main_web_screen_probe":
			var main := FileAccess.get_file_as_string("res://scenes/main/main.gd")
			return "_publish_web_probe" in main and "ClassSelectScreen" in main
		"autostart_url_removed":
			return "autostart" not in FileAccess.get_file_as_string("res://scenes/main/main.gd")
		"exploration_organic_seed":
			var grid: RefCounted = _Grid.new()
			grid.call("seed_organic_start", 42)
			var hits := 0
			for row in _Grid.ROWS:
				for col in _Grid.COLS:
					if grid.call("is_explored", col, row):
						hits += 1
			return hits >= 24 and hits < _Grid.COLS * _Grid.ROWS
		"map_fog_neighbor_helper":
			return "_fogged_neighbor" in FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
		"viewport_layout_autoload":
			return "ViewportLayout" in FileAccess.get_file_as_string("res://project.godot")
		"mobile_map_button_api":
			return "map_button_canvas_rect" in FileAccess.get_file_as_string("res://scenes/ui/mobile_touch_hud.gd")
		"player_body_width_pixels":
			var tex := _Pixel.texture("player_druid.png")
			return tex != null and int(tex.get_size().x) >= 40
		"enemy_not_circle_only":
			var gen := FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
			return "enemy_sprite" in gen and "cx - bw" in gen
		"passive_tree_canvas":
			return _PassiveTree != null and "_draw" in FileAccess.get_file_as_string("res://scenes/ui/passive_tree_canvas.gd")
		"gem_socket_canvas":
			return _GemSockets != null and "_draw_socket" in FileAccess.get_file_as_string("res://scenes/ui/gem_socket_canvas.gd")
		"inventory_slot_72px":
			return "72, 72" in FileAccess.get_file_as_string("res://scenes/ui/inventory_modal.gd")
	return false