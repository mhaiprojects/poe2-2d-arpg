extends RefCounted
class_name TestFeatureLoopIter13

const _Pixel = preload("res://src/art/pixel_art_loader.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for name: String in [
		"currency_icons_exist",
		"ui_orb_assets",
		"gem_icons_exist",
		"inv_icon_resolver",
		"game_hud_orb_chrome",
		"inventory_item_icons",
		"bitmap_font_asset",
	]:
		if _run_check(name):
			passed += 1
		else:
			failed += 1
			print("FAIL iter13 %s" % name)
	return { "passed": passed, "failed": failed }


func _run_check(name: String) -> bool:
	match name:
		"currency_icons_exist":
			return (
				_Pixel.texture("currency_chaos_orb.png") != null
				and _Pixel.texture("currency_orb_of_transmutation.png") != null
				and _Pixel.currency_texture_for_id("chaos_orb") == "currency_chaos_orb.png"
			)
		"ui_orb_assets":
			return (
				_Pixel.texture("ui_orb_life.png") != null
				and _Pixel.texture("ui_skill_slot.png") != null
				and _Pixel.texture("ui_inv_slot.png") != null
			)
		"gem_icons_exist":
			return (
				_Pixel.texture("gem_heavy_strike.png") != null
				and _Pixel.gem_texture_for_id("heavy_strike") == "gem_heavy_strike.png"
			)
		"inv_icon_resolver":
			var path := _Pixel.item_icon_for_base_id("iron_sword")
			return path == "inv_iron_sword.png" and _Pixel.texture(path) != null
		"game_hud_orb_chrome":
			var src := FileAccess.get_file_as_string("res://scenes/ui/game_hud.gd")
			return "HudResourceOrb" in src and "SkillGemBar" in src and "_build_hud_chrome" in src
		"inventory_item_icons":
			var src := FileAccess.get_file_as_string("res://scenes/ui/inventory_modal.gd")
			return "item_icon_for_instance" in src and "ui_inv_slot.png" in src
		"bitmap_font_asset":
			return _Pixel.texture("ui_bitmap_font.png") != null
	return false