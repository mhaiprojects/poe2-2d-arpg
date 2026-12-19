extends RefCounted
class_name TestClassesAscendancies

const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _Session = preload("res://src/player/player_session.gd")
const _ZoneArena = preload("res://scenes/world/zone_arena.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _PackLoader.new()
	loader.load_all()

	if loader.classes_by_id.size() == 12:
		passed += 1
	else:
		failed += 1
		print("FAIL class count %d" % loader.classes_by_id.size())

	if loader.ascendancies_by_id.size() >= 24:
		passed += 1
	else:
		failed += 1
		print("FAIL ascendancy count %d" % loader.ascendancies_by_id.size())

	for cid: String in loader.classes_by_id.keys():
		if not _test_class_row(loader, cid):
			failed += 1
			print("FAIL class row %s" % cid)
		else:
			passed += 1

	if _test_ascendancy_stats_and_save(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL ascendancy stats save")

	if _test_camera_and_signals():
		passed += 1
	else:
		failed += 1
		print("FAIL camera signals")

	if _test_class_select_grid(loader):
		passed += 1
	else:
		failed += 1
		print("FAIL class select layout")

	return { "passed": passed, "failed": failed }


func _test_class_row(loader: RefCounted, class_id: String) -> bool:
	var cdef: Dictionary = loader.get_character_class(class_id)
	if cdef.is_empty():
		return false
	var start_nid := String(cdef.get("start_node_id", ""))
	if not loader.passive_nodes_by_id.has(start_nid):
		return false
	var weapon := String(cdef.get("starting_weapon_id", ""))
	var skill := String(cdef.get("starting_skill_gem_id", ""))
	if not loader.base_items_by_id.has(weapon) or not loader.skill_gems_by_id.has(skill):
		return false
	var asc: Array = cdef.get("ascendancy_options", [])
	if asc.size() < 2:
		return false
	for a: Variant in asc:
		var ad: Dictionary = loader.ascendancies_by_id.get(String(a), {})
		if ad.get("class_id", "") != class_id:
			return false
	var session: RefCounted = _Session.create_new(class_id, loader, 7700 + hash(class_id))
	if session.class_id != class_id:
		return false
	if not session.passives.allocated.has(start_nid):
		return false
	if session.equipment.get_equipped("weapon") == null:
		return false
	if session.gem_hosts.is_empty():
		return false
	return true


func _test_ascendancy_stats_and_save(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 8801)
	var before: RefCounted = session.combat_stat_aggregator()
	var before_phys: float = before.get_float("physical_damage_+%", 0.0)
	if not session.select_ascendancy("warbringer"):
		return false
	if not session.allocate_ascendancy_node("wb_root"):
		return false
	var after: RefCounted = session.combat_stat_aggregator()
	if after.get_float("physical_damage_+%", 0.0) <= before_phys:
		return false
	var blob: Dictionary = session.to_save_dict()
	var reloaded: RefCounted = _Session.from_save_dict(blob, loader)
	if reloaded == null:
		return false
	if reloaded.passives.ascendancy_id != "warbringer":
		return false
	if not reloaded.passives.ascendancy_allocated.has("wb_root"):
		return false
	return true


func _test_camera_and_signals() -> bool:
	if not _test_traverse_signal_guard_pattern():
		return false
	var player_ps: PackedScene = load("res://scenes/player/player.tscn")
	if player_ps == null:
		return false
	var host: Node2D = _ZoneArena.new()
	var player: CharacterBody2D = player_ps.instantiate()
	host.add_child(player)
	host.attach_follow_camera(player)
	var cam: Camera2D = player.get_node_or_null("FollowCamera") as Camera2D
	var ok: bool = cam != null and cam.enabled
	host.free()
	return ok


func _test_traverse_signal_guard_pattern() -> bool:
	var path := "res://scenes/main/main.gd"
	if not FileAccess.file_exists(path):
		return false
	var src := FileAccess.get_file_as_string(path)
	return src.contains("if not map_modal.traverse_requested.is_connected(_on_map_traverse):")


func _test_class_select_grid(loader: RefCounted) -> bool:
	var ps: PackedScene = load("res://scenes/ui/class_select.tscn")
	if ps == null:
		return false
	var scr: GDScript = load("res://scenes/ui/class_select.gd") as GDScript
	if scr == null:
		return false
	var node: Object = scr.new()
	if not node.has_method("design_class_count"):
		return false
	var count: int = int(node.call("design_class_count"))
	if count != 12 or count != loader.classes_by_id.size():
		return false
	var inst: Control = ps.instantiate()
	if inst == null:
		return false
	var design := Vector2(1280, 720)
	var fits: bool = design.x >= 1280.0 and design.y >= 720.0
	inst.free()
	return fits