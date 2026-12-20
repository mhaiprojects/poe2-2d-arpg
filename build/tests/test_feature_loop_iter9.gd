extends RefCounted
class_name TestFeatureLoopIter9


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"web_portrait_design_size_layout",
		"web_animated_player_sheet_path",
		"web_animated_enemy_sheet_path",
		"screen_probe_viewport_fields",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter9 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"web_portrait_design_size_layout":
			var src := FileAccess.get_file_as_string("res://src/ui/viewport_layout.gd")
			return (
				"PORTRAIT_WEB_DESIGN" in src
				and "content_scale_size = PORTRAIT_WEB_DESIGN" in src
				and "OS.has_feature(\"web\") and portrait" in src
			)
		"web_animated_player_sheet_path":
			var player_src := FileAccess.get_file_as_string("res://scenes/player/player.gd")
			return (
				"_SheetAnim.grid_sheet" in player_src
				and 'if OS.has_feature("web") and still != null' not in player_src
			)
		"web_animated_enemy_sheet_path":
			var enemy_src := FileAccess.get_file_as_string("res://scenes/enemies/campaign_enemy.gd")
			return (
				"_SheetAnim.horizontal_strip" in enemy_src
				and 'if OS.has_feature("web") and still_tex != null' not in enemy_src
			)
		"screen_probe_viewport_fields":
			var main_src := FileAccess.get_file_as_string("res://scenes/main/main.gd")
			return "viewport_w" in main_src and "viewport_h" in main_src
	return false