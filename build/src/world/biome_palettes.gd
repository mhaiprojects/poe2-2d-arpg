extends RefCounted
class_name BiomePalettes

const PALETTES: Dictionary = {
	"ogham_dark_gothic": {
		"ground": Color(0.12, 0.1, 0.14),
		"ground_accent": Color(0.22, 0.16, 0.2),
		"prop": Color(0.35, 0.28, 0.32),
		"fog": Color(0.05, 0.04, 0.08, 0.35),
	},
	"vastiri_desert": {
		"ground": Color(0.55, 0.42, 0.28),
		"ground_accent": Color(0.68, 0.52, 0.32),
		"prop": Color(0.45, 0.32, 0.2),
		"fog": Color(0.9, 0.75, 0.45, 0.2),
	},
	"vaal_jungle_ruins": {
		"ground": Color(0.14, 0.22, 0.12),
		"ground_accent": Color(0.2, 0.32, 0.18),
		"prop": Color(0.35, 0.28, 0.15),
		"fog": Color(0.1, 0.25, 0.12, 0.25),
	},
	"citadel_ashen": {
		"ground": Color(0.18, 0.14, 0.12),
		"ground_accent": Color(0.32, 0.2, 0.14),
		"prop": Color(0.42, 0.28, 0.2),
		"fog": Color(0.08, 0.05, 0.04, 0.4),
	},
}


static func get_palette(biome_id: String) -> Dictionary:
	return PALETTES.get(biome_id, PALETTES["ogham_dark_gothic"])