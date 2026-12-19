extends RefCounted
class_name AscendancyTrialsService

const _Loader = preload("res://src/data/data_pack_loader.gd")

const TRIAL_SEKHEMAS := "trial_sekhemas"
const TRIAL_CHAOS := "trial_chaos"

var loader: RefCounted
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var active_trial_id: String = ""
var sekhemas_tier: int = 1
var sekhemas_room: int = 0
var sekhemas_rooms_total: int = 0
var honour_max: float = 0.0
var honour_current: float = 0.0
var boons: Array[String] = []
var afflictions: Array[String] = []
var sekhemas_completed_tiers: Dictionary = {}

var chaos_round: int = 0
var chaos_active_modifiers: Array[String] = []
var chaos_cashed_out: bool = false
var chaos_milestones_claimed: Dictionary = {}
var chaos_soul_cores_earned: Array[String] = []
var chaos_pending_choices: Array[String] = []

var trial_stat_modifiers: Dictionary = {}


func _init(p_loader: RefCounted = null, seed: int = 0) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	rng.seed = seed


func trial_def(trial_id: String) -> Dictionary:
	return loader.ascendancy_trials_by_id.get(trial_id, {})


func is_active() -> bool:
	return not active_trial_id.is_empty()


func aggregated_trial_stats() -> Dictionary:
	return trial_stat_modifiers.duplicate(true)


func start_sekhemas(sheet: RefCounted, tier: int = 1) -> Dictionary:
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	if def.is_empty():
		return { "ok": false, "reason": "no_def" }
	var tier_def := _sekhemas_tier_def(def, tier)
	if tier_def.is_empty():
		return { "ok": false, "reason": "bad_tier" }
	active_trial_id = TRIAL_SEKHEMAS
	sekhemas_tier = tier
	sekhemas_room = 0
	sekhemas_rooms_total = int(tier_def.get("rooms", 3))
	boons.clear()
	afflictions.clear()
	_rebuild_trial_stats(def)
	var life_scale := float(def.get("honour_life_scale", 1.0))
	var es_scale := float(def.get("honour_es_scale", 0.5))
	honour_max = sheet.max_life * life_scale + sheet.max_energy_shield * es_scale
	honour_current = honour_max
	return { "ok": true, "honour_max": honour_max, "rooms": sekhemas_rooms_total }


func sekhemas_take_damage(raw_damage: float) -> Dictionary:
	if active_trial_id != TRIAL_SEKHEMAS:
		return { "ok": false }
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	var mult := float(def.get("honour_damage_drain_mult", 1.0))
	honour_current = maxf(0.0, honour_current - raw_damage * mult)
	var failed := honour_current <= 0.0
	if failed:
		_end_trial()
	return { "ok": true, "honour": honour_current, "failed": failed }


func sekhemas_advance_room(reward_choice: String = "") -> Dictionary:
	if active_trial_id != TRIAL_SEKHEMAS:
		return { "ok": false, "reason": "inactive" }
	sekhemas_room += 1
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	var rewards: Dictionary = { "room": sekhemas_room }
	if sekhemas_room >= sekhemas_rooms_total:
		rewards["boss_room"] = true
		return { "ok": true, "rewards": rewards }
	_apply_room_reward(def, reward_choice, rewards)
	return { "ok": true, "rewards": rewards }


func sekhemas_complete_boss(passives: RefCounted) -> Dictionary:
	if active_trial_id != TRIAL_SEKHEMAS:
		return { "ok": false }
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	var tier_def := _sekhemas_tier_def(def, sekhemas_tier)
	var points := int(tier_def.get("ascendancy_points", 2))
	_grant_ascendancy_points(passives, points)
	var key := str(sekhemas_tier)
	sekhemas_completed_tiers[key] = true
	_end_trial()
	return { "ok": true, "ascendancy_points": points, "tier": sekhemas_tier }


func grant_boon(boon_id: String) -> bool:
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	for entry: Variant in def.get("boons", []):
		var b: Dictionary = entry
		if String(b.get("id", "")) == boon_id:
			if not boons.has(boon_id):
				boons.append(boon_id)
			_rebuild_trial_stats(def)
			return true
	return false


func apply_affliction(affliction_id: String) -> bool:
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	for entry: Variant in def.get("afflictions", []):
		var a: Dictionary = entry
		if String(a.get("id", "")) == affliction_id:
			if not afflictions.has(affliction_id):
				afflictions.append(affliction_id)
			_rebuild_trial_stats(def)
			return true
	return false


func start_chaos() -> Dictionary:
	var def: Dictionary = trial_def(TRIAL_CHAOS)
	if def.is_empty():
		return { "ok": false }
	active_trial_id = TRIAL_CHAOS
	chaos_round = 0
	chaos_active_modifiers.clear()
	chaos_cashed_out = false
	chaos_soul_cores_earned.clear()
	trial_stat_modifiers.clear()
	chaos_pending_choices = _roll_modifier_choices(def, 3)
	return { "ok": true, "choices": chaos_pending_choices.duplicate() }


