extends RefCounted
class_name TestFeatureLoopIter2

const _Grid = preload("res://src/world/zone_exploration_grid.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _Mobile = preload("res://src/input/mobile_input_manager.gd")
const _Loader = preload("res://src/data/data_pack_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"pixel_assets_load",
		"exploration_reveal",
		"map_layout_json",
		"poi_spawn_for_zone",
		"mobile_touch_min_size",
		"mobile_portrait_detect",
		"overlay_toggle_flag",
		"nearest_texture_filter_setting",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter2 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"pixel_assets_load":
			return _test_pixel_assets()
		"exploration_reveal":
			return _test_exploration()
		"map_layout_json":
			return _test_layout()
		"poi_spawn_for_zone":
			return _test_pois()
		"mobile_touch_min_size":
			return _test_touch_min()
		"mobile_portrait_detect":
			return _test_portrait()
		"overlay_toggle_flag":
			return _test_overlay()
		"nearest_texture_filter_setting":
			return _test_filter()
	return false


func _test_pixel_assets() -> bool:
	for n: String in _Pixel.all_required_assets():
		if _Pixel.texture(n) == null:
			return false
	return true


func _test_exploration() -> bool:
	var g: RefCounted = _Grid.new()
	var origin := Vector2(-600, -450)
	var size := Vector2(1200, 900)
	if g.call("is_explored", 0, 0):
		return false
	g.call("reveal_at_world", Vector2.ZERO, origin, size, 1)
	var cell: Vector2i = g.call("world_to_cell", Vector2.ZERO, origin, size)
	if not g.call("is_explored", cell.x, cell.y):
		return false
	return true


func _test_layout() -> bool:
	var f := FileAccess.open("res://data/zone_map_layout.json", FileAccess.READ)
	if f == null:
		return false
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		var nodes: Array = data.get("nodes", [])
		return nodes.size() >= 9
	return false


func _test_pois() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var zone: Dictionary = loader.get_zone("a1_clearfell")
	var reg_script: GDScript = load("res://src/world/zone_map_registry.gd") as GDScript
	var reg: Node = reg_script.new()
	reg.layout = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/zone_map_layout.json")
	) as Dictionary
	reg.call("on_zone_entered", "a1_clearfell", zone, loader)
	var pois: Array = reg.call("get_pois", "a1_clearfell")
	return pois.size() >= 3


func _test_touch_min() -> bool:
	var m: Node = _Mobile.new()
	return m.call("scaled_touch_min") >= 44.0


func _test_portrait() -> bool:
	var m: Node = _Mobile.new()
	m.call("force_touch_mode", true)
	return m.call("is_touch_ui_active")


func _test_overlay() -> bool:
	var reg_script: GDScript = load("res://src/world/zone_map_registry.gd") as GDScript
	var reg: Node = reg_script.new()
	reg.overlay_open = false
	var open: bool = reg.call("toggle_overlay")
	if not open:
		return false
	return reg.call("toggle_overlay") == false


func _test_filter() -> bool:
	var txt := FileAccess.get_file_as_string("res://project.godot")
	return "default_texture_filter=0" in txt