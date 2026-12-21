extends CharacterBody2D

const _DodgeRoll = preload("res://src/combat/dodge_roll.gd")
const _ProjectileScript = preload("res://src/combat/projectile.gd")
const _HitboxScript = preload("res://src/combat/combat_hitbox.gd")
const _DamageNumber = preload("res://scenes/world/floating_damage_number.gd")
const _DamageEngine = preload("res://src/combat/damage_engine.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _SheetAnim = preload("res://src/art/sprite_sheet_anim.gd")

@export var move_speed: float = 220.0
@export var roll_duration: float = 0.35
@export var roll_speed_mult: float = 2.4
@export var roll_cooldown: float = 0.9

var max_life: float = 100.0
var current_life: float = 100.0
var max_mana: float = 40.0
var current_mana: float = 40.0
var input_enabled: bool = true

var _roll_elapsed: float = 0.0
var _rolling: bool = false
var _roll_dir: Vector2 = Vector2.ZERO
var _roll_cd_left: float = 0.0
var _aim_dir: Vector2 = Vector2.RIGHT
var _anim: AnimatedSprite2D
var _static_sprite: Sprite2D
var _attack_timer: float = 0.0
var _cast_timer: float = 0.0
var _hit_timer: float = 0.0
var _class_visual: String = "warrior"

var _skill_cd: Dictionary = {
	"primary": 0.0,
	"secondary": 0.0,
	"skill_1": 0.0,
	"skill_2": 0.0,
	"ult": 0.0,
}

var _flask_cd: Array[float] = [0.0, 0.0]
var _flask_charges: Array[int] = [3, 3]
var _spawn_safe_until: float = 0.0


func _ready() -> void:
	add_to_group("player")
	current_life = max_life
	current_mana = max_mana
	if not has_node("CollisionShape2D"):
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		shape.shape = circle
		add_child(shape)
	_anim = AnimatedSprite2D.new()
	_anim.z_index = 8
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2(2.78, 2.78)
	add_child(_anim)
	_apply_anim_sheet("warrior")


func apply_class_visual(class_id: String) -> void:
	_class_visual = class_id if not class_id.is_empty() else "warrior"
	_apply_anim_sheet(_class_visual)


func _apply_anim_sheet(class_id: String) -> void:
	if _anim == null:
		return
	if _static_sprite != null:
		_static_sprite.queue_free()
		_static_sprite = null
	var still := _Pixel.texture(_Pixel.player_texture_for_class(class_id))
	var sheet := _Pixel.texture(_Pixel.player_sheet_path(class_id))
	var anim_rows := PackedStringArray(["idle", "walk", "attack", "cast", "hit", "death"])
	var fw := 48
	if sheet != null:
		fw = maxi(48, int(sheet.get_height() / 6))
	var frames := _SheetAnim.grid_sheet(sheet, fw, fw, anim_rows, 8.0)
	if frames != null and frames.has_animation("idle") and frames.get_frame_count("idle") > 0:
		_anim.visible = true
		_anim.sprite_frames = frames
		_anim.play("idle")
	else:
		_anim.visible = false
		_static_sprite = _Pixel.sprite_node(_Pixel.player_texture_for_class(class_id), 2.78)
		_static_sprite.z_index = 8
		add_child(_static_sprite)
	if still == null and sheet == null:
		push_warning("player art missing for %s" % class_id)


func grant_spawn_protection(seconds: float = 18.0) -> void:
	_spawn_safe_until = Time.get_ticks_msec() / 1000.0 + seconds
	current_life = max_life
	current_mana = max_mana


func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled


func _physics_process(delta: float) -> void:
	_tick_cooldowns(delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_cast_timer = maxf(0.0, _cast_timer - delta)
	_hit_timer = maxf(0.0, _hit_timer - delta)
	if GameState.world_frozen:
		return
	if _rolling:
		_process_roll(delta)
		return
	if not input_enabled:
		return
	_aim_dir = MobileInput.get_aim_direction(global_position)
	if _aim_dir.length_squared() < 0.01:
		_aim_dir = Vector2.RIGHT
	var input_dir := MobileInput.get_move_vector()
	velocity = input_dir * move_speed
	move_and_slide()
	ZoneMapRegistry.tick_player_position(global_position)
	if input_dir.length_squared() > 0.01 and TouchWorldNav != null:
		TouchWorldNav.clear_walk_target()
	var vis: CanvasItem = _anim if _anim != null and _anim.visible else _static_sprite
	if vis != null:
		if input_dir.length_squared() > 0.01:
			vis.flip_h = input_dir.x < 0.0
	if _anim != null and _anim.visible:
		_sync_body_anim(input_dir)
	if Input.is_action_just_pressed("dodge") and _roll_cd_left <= 0.0 and input_dir.length_squared() > 0.01:
		_start_roll(input_dir)
	_handle_skills(delta)
	_handle_flasks()


func _tick_cooldowns(delta: float) -> void:
	_roll_cd_left = maxf(0.0, _roll_cd_left - delta)
	for k in _skill_cd.keys():
		_skill_cd[k] = maxf(0.0, float(_skill_cd[k]) - delta)
	for i in 2:
		_flask_cd[i] = maxf(0.0, _flask_cd[i] - delta)


func _start_roll(dir: Vector2) -> void:
	_rolling = true
	_roll_elapsed = 0.0
	_roll_dir = dir.normalized()
	_roll_cd_left = roll_cooldown


func _process_roll(delta: float) -> void:
	_roll_elapsed += delta
	velocity = _roll_dir * move_speed * roll_speed_mult
	move_and_slide()
	ZoneMapRegistry.tick_player_position(global_position)
	if _roll_elapsed >= roll_duration:
		_rolling = false


func is_invulnerable() -> bool:
	return _rolling and _DodgeRoll.is_iframe_active(_roll_elapsed, roll_duration)


func _handle_skills(_delta: float) -> void:
	if Input.is_action_just_pressed("skill_primary"):
		_cast_primary()
	if Input.is_action_just_pressed("skill_secondary"):
		_cast_secondary()
	if Input.is_action_just_pressed("skill_1"):
		_cast_skill("skill_1", 6.0, 0.5)
	if Input.is_action_just_pressed("skill_2"):
		_cast_skill("skill_2", 8.0, 0.8)
	if Input.is_action_just_pressed("skill_ult"):
		_cast_aoe_ult()


func _sync_body_anim(input_dir: Vector2) -> void:
	if _anim == null or not _anim.visible:
		return
	if _hit_timer > 0.0 and _anim.sprite_frames.has_animation("hit"):
		if _anim.animation != "hit":
			_anim.play("hit")
		return
	if _cast_timer > 0.0 and _anim.sprite_frames.has_animation("cast"):
		if _anim.animation != "cast":
			_anim.play("cast")
		return
	if _attack_timer > 0.0:
		if _anim.animation != "attack":
			_anim.play("attack")
	elif input_dir.length_squared() > 0.04:
		if _anim.animation != "walk":
			_anim.play("walk")
	elif _anim.animation != "idle":
		_anim.play("idle")


func _play_cast_anim(duration: float = 0.45) -> void:
	_cast_timer = duration
	if _anim != null and _anim.visible and _anim.sprite_frames.has_animation("cast"):
		_anim.play("cast")


func _play_hit_anim(duration: float = 0.25) -> void:
	_hit_timer = duration
	if _anim != null and _anim.visible and _anim.sprite_frames.has_animation("hit"):
		_anim.play("hit")


func _cast_primary() -> void:
	if float(_skill_cd["primary"]) > 0.0:
		return
	if current_mana < 4.0:
		return
	current_mana -= 4.0
	_skill_cd["primary"] = 0.35
	_attack_timer = 0.35
	_spawn_melee_hitbox(18.0, 14.0, _aim_dir)


func _cast_secondary() -> void:
	if float(_skill_cd["secondary"]) > 0.0:
		return
	if current_mana < 6.0:
		return
	current_mana -= 6.0
	_skill_cd["secondary"] = 0.5
	_play_cast_anim(0.4)
	_spawn_projectile(_aim_dir, 16.0, "physical")


func _cast_skill(key: String, mana_cost: float, cooldown: float) -> void:
	if float(_skill_cd[key]) > 0.0:
		return
	if current_mana < mana_cost:
		return
	current_mana -= mana_cost
	_skill_cd[key] = cooldown
	_play_cast_anim(0.5)
	var elem := "cold" if key == "skill_1" else "fire" if key == "skill_2" else "lightning"
	_spawn_projectile(_aim_dir, 22.0, elem)


func _cast_aoe_ult() -> void:
	if float(_skill_cd["ult"]) > 0.0:
		return
	if current_mana < 15.0:
		return
	current_mana -= 15.0
	_skill_cd["ult"] = 8.0
	_play_cast_anim(0.65)
	_spawn_melee_hitbox(64.0, 28.0, _aim_dir, true)


func _spawn_projectile(dir: Vector2, dmg: float, element: String = "physical") -> void:
	var proj: Area2D = _ProjectileScript.new()
	proj.direction = dir
	proj.base_damage = dmg
	proj.element = element
	proj.global_position = global_position + dir * 20.0
	get_tree().current_scene.add_child(proj)


func _spawn_melee_hitbox(range_px: float, dmg: float, dir: Vector2, aoe: bool = false) -> void:
	var hb: Area2D = _HitboxScript.new()
	hb.base_damage = dmg
	hb.global_position = global_position + dir * (range_px * 0.5)
	hb.scale = Vector2.ONE if not aoe else Vector2(2.0, 2.0)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = range_px * 0.5
	col.shape = shape
	hb.add_child(col)
	get_tree().current_scene.add_child(hb)


func _handle_flasks() -> void:
	if Input.is_action_just_pressed("flask_1"):
		_use_flask(0)
	if Input.is_action_just_pressed("flask_2"):
		_use_flask(1)


func _use_flask(idx: int) -> void:
	if _flask_cd[idx] > 0.0 or _flask_charges[idx] <= 0:
		return
	_flask_charges[idx] -= 1
	_flask_cd[idx] = 1.5
	var heal := max_life * 0.4
	current_life = minf(max_life, current_life + heal)
	current_mana = minf(max_mana, current_mana + max_mana * 0.25)


func refill_flask_on_kill() -> void:
	for i in 2:
		_flask_charges[i] = mini(_flask_charges[i] + 1, 5)


func receive_combat_hit(pkt: Dictionary, _from: Vector2) -> float:
	if Time.get_ticks_msec() / 1000.0 < _spawn_safe_until:
		return 0.0
	if is_invulnerable():
		return 0.0
	var raw: float = float(pkt.get("damage", 0.0))
	current_life = maxf(0.0, current_life - raw)
	_spawn_damage_number(self, raw, false)
	_play_hit_anim()
	if current_life <= 0.0:
		die()
	return raw


func receive_skill_hit(ctx: DamageEngine.HitContext) -> float:
	if Time.get_ticks_msec() / 1000.0 < _spawn_safe_until:
		return 0.0
	if is_invulnerable():
		return 0.0
	var result: DamageEngine.HitResult = _DamageEngine.resolve_hit(ctx)
	if result.missed:
		return 0.0
	current_life = maxf(0.0, current_life - result.life_damage)
	_spawn_damage_number(self, result.life_damage, result.crit)
	_play_hit_anim()
	if current_life <= 0.0:
		die()
	return result.life_damage


func die() -> void:
	if _anim != null and _anim.visible and _anim.sprite_frames.has_animation("death"):
		_anim.play("death")
	set_physics_process(false)


func _spawn_damage_number(target: Node2D, amount: float, crit: bool) -> void:
	var dn: Node2D = _DamageNumber.new()
	dn.global_position = target.global_position + Vector2(randf_range(-8, 8), -20)
	dn.setup(amount, crit)
	get_tree().current_scene.add_child(dn)