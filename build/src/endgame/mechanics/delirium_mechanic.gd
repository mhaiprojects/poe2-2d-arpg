extends RefCounted
class_name DeliriumMechanic

enum State { MIRROR_IDLE, FOG_ACTIVE, ENDED }

const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var state: int = State.MIRROR_IDLE
var depth: int = 0
var depth_timer: float = 0.0
var depth_interval: float = 8.0
var max_depth: int = 10
var reward_tiles: int = 0
var fog_radius: float = 100.0
var drops: Dictionary = {}


func _init(p_loader: RefCounted = null) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	var cfg: Dictionary = loader.get_endgame_config("delirium")
	depth_interval = float(cfg.get("depth_interval_sec", 8.0))
	max_depth = int(cfg.get("max_depth", 10))


func cross_mirror() -> void:
	if state == State.MIRROR_IDLE:
		state = State.FOG_ACTIVE
		depth = 0
		depth_timer = 0.0
		fog_radius = 100.0


func tick(dt: float) -> void:
	if state != State.FOG_ACTIVE:
		return
	depth_timer += dt
	fog_radius += 40.0 * dt
	while depth_timer >= depth_interval and depth < max_depth:
		depth_timer -= depth_interval
		depth += 1
		var every: int = int(loader.get_endgame_config("delirium").get("reward_tile_every_depth", 3))
		if depth > 0 and depth % every == 0:
			reward_tiles += 1
	if depth >= max_depth:
		_finalize()


func monster_damage_scale() -> float:
	var k: float = float(loader.get_endgame_config("delirium").get("monster_scale_per_depth", 0.12))
	return 1.0 + float(depth) * k


func monster_damage_reduction_pct() -> float:
	var per: float = float(loader.get_endgame_config("delirium").get("damage_reduction_per_depth_pct", 4.0))
	return float(depth) * per


func _finalize() -> void:
	state = State.ENDED
	var cfg: Dictionary = loader.get_endgame_config("delirium")
	var emo: Dictionary = cfg.get("drops", {}).get("distilled_emotion", { "min": 0, "max": 2 })
	var sim: Dictionary = cfg.get("drops", {}).get("simulacrum_splinter", { "min": 0, "max": 3 })
	drops["distilled_emotion"] = int(emo.get("max", 1)) if reward_tiles > 0 else int(emo.get("min", 0))
	drops["simulacrum_splinter"] = mini(reward_tiles + 1, int(sim.get("max", 3)))