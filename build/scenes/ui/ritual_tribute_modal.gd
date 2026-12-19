extends Panel
class_name RitualTributeModal

signal reward_chosen(index: int)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func show_shop(tribute: int, rewards: Array) -> void:
	visible = true
	for c in get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	add_child(v)
	var title := Label.new()
	title.text = "Ritual Tribute Shop (%d tribute)" % tribute
	v.add_child(title)
	for i in rewards.size():
		var r: Dictionary = rewards[i]
		var btn := Button.new()
		btn.text = "Buy cost %d" % int(r.get("cost", 0))
		btn.pressed.connect(_pick.bind(i))
		v.add_child(btn)


func _pick(index: int) -> void:
	reward_chosen.emit(index)
	visible = false