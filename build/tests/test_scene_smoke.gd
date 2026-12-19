extends RefCounted
class_name TestSceneSmoke

const SCENES: Array[String] = [
	"res://scenes/player/player.tscn",
	"res://scenes/enemies/dummy.tscn",
	"res://scenes/enemies/campaign_enemy.tscn",
	"res://scenes/world/zone_arena.tscn",
	"res://scenes/ui/game_hud.tscn",
	"res://scenes/ui/class_select.tscn",
	"res://scenes/main/main.tscn",
	"res://scenes/ui/atlas_map_device_modal.tscn",
	"res://scenes/ui/ritual_tribute_modal.tscn",
	"res://scenes/ui/endgame_mechanics_hud.tscn",
]


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	for path in SCENES:
		var ps: PackedScene = load(path)
		if ps == null:
			failed += 1
			print("FAIL load %s" % path)
			continue
		var node: Node = ps.instantiate()
		if node == null:
			failed += 1
			print("FAIL instantiate %s" % path)
			continue
		passed += 1
		node.free()
	return { "passed": passed, "failed": failed }