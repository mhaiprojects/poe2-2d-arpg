extends RefCounted
class_name TestFeatureLoopIter14

const _Pixel = preload("res://src/art/pixel_art_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"biome_prop_assets",
		"poi_world_sprites",
		"prop_pool_biome",
		"poi_world_icon_resolver",
		"zone_transition_fade",
		"arena_poi_world_scale",
		"victory_portal_world_art",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter14 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"biome_prop_assets":
			return (
				_Pixel.texture("prop_tree_ogham.png") != null
				and _Pixel.texture("prop_cactus_desert.png") != null
				and _Pixel.texture("prop_pillar_vaal.png") != null
			)
		"poi_world_sprites":
			return (
				_Pixel.texture("poi_world_waypoint.png") != null
				and _Pixel.texture("poi_world_portal.png") != null
			)
		"prop_pool_biome":
			var desert: Array[String] = _Pixel.prop_pool_for_biome("vastiri_desert")
			return desert.size() >= 4 and "prop_cactus_desert.png" in desert
		"poi_world_icon_resolver":
			return _Pixel.poi_world_icon_for_type("waypoint") == "poi_world_waypoint.png"
		"zone_transition_fade":
			var src := FileAccess.get_file_as_string("res://scenes/main/main.gd")
			return "_setup_zone_transition_fade" in src and "_swap_zone_arena" in src
		"arena_poi_world_scale":
			var src := FileAccess.get_file_as_string("res://scenes/world/zone_arena.gd")
			return "poi_world_icon_for_type" in src and "3.25" in src
		"victory_portal_world_art":
			var src := FileAccess.get_file_as_string("res://scenes/world/victory_portal.gd")
			return "poi_world_portal.png" in src
	return false