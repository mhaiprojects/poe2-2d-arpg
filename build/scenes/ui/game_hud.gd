extends Control

const _HudOrb = preload("res://src/ui/hud_resource_orb.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")

@onready var life_label: Label = $Margin/VBox/LifeRow/LifeLabel
@onready var mana_label: Label = $Margin/VBox/ManaRow/ManaLabel
@onready var xp_bar: ProgressBar = $Margin/VBox/XpBar
@onready var zone_label: Label = $Margin/VBox/ZoneLabel
@onready var quest_label: Label = $Margin/VBox/QuestLabel
@onready var skill_cd_label: Label = $Margin/VBox/SkillCdLabel
@onready var ascend_btn: Button = $Margin/VBox/AscendRow/AscendBtn
@onready var weapon_swap_btn: Button = $Margin/VBox/AscendRow/WeaponSwapBtn
@onready var trials_btn: Button = $Margin/VBox/AscendRow/TrialsBtn
@onready var mute_btn: Button = $Margin/VBox/AscendRow/MuteBtn

var _session: RefCounted
var _life_orb: HudResourceOrb
var _mana_orb: HudResourceOrb
var _skill_gem_icons: Array[TextureRect] = []
const _SKILL_BINDINGS: Array[String] = ["heavy_strike", "split_arrow", "spark", "ground_slam", "frost_bolt"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud_chrome()
	_apply_viewport_hud_scale()
	get_tree().root.size_changed.connect(_apply_viewport_hud_scale)
	if ascend_btn != null:
		ascend_btn.pressed.connect(_on_ascend_pressed)
	if weapon_swap_btn != null:
		weapon_swap_btn.pressed.connect(_on_weapon_swap_pressed)
	if trials_btn != null:
		trials_btn.pressed.connect(_on_trials_pressed)
	if mute_btn != null:
		mute_btn.pressed.connect(_on_mute_pressed)


func bind_session(session: RefCounted) -> void:
	_session = session
	if session != null and session.campaign != null:
		set_meta("campaign", session.campaign)


func bind_campaign(cm: Object) -> void:
	set_meta("campaign", cm)


func _apply_viewport_hud_scale() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 8.0:
		return
	var portrait := vp.y > vp.x
	var top_pad := 12.0
	if MobileInput.is_touch_ui_active():
		top_pad = 52.0 if portrait else 44.0
	elif portrait:
		top_pad = 20.0
	var margin := get_node_or_null("Margin") as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_top", int(top_pad))
	var base_font := 14 if portrait else 12
	if zone_label != null:
		zone_label.add_theme_font_size_override("font_size", base_font)
	if quest_label != null:
		quest_label.add_theme_font_size_override("font_size", maxi(base_font - 1, 10))
	if skill_cd_label != null:
		var show_help := not MobileInput.is_touch_ui_active() and not portrait
		skill_cd_label.visible = show_help
		if show_help:
			skill_cd_label.add_theme_font_size_override("font_size", 10)


func _build_hud_chrome() -> void:
	if life_label != null and life_label.get_parent() != null:
		(life_label.get_parent() as CanvasItem).visible = false
	if mana_label != null and mana_label.get_parent() != null:
		(mana_label.get_parent() as CanvasItem).visible = false
	var bottom := HBoxContainer.new()
	bottom.name = "BottomChrome"
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -104
	bottom.add_theme_constant_override("separation", 14)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_life_orb = _HudOrb.new()
	_life_orb.orb_kind = "life"
	bottom.add_child(_life_orb)
	_mana_orb = _HudOrb.new()
	_mana_orb.orb_kind = "mana"
	bottom.add_child(_mana_orb)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(spacer)
	var skill_bar := HBoxContainer.new()
	skill_bar.name = "SkillGemBar"
	skill_bar.add_theme_constant_override("separation", 6)
	skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(skill_bar)
	var slot_tex := _Pixel.texture("ui_skill_slot.png")
	for i in _SKILL_BINDINGS.size():
		var wrap := PanelContainer.new()
		wrap.custom_minimum_size = Vector2(44, 44)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if slot_tex != null:
			var frame := TextureRect.new()
			frame.texture = slot_tex
			frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			frame.set_anchors_preset(Control.PRESET_FULL_RECT)
			frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			frame.stretch_mode = TextureRect.STRETCH_SCALE
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wrap.add_child(frame)
		var gem := TextureRect.new()
		gem.name = "GemIcon"
		gem.custom_minimum_size = Vector2(32, 32)
		gem.texture = _Pixel.texture(_Pixel.gem_texture_for_id(_SKILL_BINDINGS[i]))
		gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(gem)
		skill_bar.add_child(wrap)
		_skill_gem_icons.append(gem)


func _on_ascend_pressed() -> void:
	var main := get_tree().get_first_node_in_group("main_scene")
	if main != null and main.has_method("_toggle_ascendancy_modal"):
		main.call("_toggle_ascendancy_modal")


func _on_weapon_swap_pressed() -> void:
	if _session != null and _session.has_method("swap_weapon_sets"):
		_session.call("swap_weapon_sets")
	_update_weapon_set_label()
	var audio := get_node_or_null("/root/AudioDirector")
	if audio != null and audio.has_method("play_weapon_swap"):
		audio.call("play_weapon_swap")


func _on_trials_pressed() -> void:
	var main := get_tree().get_first_node_in_group("main_scene")
	if main != null and main.has_method("_toggle_trials_modal"):
		main.call("_toggle_trials_modal")


func _on_mute_pressed() -> void:
	var audio := get_node_or_null("/root/AudioDirector")
	if audio == null or not audio.has_method("toggle_muted"):
		return
	var muted: bool = audio.call("toggle_muted")
	if _session != null:
		_session.audio_muted = muted
	if mute_btn != null:
		mute_btn.text = "Unmute" if muted else "Mute"


func _update_weapon_set_label() -> void:
	if weapon_swap_btn == null or _session == null:
		return
	var set_num: int = int(_session.equipment.active_weapon_set)
	weapon_swap_btn.text = "Set %s" % ("I" if set_num == 1 else "II")


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		if _life_orb != null:
			_life_orb.set_pool(float(player.current_life), float(player.max_life))
		if _mana_orb != null:
			_mana_orb.set_pool(float(player.current_mana), float(player.max_mana))
	var cm: Object = null
	if has_meta("campaign"):
		cm = get_meta("campaign")
	if cm != null:
		zone_label.text = "Zone: %s" % String(cm.current_zone_id)
		quest_label.text = "Act %d | Lv %d" % [int(cm.current_act), int(cm.progression.level)]
		var need: int = int(cm.progression.xp_to_next_level())
		if need > 0:
			xp_bar.max_value = need
			xp_bar.value = int(cm.progression.xp)
	_update_skill_cooldowns(player)


func _update_skill_cooldowns(player: Node) -> void:
	if player == null:
		return
	skill_cd_label.text = "Skills: LMB RMB Q E R | X swap | Flasks 1 2 | Map [Tab]"
	_update_weapon_set_label()