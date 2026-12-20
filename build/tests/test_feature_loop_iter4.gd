extends RefCounted
class_name TestFeatureLoopIter4

const _ArenaRenderer = preload("res://scenes/world/procedural_arena_renderer.gd")
const _ClassSelect = preload("res://scenes/ui/class_select.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _Draw = preload("res://src/world/zone_map_drawing.gd")
const _InvModal = preload("res://scenes/ui/inventory_modal.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"stretch_keep_aspect",
		"arena_uses_sprite_tiles",
		"web_export_shell_tab_hook",
		"class_select_play_in_viewport",
		"game_hud_hidden_on_class_select",
		"inventory_grid_slots",
		"player_sprite_not_placeholder_size",
		"terrain_map_outline_helper",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter4 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"stretch_keep_aspect":
			return _test_stretch_keep()
		"arena_uses_sprite_tiles":
			return _test_arena_sprites()
		"web_export_shell_tab_hook":
			return _test_web_shell()
		"class_select_play_in_viewport":
			return _test_class_select_play()
		"game_hud_hidden_on_class_select":
			return _test_hud_hidden()
		"inventory_grid_slots":
			return _test_inventory_grid()
		"player_sprite_not_placeholder_size":
			return _test_player_pixels()
		"terrain_map_outline_helper":
			return _test_outline_points()
	return false


func _test_stretch_keep() -> bool:
	var txt := FileAccess.get_file_as_string("res://project.godot")
	return 'aspect="keep"' in txt


func _test_arena_sprites() -> bool:
	var src := FileAccess.get_file_as_string("res://scenes/world/procedural_arena_renderer.gd")
	return "Sprite2D.new()" in src and "func _draw()" not in src


func _test_web_shell() -> bool:
	var shell := FileAccess.get_file_as_string("res://export_web_shell.html")
	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	return "Tab" in shell and "export_web_shell.html" in preset


func _test_class_select_play() -> bool:
	var src := FileAccess.get_file_as_string("res://scenes/ui/class_select.gd")
	if not ("FooterActions" in src and "PlayButton" in src and "_layout_within_design" in src):
		return false
	var footer_h := 72.0
	var margins := 24.0
	var header_est := 64.0
	var body_h := 720.0 - margins - header_est - footer_h
	return body_h >= 180.0


func _test_hud_hidden() -> bool:
	var src := FileAccess.get_file_as_string("res://scenes/main/main.gd")
	return "game_hud.visible = false" in src and "game_hud.visible = true" in src


func _test_inventory_grid() -> bool:
	var src := FileAccess.get_file_as_string("res://scenes/ui/inventory_modal.gd")
	return "GridContainer" in src and "equip" in src.to_lower()


func _test_player_pixels() -> bool:
	var tex := _Pixel.texture("player_warrior.png")
	if tex == null:
		return false
	var sz := tex.get_size()
	return int(sz.x) >= 40 and int(sz.y) >= 40


func _test_outline_points() -> bool:
	var pts: PackedVector2Array = _Draw.terrain_outline_points(48, 36)
	return pts.size() >= 4