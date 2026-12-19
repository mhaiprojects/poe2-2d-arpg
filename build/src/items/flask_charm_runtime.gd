extends RefCounted
class_name FlaskCharmRuntime

const _DataPackLoader = preload("res://src/data/data_pack_loader.gd")
const _CombatBus = preload("res://src/autoload/combat_bus.gd")

signal flask_used(slot: int, flask_type: String)
signal charm_used(slot: int, charm_id: String)

var _loader: RefCounted
var _combat_bus: Node

## slot -> { def_id, charges, flask_type }
var flasks: Array[Dictionary] = [{}, {}]
## slot -> { def_id, charges, trigger }
var charms: Array[Dictionary] = [{}, {}]

var charm_cooldown_remaining: float = 0.0
const CHARM_COOLDOWN_SEC := 2.0


func _init(loader: RefCounted = null, combat_bus: Node = null) -> void:
	_loader = loader if loader != null else _DataPackLoader.new()
	if not _loader.loaded:
		_loader.load_all()
	_combat_bus = combat_bus


func bind_combat_bus(bus: Node) -> void:
	if _combat_bus != null and _combat_bus.enemy_killed.is_connected(_on_enemy_killed):
		_combat_bus.enemy_killed.disconnect(_on_enemy_killed)
	_combat_bus = bus
	if _combat_bus != null:
		_combat_bus.enemy_killed.connect(_on_enemy_killed)


func equip_flask(slot: int, def_id: String) -> void:
	if slot < 0 or slot >= flasks.size():
		return
	var def: Dictionary = _loader.flask_defs_by_id.get(def_id, {})
	if def.is_empty():
		return
	flasks[slot] = {
		"def_id": def_id,
		"flask_type": String(def.get("flask_type", "life")),
		"charges": int(def.get("max_charges", 0)),
		"max_charges": int(def.get("max_charges", 0)),
		"charges_per_use": int(def.get("charges_per_use", 10)),
		"recovery_percent": float(def.get("recovery_percent", 0)),
		"instant": bool(def.get("instant", true)),
	}


func equip_charm(slot: int, def_id: String) -> void:
	if slot < 0 or slot >= charms.size():
		return
	var def: Dictionary = _loader.charm_defs_by_id.get(def_id, {})
	if def.is_empty():
		return
	charms[slot] = {
		"def_id": def_id,
		"trigger": String(def.get("trigger", "")),
		"charges": int(def.get("max_charges", 0)),
		"max_charges": int(def.get("max_charges", 0)),
		"charges_per_use": int(def.get("charges_per_use", 5)),
		"effect": def.get("effect", {}).duplicate(true),
	}


func _on_enemy_killed(_enemy_id: StringName, _position: Vector2) -> void:
	refill_on_kill(1)


func refill_on_kill(amount: int) -> void:
	for i in flasks.size():
		var f: Dictionary = flasks[i]
		if f.is_empty():
			continue
		var def: Dictionary = _loader.flask_defs_by_id.get(String(f.get("def_id", "")), {})
		var add := int(def.get("charges_on_kill", 1)) * amount
		f["charges"] = mini(int(f.get("charges", 0)) + add, int(f.get("max_charges", 0)))
		flasks[i] = f


func tick(delta: float) -> void:
	if charm_cooldown_remaining > 0.0:
		charm_cooldown_remaining = maxf(0.0, charm_cooldown_remaining - delta)


func use_flask(slot: int, life_pool: Dictionary, mana_pool: Dictionary) -> Dictionary:
	var result := { "ok": false, "life_healed": 0.0, "mana_healed": 0.0 }
	var f: Dictionary = flasks[slot] if slot >= 0 and slot < flasks.size() else {}
	if f.is_empty():
		return result
	var need := int(f.get("charges_per_use", 10))
	if int(f.get("charges", 0)) < need:
		return result
	f["charges"] = int(f["charges"]) - need
	flasks[slot] = f
	var pct := float(f.get("recovery_percent", 0)) / 100.0
	match String(f.get("flask_type", "")):
		"life":
			var heal := float(life_pool.get("max", 0.0)) * pct
			result["life_healed"] = heal
		"mana":
			var restore := float(mana_pool.get("max", 0.0)) * pct
			result["mana_healed"] = restore
		"hybrid":
			result["life_healed"] = float(life_pool.get("max", 0.0)) * pct * 0.5
			result["mana_healed"] = float(mana_pool.get("max", 0.0)) * pct * 0.5
	result["ok"] = true
	flask_used.emit(slot, String(f.get("flask_type", "")))
	return result


func on_player_hit_ailment(ailment_id: String, out_effects: Array[Dictionary]) -> int:
	var event := ""
	match ailment_id:
		"freeze", "chill":
			event = "on_freeze_or_chill"
		"bleed":
			event = "on_bleed"
		"stun":
			event = "on_stun_threshold"
		"ignite", "shock":
			event = "on_elemental_hit"
		_:
			event = "on_elemental_hit" if ailment_id in ["ignite", "shock", "chill"] else ""
	if event.is_empty():
		return 0
	return try_trigger_charms(event, out_effects)


func try_trigger_charms(event: String, out_effects: Array[Dictionary]) -> int:
	if charm_cooldown_remaining > 0.0:
		return 0
	var used := 0
	for i in charms.size():
		var c: Dictionary = charms[i]
		if c.is_empty():
			continue
		if String(c.get("trigger", "")) != event:
			continue
		var need := int(c.get("charges_per_use", 5))
		if int(c.get("charges", 0)) < need:
			continue
		c["charges"] = int(c["charges"]) - need
		charms[i] = c
		var effect: Dictionary = c.get("effect", {})
		out_effects.append(effect.duplicate(true))
		charm_used.emit(i, String(c.get("def_id", "")))
		used += 1
	if used > 0:
		charm_cooldown_remaining = CHARM_COOLDOWN_SEC
	return used