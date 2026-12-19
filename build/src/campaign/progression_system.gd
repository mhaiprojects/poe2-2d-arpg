extends RefCounted
class_name ProgressionSystem

const _PackLoader = preload("res://src/data/data_pack_loader.gd")

var level: int = 1
var xp: int = 0
var passive_points: int = 0
var stat_points_granted: int = 0

var _xp_table: Array[int] = []
var _loader: RefCounted


static func from_loader(loader: RefCounted) -> RefCounted:
	var ps: RefCounted = load("res://src/campaign/progression_system.gd").new()
	ps._loader = loader
	for n: int in loader.xp_to_next:
		ps._xp_table.append(n)
	return ps


func max_level() -> int:
	return int(_loader.campaign_acts.get("max_level", 50))


func xp_to_next_level() -> int:
	if level >= max_level():
		return 0
	if level < _xp_table.size():
		return _xp_table[level]
	return 9000


func grant_xp(amount: int) -> Array[String]:
	var events: Array[String] = []
	if amount <= 0 or level >= max_level():
		return events
	xp += amount
	while level < max_level():
		var need := xp_to_next_level()
		if need <= 0 or xp < need:
			break
		xp -= need
		level += 1
		passive_points += 1
		stat_points_granted += 3
		events.append("level_up:%d" % level)
	return events


func kill_xp(monster_level: int, char_level: int) -> int:
	var table: Dictionary = _loader.kill_xp_by_monster_level
	var base := _interp_xp_table(table, monster_level)
	var over := maxi(0, monster_level - char_level)
	return int(floor(float(base) * (1.0 + 0.03 * float(over))))


func _interp_xp_table(table: Dictionary, monster_level: int) -> int:
	if table.has(monster_level):
		return int(table[monster_level])
	var keys: Array = table.keys()
	keys.sort()
	var best := 25
	for k: Variant in keys:
		if int(k) <= monster_level:
			best = int(table[k])
	return best


func to_save_dict() -> Dictionary:
	return {
		"level": level,
		"xp": xp,
		"passive_points": passive_points,
		"stat_points_granted": stat_points_granted,
	}


func apply_save_dict(data: Dictionary) -> void:
	level = int(data.get("level", level))
	xp = int(data.get("xp", xp))
	passive_points = int(data.get("passive_points", passive_points))
	stat_points_granted = int(data.get("stat_points_granted", stat_points_granted))