extends Control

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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
		life_label.text = "Life %d/%d" % [int(player.current_life), int(player.max_life)]
		mana_label.text = "Mana %d/%d" % [int(player.current_mana), int(player.max_mana)]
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