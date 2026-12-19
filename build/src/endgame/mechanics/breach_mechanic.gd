extends RefCounted
class_name BreachMechanic

enum State { DORMANT, EXPANDING, COLLAPSING, CLOSED }

const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var state: int = State.DORMANT
var timer_elapsed: float = 0.0
var timer_max: float = 45.0
var kill_bonus_sec: float = 0.8
var kill_bonus_cap: float = 20.0
var kill_bonus_used: float = 0.0
var ring_radius: float = 80.0
var ring_speed: float = 120.0
var kills_inside: int = 0
var drops: Dictionary = {}


func _init(p_loader: RefCounted = null) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	var cfg: Dictionary = loader.get_endgame_config("breach")
	timer_max = float(cfg.get("timer_max_sec", 45.0))
	kill_bonus_sec = float(cfg.get("kill_time_bonus_sec", 0.8))
	kill_bonus_cap = float(cfg.get("kill_time_bonus_cap_sec", 20.0))
	ring_speed = float(cfg.get("ring_expand_speed", 120.0))
	ring_radius = float(cfg.get("ring_start_radius", 80.0))


func touch_hand() -> void:
	if state == State.DORMANT:
		state = State.EXPANDING
		timer_elapsed = 0.0


func tick(dt: float) -> void:
	if state != State.EXPANDING:
		return
	timer_elapsed += dt
	ring_radius += ring_speed * dt
	var effective_max: float = timer_max + minf(kill_bonus_used, kill_bonus_cap)
	if timer_elapsed >= effective_max:
		state = State.COLLAPSING
		_close_and_drop(effective_max)


func on_kill_inside_ring() -> void:
	if state != State.EXPANDING:
		return
	kills_inside += 1
	if kill_bonus_used < kill_bonus_cap:
		var add: float = minf(kill_bonus_sec, kill_bonus_cap - kill_bonus_used)
		kill_bonus_used += add


func _close_and_drop(effective_max: float) -> void:
	state = State.CLOSED
	var cfg: Dictionary = loader.get_endgame_config("breach")
	var threshold_pct: float = float(cfg.get("splinter_roll_threshold_pct", 60))
	var used_pct: float = (timer_elapsed / effective_max) * 100.0 if effective_max > 0 else 0.0
	drops.clear()
	if used_pct >= threshold_pct:
		var spl: Dictionary = cfg.get("drops", {}).get("breach_splinter", { "min": 1, "max": 5 })
		drops["breach_splinter"] = int(spl.get("min", 1))
	if used_pct >= 95.0:
		drops["breach_ring"] = 1