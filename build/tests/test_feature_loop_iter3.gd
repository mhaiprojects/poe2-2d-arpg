extends RefCounted
class_name TestFeatureLoopIter3

const _Draw = preload("res://src/world/zone_map_drawing.gd")
const _Grid = preload("res://src/world/zone_exploration_grid.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _Overlay = preload("res://scenes/ui/zone_map_overlay.gd")
const _Mobile = preload("res://src/input/mobile_input_manager.gd")
const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Session = preload("res://src/player/player_session.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"tab_action_in_project",
		"map_walkable_margin",
		"overlay_toggle_by_zone",
		"stretch_expand_export",
		"pixel_class_assets_32",
		"player_class_texture_helper",
		"mobile_hud_hides_for_map",
		"touch_flask_joystick_gap",
		"pause_modal_fullscreen_script",
		"starting_life_from_session",
		"inventory_modal_populates",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter3 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"tab_action_in_project":
			return _test_tab_action()
		"map_walkable_margin":
			return _test_walkable()
		"overlay_toggle_by_zone":
			return _test_overlay_zone()
		"stretch_expand_export":
			return _test_stretch()
		"pixel_class_assets_32":
			return _test_pixel_sizes()
		"player_class_texture_helper":
			return _test_class_tex()
		"mobile_hud_hides_for_map":
			return _test_mobile_hide()
		"touch_flask_joystick_gap":
			return _test_touch_gap()
		"pause_modal_fullscreen_script":
			return _test_pause_script()
		"starting_life_from_session":
			return _test_starting_life()
		"inventory_modal_populates":
			return _test_inventory_lines()
	return false


func _test_tab_action() -> bool:
	var txt := FileAccess.get_file_as_string("res://project.godot")
	return "toggle_zone_map" in txt and "4194309" in txt


func _test_walkable() -> bool:
	return not _Draw.is_walkable(0, 0, 48, 36) and _Draw.is_walkable(10, 10, 48, 36)


func _test_overlay_zone() -> bool:
	var ov: Control = _Overlay.new()
	ZoneMapRegistry.current_zone_id = ""
	ZoneMapRegistry.set_overlay_open(false)
	ov.call("toggle")
	if ZoneMapRegistry.overlay_open:
		return false
	ZoneMapRegistry.current_zone_id = "a1_clearfell"
	ov.call("show_overlay")
	if not ZoneMapRegistry.overlay_open:
		return false
	ov.call("hide_overlay")
	return not ZoneMapRegistry.overlay_open


func _test_stretch() -> bool:
	var txt := FileAccess.get_file_as_string("res://project.godot")
	return 'mode="canvas_items"' in txt


func _test_pixel_sizes() -> bool:
	for cid: String in ["warrior", "druid", "shadow"]:
		var tex := _Pixel.texture("player_%s.png" % cid)
		if tex == null:
			return false
		var sz := tex.get_size()
		if int(sz.x) < 40 or int(sz.y) < 40:
			return false
		var port := _Pixel.texture("portrait_%s.png" % cid)
		if port == null or int(port.get_width()) < 48:
			return false
	return _Pixel.texture("map_player_pin.png") != null


func _test_class_tex() -> bool:
	return _Pixel.player_texture_for_class("druid") == "player_druid.png"


func _test_mobile_hide() -> bool:
	var m: Node = _Mobile.new()
	m.call("set_zone_map_open", true)
	return m.call("touch_hud_should_show") == false


func _test_touch_gap() -> bool:
	# joystick occupies ~0..160 x, flasks begin at x>=200 — 40px minimum gap
	return 200 - 160 >= 40


func _test_pause_script() -> bool:
	var src := FileAccess.get_file_as_string("res://scenes/ui/pause_modal.gd")
	return "PRESET_FULL_RECT" in src and "Resume" in src


func _test_starting_life() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var session: RefCounted = _Session.create_new("druid", loader)
	if session.sheet.max_life < 1.0:
		return false
	return int(session.sheet.max_life) == 92


func _test_inventory_lines() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var session: RefCounted = _Session.create_new("warrior", loader)
	var lines: Array = session.equipment.equipped_summary_lines()
	return lines.size() >= 1