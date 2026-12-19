extends RefCounted
class_name CombatSimulator

const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _MonsterStats = preload("res://src/enemies/monster_stats.gd")


class SimUnit:
	var id: String = ""
	var archetype_id: String = ""
	var max_life: float = 0.0
	var life: float = 0.0
	var is_boss: bool = false
	var phases: Array = []
	var current_phase: int = 0
	var rarity: String = "normal"
	var xp_value: int = 0
	var dead: bool = false


static func spawn_pack(loader: RefCounted, table_id: String, area_level: int, rng_seed: int = 42) -> Array:
	var entries: Array = loader.get_spawn_table(table_id)
	if entries.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var total_w := 0
	for e: Variant in entries:
		total_w += int((e as Dictionary).get("weight", 1))
	var roll := rng.randi_range(0, maxi(0, total_w - 1))
	var chosen: Dictionary = entries[0]
	var acc := 0
	for e: Variant in entries:
		var ed: Dictionary = e
		acc += int(ed.get("weight", 1))
		if roll < acc:
			chosen = ed
			break
	var arch_id := String(chosen.get("archetype_id", "melee_brute"))
	var def: Dictionary = loader.get_monster(arch_id)
	var pack_min := int(chosen.get("pack_size_min", 1))
	var pack_max := int(chosen.get("pack_size_max", 1))
	var count := rng.randi_range(pack_min, pack_max)
	var units: Array = []
	for i in count:
		units.append(_make_unit(loader, def, area_level, "%s_%d" % [arch_id, i], arch_id))
	return units


static func _make_unit(loader: RefCounted, def: Dictionary, area_level: int, uid: String, arch_id: String = "") -> SimUnit:
	var u := SimUnit.new()
	u.id = uid
	u.archetype_id = arch_id if not arch_id.is_empty() else String(def.get("id", ""))
	if def.get("is_boss", false):
		u.is_boss = true
		u.max_life = _MonsterStats.life_for(def, area_level, loader)
		u.phases = def.get("phases", [])
		u.xp_value = int(def.get("xp_reward", 0))
	else:
		u.max_life = _MonsterStats.life_for(def, area_level, loader)
		u.rarity = String(def.get("rarity", "normal"))
		u.xp_value = int(loader.kill_xp_by_monster_level.get(area_level, 25))
	u.life = u.max_life
	return u


static func apply_damage(unit: SimUnit, amount: float) -> Dictionary:
	var result := { "killed": false, "phase_changed": false, "phase_index": unit.current_phase }
	if unit.dead:
		return result
	unit.life = maxf(0.0, unit.life - amount)
	if unit.is_boss and unit.phases.size() > 0:
		var pct := (unit.life / unit.max_life) * 100.0
		var new_phase := 0
		for i in unit.phases.size():
			var ph: Dictionary = unit.phases[i]
			if pct <= float(ph.get("life_threshold_pct", 100)):
				new_phase = i
		if new_phase != unit.current_phase:
			unit.current_phase = new_phase
			result["phase_changed"] = true
			result["phase_index"] = new_phase
	if unit.life <= 0.0:
		unit.dead = true
		result["killed"] = true
	return result


static func simulate_boss_kill(loader: RefCounted, boss_id: String, area_level: int) -> Dictionary:
	var def: Dictionary = loader.get_boss(boss_id)
	var unit := _make_unit(loader, def, area_level, boss_id)
	var hits := 0
	var phases_seen: Array[int] = [0]
	while not unit.dead and hits < 500:
		var dmg := unit.max_life * 0.08
		var r := apply_damage(unit, dmg)
		if r.get("phase_changed", false):
			phases_seen.append(int(r.get("phase_index", 0)))
		hits += 1
	return {
		"killed": unit.dead,
		"hits": hits,
		"phases_seen": phases_seen,
		"xp": unit.xp_value,
	}