func chaos_pick_modifier(modifier_id: String) -> bool:
	if active_trial_id != TRIAL_CHAOS:
		return false
	if not chaos_pending_choices.has(modifier_id):
		return false
	if not chaos_active_modifiers.has(modifier_id):
		chaos_active_modifiers.append(modifier_id)
	chaos_pending_choices.clear()
	_rebuild_chaos_stats()
	return true


func chaos_complete_round(victory: bool) -> Dictionary:
	if active_trial_id != TRIAL_CHAOS:
		return { "ok": false }
	if not victory:
		_end_trial()
		return { "ok": true, "failed": true }
	chaos_round += 1
	var def: Dictionary = trial_def(TRIAL_CHAOS)
	var milestones: Array = def.get("milestone_rounds", [])
	var reward: Dictionary = { "round": chaos_round }
	if milestones.has(chaos_round) and not chaos_milestones_claimed.has(str(chaos_round)):
		chaos_milestones_claimed[str(chaos_round)] = true
		reward["milestone"] = true
		var core := _pick_soul_core(def)
		if not core.is_empty():
			chaos_soul_cores_earned.append(core)
			reward["soul_core"] = core
	if chaos_round >= int(def.get("max_rounds", 10)):
		reward["trial_complete"] = true
	else:
		chaos_pending_choices = _roll_modifier_choices(def, 3)
		reward["choices"] = chaos_pending_choices.duplicate()
	return { "ok": true, "reward": reward }


func chaos_cash_out(passives: RefCounted) -> Dictionary:
	if active_trial_id != TRIAL_CHAOS or chaos_cashed_out:
		return { "ok": false }
	chaos_cashed_out = true
	var points := _chaos_milestone_points(passives)
	_end_trial()
	return { "ok": true, "ascendancy_points": points, "round": chaos_round }


func chaos_push_forward(passives: RefCounted) -> Dictionary:
	if active_trial_id != TRIAL_CHAOS:
		return { "ok": false }
	if chaos_round <= 0:
		return { "ok": false, "reason": "no_rounds" }
	return chaos_cash_out(passives)


func claim_chaos_milestone_points(passives: RefCounted) -> int:
	return _chaos_milestone_points(passives)


func total_trials_ascendancy_points_earned() -> int:
	var total := 0
	var def: Dictionary = trial_def(TRIAL_SEKHEMAS)
	for key: Variant in sekhemas_completed_tiers:
		var t := int(key)
		var tier_def := _sekhemas_tier_def(def, t)
		total += int(tier_def.get("ascendancy_points", 2))
	for _k: Variant in chaos_milestones_claimed:
		total += int(trial_def(TRIAL_CHAOS).get("ascendancy_points_per_milestone", 2))
	return total


func abandon_trial() -> void:
	_end_trial()


func to_save_dict() -> Dictionary:
	return {
		"sekhemas_completed_tiers": sekhemas_completed_tiers.duplicate(true),
		"chaos_milestones_claimed": chaos_milestones_claimed.duplicate(true),
		"chaos_soul_cores_earned": chaos_soul_cores_earned.duplicate(),
		"active_trial_id": active_trial_id,
		"sekhemas_tier": sekhemas_tier,
		"sekhemas_room": sekhemas_room,
		"honour_current": honour_current,
		"honour_max": honour_max,
		"boons": boons.duplicate(),
		"afflictions": afflictions.duplicate(),
		"chaos_round": chaos_round,
		"chaos_active_modifiers": chaos_active_modifiers.duplicate(),
		"chaos_cashed_out": chaos_cashed_out,
	}


static func from_save_dict(loader: RefCounted, blob: Dictionary) -> RefCounted:
	var svc: RefCounted = load("res://src/endgame/ascendancy_trials.gd").new(loader)
	svc.sekhemas_completed_tiers = blob.get("sekhemas_completed_tiers", {}).duplicate(true)
	svc.chaos_milestones_claimed = blob.get("chaos_milestones_claimed", {}).duplicate(true)
	svc.chaos_soul_cores_earned.clear()
	for c: Variant in blob.get("chaos_soul_cores_earned", []):
		svc.chaos_soul_cores_earned.append(String(c))
	svc.active_trial_id = String(blob.get("active_trial_id", ""))
	svc.sekhemas_tier = int(blob.get("sekhemas_tier", 1))
	svc.sekhemas_room = int(blob.get("sekhemas_room", 0))
	svc.honour_current = float(blob.get("honour_current", 0.0))
	svc.honour_max = float(blob.get("honour_max", 0.0))
	svc.boons.clear()
	for b: Variant in blob.get("boons", []):
		svc.boons.append(String(b))
	svc.afflictions.clear()
	for a: Variant in blob.get("afflictions", []):
		svc.afflictions.append(String(a))
	svc.chaos_round = int(blob.get("chaos_round", 0))
	svc.chaos_active_modifiers.clear()
	for m: Variant in blob.get("chaos_active_modifiers", []):
		svc.chaos_active_modifiers.append(String(m))
	svc.chaos_cashed_out = bool(blob.get("chaos_cashed_out", false))
	if svc.is_active():
		if svc.active_trial_id == TRIAL_SEKHEMAS:
			svc._rebuild_trial_stats(svc.trial_def(TRIAL_SEKHEMAS))
		else:
			svc._rebuild_chaos_stats()
	return svc


