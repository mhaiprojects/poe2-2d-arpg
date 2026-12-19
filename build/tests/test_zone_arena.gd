extends RefCounted
class_name TestZoneArena

const _BiomePalettes = preload("res://src/world/biome_palettes.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0

	for biome in ["ogham_dark_gothic", "vastiri_desert", "vaal_jungle_ruins"]:
		var pal: Dictionary = _BiomePalettes.get_palette(biome)
		if pal.has("ground") and pal.has("prop"):
			passed += 1
		else:
			failed += 1
			print("FAIL palette %s" % biome)

	var scene: PackedScene = load("res://scenes/world/zone_arena.tscn")
	if scene != null:
		passed += 1
	else:
		failed += 1
		print("FAIL zone_arena scene load")

	return { "passed": passed, "failed": failed }