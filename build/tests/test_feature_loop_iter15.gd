extends RefCounted
class_name TestFeatureLoopIter15

const _Pixel = preload("res://src/art/pixel_art_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"projectile_pixel_assets",
		"telegraph_variety_assets",
		"ailment_overlay_assets",
		"projectile_visual_script",
		"telegraph_kind_api",
		"damage_number_bitmap_font",
		"enemy_ailment_overlay_hook",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter15 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"projectile_pixel_assets":
			return (
				_Pixel.texture("proj_fire.png") != null
				and _Pixel.texture("proj_cold.png") != null
				and _Pixel.texture("proj_physical.png") != null
			)
		"telegraph_variety_assets":
			return (
				_Pixel.texture("effect_telegraph_cone.png") != null
				and _Pixel.texture("effect_telegraph_beam.png") != null
			)
		"ailment_overlay_assets":
			return (
				_Pixel.texture("fx_ailment_ignite.png") != null
				and _Pixel.texture("fx_ailment_chill.png") != null
			)
		"projectile_visual_script":
			var src := FileAccess.get_file_as_string("res://src/combat/projectile.gd")
			return "projectile_texture_for_element" in src and "_visual" in src
		"telegraph_kind_api":
			var src := FileAccess.get_file_as_string("res://scenes/world/telegraph_aoe.gd")
			return "telegraph_texture_for_kind" in src and "_kind" in src
		"damage_number_bitmap_font":
			var src := FileAccess.get_file_as_string("res://scenes/world/floating_damage_number.gd")
			return "ui_bitmap_font.png" in src and "draw_texture_rect_region" in src
		"enemy_ailment_overlay_hook":
			var src := FileAccess.get_file_as_string("res://scenes/enemies/campaign_enemy.gd")
			return "_apply_ailment_visual" in src and "ailment_overlay_texture" in src
	return false