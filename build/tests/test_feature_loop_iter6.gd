extends RefCounted
class_name TestFeatureLoopIter6

const _Grid = preload("res://src/world/zone_exploration_grid.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _SheetAnim = preload("res://src/art/sprite_sheet_anim.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"player_anim_sheet_assets",
		"enemy_distinct_sheets",
		"loot_item_shapes",
		"floor_not_checker_desert",
		"map_spawn_only_seed",
		"map_legend_entries",
		"mobile_map_btn_normalized_probe",
		"touch_hud_hides_on_overlay_flag",
		"capture_no_poe2_cmd",
		"capture_real_map_tab",
		"viewport_web_expand",
		"sprite_sheet_anim_api",
		"zone_map_layer_above_touch",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter6 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"player_anim_sheet_assets":
			return (
				_Pixel.texture("player_druid_sheet.png") != null
				and _Pixel.texture("player_warrior_sheet.png") != null
			)
		"enemy_distinct_sheets":
			return (
				_Pixel.texture("enemy_caster.png") != null
				and _Pixel.texture("enemy_beast_sheet.png") != null
			)
		"loot_item_shapes":
			return _Pixel.texture("loot_weapon.png") != null and _Pixel.texture("loot_ring.png") != null
		"floor_not_checker_desert":
			return "brick" in FileAccess.get_file_as_string("res://tools/generate_pixel_art.py")
		"map_spawn_only_seed":
			var grid: RefCounted = _Grid.new()
			grid.call("seed_spawn_only", 1)
			var hits := 0
			for row in _Grid.ROWS:
				for col in _Grid.COLS:
					if grid.call("is_explored", col, row):
						hits += 1
			return hits >= 20 and hits < 80
		"map_legend_entries":
			var src := FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
			return "fog" in src.to_lower() and "Map legend" in src
		"mobile_map_btn_normalized_probe":
			var main := FileAccess.get_file_as_string("res://scenes/main/main.gd")
			return '"cx"' in main and "viewport_w" in main
		"touch_hud_hides_on_overlay_flag":
			var mob := FileAccess.get_file_as_string("res://scenes/ui/mobile_touch_hud.gd")
			var inp := FileAccess.get_file_as_string("res://src/input/mobile_input_manager.gd")
			return "overlay_open" in inp and "_root.visible = not open" in mob
		"capture_no_poe2_cmd":
			var cap := FileAccess.get_file_as_string("res://../scripts/capture_screens.mjs")
			return "__POE2_CMD" not in cap
		"capture_real_map_tab":
			var cap2 := FileAccess.get_file_as_string("res://../scripts/capture_screens.mjs")
			return "keyboard.press('Tab')" in cap2 or 'keyboard.press("Tab")' in cap2
		"viewport_web_expand":
			return "CONTENT_SCALE_ASPECT_EXPAND" in FileAccess.get_file_as_string("res://src/ui/viewport_layout.gd") and "OS.has_feature(\"web\")" in FileAccess.get_file_as_string("res://src/ui/viewport_layout.gd")
		"sprite_sheet_anim_api":
			var frames := _SheetAnim.grid_sheet(_Pixel.texture("player_druid_sheet.png"), 48, 48, PackedStringArray(["idle", "walk", "attack"]), 8.0)
			return frames != null and frames.has_animation("walk")
		"zone_map_layer_above_touch":
			return "ZoneMapLayer" in FileAccess.get_file_as_string("res://scenes/main/main.gd")
	return false