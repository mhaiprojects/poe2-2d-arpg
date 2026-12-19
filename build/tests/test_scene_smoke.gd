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

	var gd_files: Array[String] = []
	var tscn_files: Array[String] = []
	_collect_files("res://", gd_files, tscn_files)
	for script_path: String in gd_files:
		var scr: Variant = load(script_path)
		if scr == null:
			failed += 1
			print("FAIL script load %s" % script_path)
			continue
		passed += 1

	for scene_path: String in tscn_files:
		if scene_path in SCENES:
			continue
		var extra: PackedScene = load(scene_path)
		if extra == null:
			failed += 1
			print("FAIL extra scene %s" % scene_path)
			continue
		var inst: Node = extra.instantiate()
		if inst == null:
			failed += 1
			print("FAIL extra instantiate %s" % scene_path)
			continue
		passed += 1
		inst.free()

	return { "passed": passed, "failed": failed }


func _collect_files(dir_path: String, gd_out: Array[String], tscn_out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var full := dir_path.path_join(name)
		if dir.current_is_dir():
			_collect_files(full, gd_out, tscn_out)
		elif name.ends_with(".gd"):
			gd_out.append(full)
		elif name.ends_with(".tscn"):
			tscn_out.append(full)
		name = dir.get_next()
	dir.list_dir_end()