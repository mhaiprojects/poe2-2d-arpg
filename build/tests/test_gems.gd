extends RefCounted
class_name TestGems

const PACK = preload("res://src/data/data_pack_loader.gd")
const GEM = preload("res://src/gems/gem_host.gd")
const SPIRIT = preload("res://src/gems/spirit_manager.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var data: RefCounted = PACK.new()
	data.load_all()
	GEM.register_support_defs(data.support_gems_by_id)

	for test_name: String in [
		"duplicate_category",
		"jeweller_lesser",
		"spirit_duplicate_rank",
		"mana_cost_mult",
		"attack_speed_support",
	]:
		var ok := false
		match test_name:
			"duplicate_category":
				ok = _test_duplicate_category(data)
			"jeweller_lesser":
				ok = _test_jeweller_lesser()
			"spirit_duplicate_rank":
				ok = _test_spirit_duplicate(data)
			"mana_cost_mult":
				ok = _test_mana_cost(data)
			"attack_speed_support":
				ok = _test_attack_speed(data)
			_:
				ok = false
		if ok:
			passed += 1
		else:
			failed += 1
			print("FAIL gems %s" % test_name)
	return { "passed": passed, "failed": failed }


func _test_duplicate_category(data) -> bool:
	var host := GEM.new("heavy_strike")
	var fire: Dictionary = data.support_gems_by_id["added_fire_damage_support"]
	var dup: Dictionary = fire.duplicate(true)
	dup["id"] = "added_fire_damage_support_2"
	if host.link_support(fire) != true:
		return false
	return host.can_link_support(dup) == "duplicate_category"


func _test_jeweller_lesser() -> bool:
	var host := GEM.new("heavy_strike")
	host.set_sockets_from_jeweller("lesser")
	return host.socket_count == 3


func _test_spirit_duplicate(data) -> bool:
	var spirit := SPIRIT.new()
	spirit.set_max(30)
	var host1 := GEM.new("heavy_strike", spirit)
	var host2 := GEM.new("spark", spirit)
	var blade: Dictionary = data.support_gems_by_id["persistent_blade_spirit"]
	if not host1.link_support(blade):
		return false
	return host2.can_link_support(blade) == "spirit_overflow_or_duplicate_rank"


func _test_mana_cost(data) -> bool:
	var host := GEM.new("heavy_strike")
	host.link_support(data.support_gems_by_id["added_fire_damage_support"])
	var skill: Dictionary = data.skill_gems_by_id["heavy_strike"]
	var cost := host.computed_mana_cost(skill)
	return absf(cost - 8.8) < 0.01


func _test_attack_speed(data) -> bool:
	var host := GEM.new("heavy_strike")
	host.link_support(data.support_gems_by_id["faster_attacks_support"])
	var skill: Dictionary = data.skill_gems_by_id["heavy_strike"]
	var mult := host.computed_attack_speed_mult(skill)
	return absf(mult - 1.2) < 0.01