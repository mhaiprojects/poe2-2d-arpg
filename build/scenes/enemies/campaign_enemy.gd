extends CharacterBody2D

const _MonsterStats = preload("res://src/enemies/monster_stats.gd")
const _DamageNumber = preload("res://scenes/world/floating_damage_number.gd")
const _LootLabel = preload("res://scenes/world/ground_loot_label.gd")
const _Telegraph = preload("res://scenes/world/telegraph_aoe.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _SheetAnim = preload("res://src/art/sprite_sheet_anim.gd")

@export var archetype_id: String = "melee_brute"
@export var area_level: int = 1
@export var aggro_range: float = 280.0

var max_life: float = 100.0
var current_life: float = 100.0
var damage: float = 10.0
var rarity: String = "normal"
var is_boss: bool = false
var _target: Node2D = null
var _attack_cd: float = 0.0
var _phases: Array = []
var _phase_idx: int = 0
var _loader: RefCounted
var _anim: AnimatedSprite2D
var _static_sprite: Sprite2D
var _ailment_overlay: Sprite2D
var _ailment_id: String = ""


func setup_from_def(loader: RefCounted, def: Dictionary, level: int) -> void:
	_loader = loader
	area_level = level
	archetype_id = String(def.get("id", archetype_id))
	rarity = String(def.get("rarity", "normal"))
	is_boss = bool(def.get("is_boss", false))
	max_life = _MonsterStats.life_for(def, level, loader)
	current_life = max_life
	damage = _MonsterStats.damage_for(def, level, loader)
	_phases = def.get("phases", [])
	add_to_group("enemies")
	_apply_sprite()
	queue_redraw()


func _apply_sprite() -> void:
	if _anim != null:
		_anim.queue_free()
		_anim = null
	if _static_sprite != null:
		_static_sprite.queue_free()
		_static_sprite = null
	var tex_name := "enemy_melee.png"
	if is_boss:
		tex_name = _Pixel.boss_texture_for_archetype(archetype_id)
	if _loader != null and not is_boss:
		var def: Dictionary = _loader.get_monster(archetype_id)
		var ai := String(def.get("ai", "melee_chase"))
		if ai == "ranged_kite":
			tex_name = "enemy_ranged.png"
		elif ai == "caster_orbit":
			tex_name = "enemy_caster.png"
		elif archetype_id.contains("beast") or archetype_id.contains("wolf"):
			tex_name = "enemy_beast.png"
	var sheet_tex := _Pixel.texture(_Pixel.enemy_sheet_path(tex_name))
	var still_tex := _Pixel.texture(tex_name)
	var is_unique_boss := (
		is_boss
		and (tex_name.begins_with("enemy_boss_") or tex_name.begins_with("enemy_pinnacle_"))
		and tex_name != "enemy_boss.png"
	)
	var sc := Vector2(2.55, 2.55)
	if is_boss:
		sc = Vector2(2.5 if is_unique_boss else 2.85, 2.5 if is_unique_boss else 2.85)
	var fw := 64
	if tex_name.begins_with("enemy_pinnacle_"):
		fw = 112
	elif is_unique_boss:
		fw = 96
	elif is_boss:
		fw = 56
	var frames := _SheetAnim.horizontal_strip(sheet_tex, fw, fw, "move")
	if frames != null and frames.has_animation("move") and frames.get_frame_count("move") > 0:
		_anim = AnimatedSprite2D.new()
		_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_anim.scale = sc
		_anim.sprite_frames = frames
		_anim.play("move")
		add_child(_anim)
	elif still_tex != null:
		_static_sprite = Sprite2D.new()
		_static_sprite.texture = still_tex
		_static_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_static_sprite.scale = sc
		_static_sprite.centered = true
		add_child(_static_sprite)
	var vis: CanvasItem = _anim if _anim != null else _static_sprite
	if vis != null:
		match rarity:
			"magic":
				vis.modulate = Color(0.75, 0.85, 1.15)
			"rare":
				vis.modulate = Color(1.15, 1.05, 0.65)


func _physics_process(delta: float) -> void:
	if GameState.world_frozen:
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_find_target()
	if _target == null:
		return
	var to_t := _target.global_position - global_position
	if to_t.length() > aggro_range * 1.5:
		_target = null
		return
	var ai := "melee_chase"
	if _loader != null:
		var def: Dictionary = _loader.get_monster(archetype_id)
		ai = String(def.get("ai", ai))
	if ai == "ranged_kite" and to_t.length() < 120.0:
		velocity = -to_t.normalized() * 90.0
	elif ai == "caster_orbit":
		var tangent := Vector2(-to_t.y, to_t.x).normalized()
		velocity = tangent * 70.0 + to_t.normalized() * 30.0
	else:
		velocity = to_t.normalized() * 100.0
	move_and_slide()
	var vis_flip: CanvasItem = _anim if _anim != null else _static_sprite
	if vis_flip != null and velocity.x != 0.0:
		vis_flip.flip_h = velocity.x < 0.0
	if to_t.length() < 40.0 and _attack_cd <= 0.0:
		_attack_cd = 1.0
		if is_boss:
			_boss_attack(to_t)
		elif _target.has_method("receive_combat_hit"):
			_target.call("receive_combat_hit", { "damage": damage, "types": { "physical": 1.0 } }, global_position)


func _find_target() -> void:
	if _target != null and is_instance_valid(_target):
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_target = players[0] as Node2D


func _boss_attack(to_target: Vector2) -> void:
	if _phases.is_empty():
		return
	var ph: Dictionary = _phases[_phase_idx]
	var attacks: Array = ph.get("attacks", [])
	if attacks.is_empty():
		return
	var atk: Dictionary = attacks[0]
	var tele_ms := int(atk.get("telegraph_ms", 800))
	var tele_kind := String(atk.get("telegraph_kind", "ring"))
	var tele: Node2D = _Telegraph.new()
	tele.global_position = global_position + to_target.normalized() * 60.0
	get_tree().current_scene.add_child(tele)
	tele.call("begin", tele_ms / 1000.0, 55.0, _telegraph_strike.bind(atk), tele_kind)


func _telegraph_strike(atk: Dictionary) -> void:
	if _target != null and is_instance_valid(_target) and _target.has_method("receive_combat_hit"):
		var mult := float(atk.get("damage_mult", 1.0))
		_target.call("receive_combat_hit", { "damage": damage * mult, "types": { "physical": 1.0 } }, global_position)


func receive_combat_hit(pkt: Dictionary, _from: Vector2) -> float:
	var raw: float = float(pkt.get("damage", 0.0))
	if rarity == "magic":
		raw *= 0.85
	elif rarity == "rare":
		raw *= 0.7
	current_life = maxf(0.0, current_life - raw)
	_show_damage(raw)
	_apply_ailment_visual(pkt.get("types", {}))
	if is_boss:
		_update_boss_phase()
	if current_life <= 0.0:
		_on_death()
	return raw


func _update_boss_phase() -> void:
	var pct := (current_life / max_life) * 100.0
	for i in _phases.size():
		var ph: Dictionary = _phases[i]
		if pct <= float(ph.get("life_threshold_pct", 100)):
			_phase_idx = i


func _on_death() -> void:
	CombatBus.enemy_killed.emit(StringName(archetype_id), global_position)
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var p = players[0]
		if p.has_method("refill_flask_on_kill"):
			p.call("refill_flask_on_kill")
	_drop_loot()
	queue_free()


func _drop_loot() -> void:
	var loot: Area2D = _LootLabel.new()
	loot.global_position = global_position
	loot.label_text = rarity.substr(0, 1).to_upper() + rarity.substr(1)
	loot.item_data = { "rarity": rarity, "ilvl": area_level }
	get_tree().current_scene.add_child(loot)
	if loot.has_method("refresh_loot_visual"):
		loot.call("refresh_loot_visual")


func _show_damage(amount: float) -> void:
	var dn: Node2D = _DamageNumber.new()
	dn.global_position = global_position + Vector2(0, -16)
	dn.setup(amount, false)
	get_tree().current_scene.add_child(dn)


func _apply_ailment_visual(types: Variant) -> void:
	if not types is Dictionary:
		return
	var t: Dictionary = types
	var ailment := ""
	if float(t.get("fire", 0.0)) > 0.0:
		ailment = "ignite"
	elif float(t.get("cold", 0.0)) > 0.0:
		ailment = "chill"
	elif float(t.get("lightning", 0.0)) > 0.0:
		ailment = "shock"
	elif float(t.get("chaos", 0.0)) > 0.0:
		ailment = "poison"
	if ailment.is_empty():
		return
	_ailment_id = ailment
	var tex_path := _Pixel.ailment_overlay_texture(ailment)
	if tex_path.is_empty():
		return
	if _ailment_overlay == null:
		_ailment_overlay = Sprite2D.new()
		_ailment_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_ailment_overlay.z_index = 12
		_ailment_overlay.scale = Vector2(2.4, 2.4)
		add_child(_ailment_overlay)
	_ailment_overlay.texture = _Pixel.texture(tex_path)
	_ailment_overlay.modulate = Color(1, 1, 1, 0.85)