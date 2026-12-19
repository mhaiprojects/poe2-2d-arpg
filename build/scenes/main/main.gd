extends Node2D

const _CampaignManager = preload("res://src/campaign/campaign_manager.gd")
const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _MapDevice = preload("res://src/endgame/map_device_runtime.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")

@onready var world_container: Node2D = $WorldContainer
@onready var ui_layer: CanvasLayer = $UI
@onready var modal_stack: Control = $UI/ModalStack
@onready var game_hud: Control = $UI/GameHud

var campaign: RefCounted
var _data_loader: RefCounted
var _class_id: String = ""
var map_device: RefCounted
var endgame_unlocked: bool = false
var _current_map_node_id: String = ""


func _ready() -> void:
	_data_loader = _PackLoader.new()
	_data_loader.load_all()
	map_device = _MapDevice.new(_data_loader)
	_wire_map_modal()
	_show_class_select()


func _wire_map_modal() -> void:
	var map_modal := modal_stack.get_node_or_null("MapModal")
	if map_modal != null and map_modal.has_signal("traverse_requested"):
		map_modal.traverse_requested.connect(_on_map_traverse)


func _show_class_select() -> void:
	var scene: PackedScene = load("res://scenes/ui/class_select.tscn")
	var sel: Control = scene.instantiate()
	ui_layer.add_child(sel)
	sel.class_picked.connect(_on_class_picked)
	if sel.has_signal("endgame_sandbox_picked"):
		sel.endgame_sandbox_picked.connect(_on_endgame_sandbox)


func _on_class_picked(class_id: String) -> void:
	_class_id = class_id
	campaign = _CampaignManager.create_new(_data_loader)
	_start_zone("a1_clearfell")
	if game_hud.has_method("bind_campaign"):
		game_hud.call("bind_campaign", campaign)


func _on_endgame_sandbox(class_id: String) -> void:
	_class_id = class_id
	campaign = _CampaignManager.create_new(_data_loader)
	endgame_unlocked = true
	GameState.mode = GameState.GameMode.HUB
	_open_map_device_modal()
	_apply_player_stats()


func _on_endgame_after_act3() -> void:
	endgame_unlocked = true
	GameState.mode = GameState.GameMode.HUB


func _on_map_traverse(node_id: String) -> void:
	_current_map_node_id = node_id
	var enter: Dictionary = map_device.enter_portal()
	if not enter.get("ok", false):
		return
	GameState.mode = GameState.GameMode.MAP_INSTANCE
	var mechanics: Array = map_device.atlas.merged_mechanics_for_node(node_id)
	_start_endgame_map(int(enter.get("area_level", 68)), mechanics)
	if modal_stack.has_method("close_all"):
		modal_stack.call("close_all")


func _start_zone(zone_id: String) -> void:
	for c in world_container.get_children():
		c.queue_free()
	var arena_scene: PackedScene = load("res://scenes/world/zone_arena.tscn")
	var arena: Node2D = arena_scene.instantiate()
	arena.zone_id = zone_id
	world_container.add_child(arena)
	if campaign != null:
		campaign.enter_zone(zone_id)
	if zone_id == "a3_doryani_arena":
		_on_endgame_after_act3()
	_apply_player_stats()


func _start_endgame_map(area_level: int, mechanics: Array) -> void:
	for c in world_container.get_children():
		c.queue_free()
	var arena_scene: PackedScene = load("res://scenes/world/zone_arena.tscn")
	var arena: Node2D = arena_scene.instantiate()
	arena.zone_id = "a3_vaal_streets"
	arena.endgame_map = true
	for m: Variant in mechanics:
		arena.endgame_mechanics.append(String(m))
	world_container.add_child(arena)
	_apply_player_stats()
	var mech_hud_scene: PackedScene = load("res://scenes/ui/endgame_mechanics_hud.tscn")
	if mech_hud_scene != null:
		var hud: Control = mech_hud_scene.instantiate()
		ui_layer.add_child(hud)


func _apply_player_stats() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null and _data_loader != null and not _class_id.is_empty():
		var cdef: Dictionary = _data_loader.get_character_class(_class_id)
		if not cdef.is_empty():
			var stats: Dictionary = cdef.get("base_stats", {})
			player.max_life = float(stats.get("max_life", 100))
			player.current_life = player.max_life
			player.max_mana = float(stats.get("max_mana", 40))
			player.current_mana = player.max_mana


func _open_map_device_modal() -> void:
	var map_modal := modal_stack.get_node_or_null("MapModal")
	if map_modal != null and map_modal.has_method("bind_map_device"):
		map_modal.call("bind_map_device", map_device)
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", "MapModal")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("pause_menu"):
			_toggle_modal("PauseModal")
		elif event.is_action_pressed("open_inventory"):
			_toggle_modal("InventoryModal")
		elif event.is_action_pressed("open_gems"):
			_toggle_modal("GemsModal")
		elif event.is_action_pressed("open_crafting"):
			_toggle_modal("CraftingModal")
		elif event.is_action_pressed("open_passives"):
			_toggle_modal("PassiveModal")
		elif event.is_action_pressed("open_map_device"):
			if endgame_unlocked:
				_open_map_device_modal()
			else:
				_toggle_modal("MapModal")


func _toggle_modal(name: String) -> void:
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", name)