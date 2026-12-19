extends RefCounted
class_name RitualMechanic

enum AltarState { INACTIVE, ACTIVE_WAVES, TRIBUTE_PENDING, SPENT }

const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var altar_states: Array[int] = []
var current_wave: int = 0
var waves_total: int = 3
var wave_timer: float = 0.0
var wave_duration: float = 25.0
var tribute: int = 0
var damage_dealt: float = 0.0
var shop_rewards: Array[Dictionary] = []
var deferred_items: Array[Dictionary] = []
var deferred_max: int = 3


func _init(p_loader: RefCounted = null, altar_count: int = 1) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	var cfg: Dictionary = loader.get_endgame_config("ritual")
	waves_total = int(cfg.get("waves_per_altar", 3))
	wave_duration = float(cfg.get("wave_duration_sec", 25.0))
	deferred_max = int(cfg.get("deferred_max", 3))
	for _i in altar_count:
		altar_states.append(AltarState.INACTIVE)


func clear_circle(altar_index: int) -> void:
	if altar_index < 0 or altar_index >= altar_states.size():
		return
	if altar_states[altar_index] == AltarState.INACTIVE:
		altar_states[altar_index] = AltarState.ACTIVE_WAVES
		current_wave = 0
		wave_timer = 0.0


func activate_altar(altar_index: int) -> bool:
	if altar_index < 0 or altar_index >= altar_states.size():
		return false
	if altar_states[altar_index] != AltarState.INACTIVE:
		return false
	clear_circle(altar_index)
	return true


func tick(dt: float) -> void:
	for i in altar_states.size():
		if altar_states[i] != AltarState.ACTIVE_WAVES:
			continue
		wave_timer += dt
		while wave_timer >= wave_duration:
			wave_timer -= wave_duration
			current_wave += 1
			if current_wave >= waves_total:
				altar_states[i] = AltarState.TRIBUTE_PENDING
				_roll_shop(i)
				break


func record_damage(amount: float) -> void:
	damage_dealt += amount
	var cfg: Dictionary = loader.get_endgame_config("ritual")
	var per: int = int(cfg.get("tribute_per_1000_damage", 1))
	tribute += int(amount / 1000.0) * per


func spend_tribute_on_reward(reward_index: int) -> Dictionary:
	var out: Dictionary = { "ok": false, "item": {} }
	if reward_index < 0 or reward_index >= shop_rewards.size():
		return out
	var cost: int = int(shop_rewards[reward_index].get("cost", 100))
	if tribute < cost:
		out["reason"] = "not_enough_tribute"
		return out
	tribute -= cost
	out["ok"] = true
	out["item"] = shop_rewards[reward_index].get("item", {})
	shop_rewards.remove_at(reward_index)
	return out


func defer_reward(reward_index: int) -> bool:
	if deferred_items.size() >= deferred_max:
		return false
	if reward_index < 0 or reward_index >= shop_rewards.size():
		return false
	deferred_items.append(shop_rewards[reward_index].get("item", {}))
	shop_rewards.remove_at(reward_index)
	return true


func _roll_shop(_altar_index: int) -> void:
	shop_rewards.clear()
	for i in 3:
		shop_rewards.append({
			"cost": 50 + i * 25,
			"item": { "type": "currency", "id": "chaos_orb", "qty": 1 + i },
		})