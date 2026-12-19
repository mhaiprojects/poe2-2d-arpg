extends Control
class_name ModalStackUi

signal modal_opened(name: String)
signal modal_closed(name: String)

var _open_modal: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible_children_off()


func visible_children_off() -> void:
	for c in get_children():
		if c is Control:
			(c as Control).visible = false


func toggle(modal_name: String) -> void:
	if _open_modal == modal_name:
		close_all()
		return
	close_all()
	var child := get_node_or_null(modal_name)
	if child is Control:
		(child as Control).visible = true
		_open_modal = modal_name
		_freeze_world(true)
		modal_opened.emit(modal_name)


func close_all() -> void:
	if not _open_modal.is_empty():
		modal_closed.emit(_open_modal)
	_open_modal = ""
	visible_children_off()
	_freeze_world(false)


func is_open() -> bool:
	return not _open_modal.is_empty()


func _freeze_world(frozen: bool) -> void:
	GameState.set_world_frozen(frozen)
	var main := get_tree().current_scene
	if main == null:
		return
	var world: Node = main.get_node_or_null("WorldContainer")
	if world != null:
		world.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("set_input_enabled"):
		player.call("set_input_enabled", not frozen)