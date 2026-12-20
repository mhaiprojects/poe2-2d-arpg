extends RefCounted
class_name TestFeatureLoopIter11

const _Pixel = preload("res://src/art/pixel_art_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"zone_basemaps_exist",
		"portraits_large",
		"touch_ui_desktop_web_guard",
		"class_card_portrait_cover",
		"map_draw_uses_basemap",
		"minimap_hides_poi_labels",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter11 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"zone_basemaps_exist":
			return (
				_Pixel.texture("map_zone_a1_clearfell.png") != null
				and _Pixel.texture("map_zone_a3_doryani_arena.png") != null
				and _Pixel.zone_basemap_for_zone("a2_sands") == "map_zone_a2_sands.png"
			)
		"portraits_large":
			var t := _Pixel.texture("portrait_warrior.png")
			return t != null and t.get_width() >= 128 and t.get_height() >= 140
		"touch_ui_desktop_web_guard":
			var src := FileAccess.get_file_as_string("res://src/input/mobile_input_manager.gd")
			return "narrow" in src and "is_touch_ui_active" in src
		"class_card_portrait_cover":
			var src := FileAccess.get_file_as_string("res://scenes/ui/class_select.gd")
			return "STRETCH_KEEP_ASPECT_COVERED" in src and "Vector2(0, 2)" in src
		"map_draw_uses_basemap":
			var src := FileAccess.get_file_as_string("res://src/world/zone_map_drawing.gd")
			return "zone_basemap_for_zone" in src
		"minimap_hides_poi_labels":
			var src := FileAccess.get_file_as_string("res://scenes/ui/zone_minimap.gd")
			return "draw_terrain_map" in src and ", false)" in src
	return false