func _sekhemas_tier_def(def: Dictionary, tier: int) -> Dictionary:
	for entry: Variant in def.get("tiers", []):
		var t: Dictionary = entry
		if int(t.get("tier", 0)) == tier:
			return t
	return {}


func _grant_ascendancy_points(passives: RefCounted, amount: int) -> void:
	if passives == null:
		return
	passives.ascendancy_points_available = mini(8, passives.ascendancy_points_available + amount)


func _end_trial() -> void:
	active_trial_id = ""
	trial_stat_modifiers.clear()
	chaos_pending_choices.clear()


func _apply_room_reward(def: Dictionary, choice: String, rewards: Dictionary) -> void:
	for entry: Variant in def.get("room_rewards", []):
		var r: Dictionary = entry
		match String(r.get("type", "")):
			"boon_choice":
				if not choice.is_empty():
					grant_boon(choice)
					rewards["boon"] = choice
			"affliction_random":
				var afflict_list: Array = def.get("afflictions", [])
				if not afflict_list.is_empty():
					var pick: Dictionary = afflict_list[rng.randi_range(0, afflict_list.size() - 1)]
					var aid := String(pick.get("id", ""))
					apply_affliction(aid)
					rewards["affliction"] = aid
			"currency":
				rewards["currency"] = {
					"id": String(r.get("currency_id", "")),
					"amount": int(r.get("amount", 1)),
				}


func _rebuild_trial_stats(def: Dictionary) -> void:
	trial_stat_modifiers.clear()
	for bid: String in boons:
		_merge_entries(trial_stat_modifiers, _find_boon_stats(def, bid))
	for aid: String in afflictions:
		_merge_entries(trial_stat_modifiers, _find_affliction_stats(def, aid))


func _rebuild_chaos_stats() -> void:
	trial_stat_modifiers.clear()
	var def: Dictionary = trial_def(TRIAL_CHAOS)
	var escalations := chaos_round
	for mid: String in chaos_active_modifiers:
		for entry: Variant in def.get("modifier_pool", []):
			var m: Dictionary = entry
			if String(m.get("id", "")) != mid:
				continue
			var stats: Array = m.get("penalty_stats", [])
			for i in stats.size():
				var s: Dictionary = stats[i]
				var stat := String(s.get("stat", ""))
				var val := float(s.get("value", 0.0))
				if stat == "damage_taken_+%":
					val *= float(escalations)
				trial_stat_modifiers[stat] = float(trial_stat_modifiers.get(stat, 0.0)) + val


func _find_boon_stats(def: Dictionary, boon_id: String) -> Array:
	for entry: Variant in def.get("boons", []):
		var b: Dictionary = entry
		if String(b.get("id", "")) == boon_id:
			return b.get("stats", [])
	return []


func _find_affliction_stats(def: Dictionary, affliction_id: String) -> Array:
	for entry: Variant in def.get("afflictions", []):
		var a: Dictionary = entry
		if String(a.get("id", "")) == affliction_id:
			return a.get("stats", [])
	return []


func _merge_entries(out: Dictionary, stats: Array) -> void:
	for entry: Variant in stats:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = entry
		var key := String(s.get("stat", ""))
		out[key] = float(out.get(key, 0.0)) + float(s.get("value", 0.0))


func _roll_modifier_choices(def: Dictionary, count: int) -> Array[String]:
	var pool: Array[String] = []
	for entry: Variant in def.get("modifier_pool", []):
		pool.append(String(entry.get("id", "")))
	pool.shuffle()
	var out: Array[String] = []
	for i in mini(count, pool.size()):
		out.append(pool[i])
	return out


func _pick_soul_core(def: Dictionary) -> String:
	var pool: Array = def.get("soul_core_rewards", [])
	if pool.is_empty():
		return ""
	return String(pool[rng.randi_range(0, pool.size() - 1)])


func _chaos_milestone_points(passives: RefCounted) -> int:
	var def: Dictionary = trial_def(TRIAL_CHAOS)
	var per := int(def.get("ascendancy_points_per_milestone", 2))
	var total := 0
	for key: Variant in chaos_milestones_claimed:
		if int(key) <= chaos_round:
			total += per
	if total > 0:
		_grant_ascendancy_points(passives, total)
	return total