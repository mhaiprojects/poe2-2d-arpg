extends RefCounted
class_name ExpeditionMechanic

enum State { PLACING_CHARGES, DETONATE, REVEAL, COMBAT, DONE }

const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var state: int = State.PLACING_CHARGES
var charges_placed: Array[Vector2i] = []
var charges_max: int = 12
var fuse_timer: float = 0.0
var fuse_duration: float = 3.0
var remnant_mods: Array[Dictionary] = []
var runic_markers: int = 0
var rewards: Dictionary = {}


func _init(p_loader: RefCounted = null) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	var cfg: Dictionary = loader.get_endgame_config("expedition")
	charges_max = int(cfg.get("max_charges", 12))
	fuse_duration = float(cfg.get("fuse_sec", 3.0))
	runic_markers = int(cfg.get("runic_markers_default", 2))
	_seed_remnants()


func place_charge(pos: Vector2i) -> bool:
	if state != State.PLACING_CHARGES:
		return false
	if charges_placed.size() >= charges_max:
		return false
	charges_placed.append(pos)
	if charges_placed.size() >= 3:
		state = State.DETONATE
		fuse_timer = 0.0
	return true


func tick(dt: float) -> void:
	if state == State.DETONATE:
		fuse_timer += dt
		if fuse_timer >= fuse_duration:
			state = State.REVEAL
			_apply_remnant_mods()
			state = State.COMBAT


func complete_combat() -> void:
	state = State.DONE
	rewards["expedition_artifact"] = remnant_mods.size()
	rewards["chaos_orb"] = runic_markers


func _seed_remnants() -> void:
	var pool: Array = loader.get_endgame_config("expedition").get("remnant_mod_pool", [])
	remnant_mods.clear()
	for i in mini(4, pool.size()):
		var stat_id: String = String(pool[i % pool.size()])
		remnant_mods.append({ "stat": stat_id, "value": 10.0 + float(i * 5) })


func _apply_remnant_mods() -> void:
	for mod: Dictionary in remnant_mods:
		if String(mod.get("stat", "")) == "item_rarity_pct":
			rewards["bonus_rarity"] = float(mod.get("value", 0))