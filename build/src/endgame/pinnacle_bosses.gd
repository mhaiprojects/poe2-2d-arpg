extends RefCounted
class_name PinnacleBossService

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Factory = preload("res://src/items/item_factory.gd")

var loader: RefCounted
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var defeated: Dictionary = {}
var mechanic_milestones: Dictionary = {}


func _init(p_loader: RefCounted = null, seed: int = 0) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()
	rng.seed = seed


func boss_def(boss_id: String) -> Dictionary:
	return loader.pinnacle_bosses_by_id.get(boss_id, {})


func all_boss_ids() -> Array[String]:
	var out: Array[String] = []
	for bid: Variant in loader.pinnacle_bosses_by_id:
		out.append(String(bid))
	return out


func mark_mechanic_milestone(mechanic_tag: String) -> void:
	if mechanic_tag.is_empty():
		return
	mechanic_milestones[mechanic_tag] = true


func can_challenge(boss_id: String, session: RefCounted) -> bool:
	var def: Dictionary = boss_def(boss_id)
	if def.is_empty():
		return false
	var req := String(def.get("unlock_requirement", ""))
	match req:
		"crisis_fragments_complete":
			if session == null:
				return false
			return session.crisis_fragments.size() >= 3
		_:
			if req.ends_with("_milestone"):
				var tag := req.replace("_milestone", "")
				if mechanic_milestones.has(tag):
					return true
				if session != null and session.atlas_passives != null:
					var ap = session.atlas_passives
					if ap.mechanic_milestones.has(tag):
						return true
			return mechanic_milestones.has(String(def.get("mechanic_tag", "")))
	return true


func on_defeat(boss_id: String, session: RefCounted) -> Dictionary:
	var def: Dictionary = boss_def(boss_id)
	if def.is_empty():
		return { "ok": false, "reason": "unknown_boss" }
	if not can_challenge(boss_id, session):
		return { "ok": false, "reason": "locked" }
	if defeated.has(boss_id):
		return { "ok": false, "reason": "already_cleared" }
	defeated[boss_id] = true
	var points := int(def.get("atlas_boss_passive_points", 2))
	if session != null and session.atlas_passives != null:
		session.atlas_passives.points_available += points
		session.atlas_passives.earn_citadel_clear(boss_id)
	var unique_drop := _roll_unique_from_pool(def, int(def.get("area_level", 80)))
	return {
		"ok": true,
		"boss_id": boss_id,
		"atlas_boss_passive_points": points,
		"unique_drop": unique_drop,
	}


func is_defeated(boss_id: String) -> bool:
	return defeated.has(boss_id)


func defeated_count() -> int:
	return defeated.size()


func to_save_dict() -> Dictionary:
	return {
		"defeated": defeated.duplicate(true),
		"mechanic_milestones": mechanic_milestones.duplicate(true),
	}


static func from_save_dict(loader: RefCounted, blob: Dictionary) -> RefCounted:
	var svc: RefCounted = load("res://src/endgame/pinnacle_bosses.gd").new(loader)
	svc.defeated = blob.get("defeated", {}).duplicate(true)
	svc.mechanic_milestones = blob.get("mechanic_milestones", {}).duplicate(true)
	return svc


func _roll_unique_from_pool(def: Dictionary, ilvl: int) -> RefCounted:
	var pool: Array = def.get("unique_pool", [])
	if pool.is_empty():
		return null
	var uid := String(pool[rng.randi_range(0, pool.size() - 1)])
	return _Factory.from_unique(loader, uid, ilvl)