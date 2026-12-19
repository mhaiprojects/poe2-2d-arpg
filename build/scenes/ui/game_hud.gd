extends Control

@onready var life_label: Label = $Margin/VBox/LifeRow/LifeLabel
@onready var mana_label: Label = $Margin/VBox/ManaRow/ManaLabel
@onready var xp_bar: ProgressBar = $Margin/VBox/XpBar
@onready var zone_label: Label = $Margin/VBox/ZoneLabel
@onready var quest_label: Label = $Margin/VBox/QuestLabel
@onready var skill_cd_label: Label = $Margin/VBox/SkillCdLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind_campaign(cm: Object) -> void:
	set_meta("campaign", cm)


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
	skill_cd_label.text = "Skills: LMB RMB Q E R | Flasks 1 2"