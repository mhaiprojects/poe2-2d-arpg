extends Node2D

const _CampaignManager = preload("res://src/campaign/campaign_manager.gd")
const _PackLoader = preload("res://src/data/data_pack_loader.gd")

@onready var world_container: Node2D = $WorldContainer
@onready var ui_layer: CanvasLayer = $UI
@onready var modal_stack: Control = $UI/ModalStack
@onready var game_hud: Control = $UI/GameHud

var campaign: RefCounted
var _data_loader: RefCounted
var _class_id: String = ""


func _ready() -> void:
	_data_loader = _PackLoader.new()
	_data_loader.load_all()
	_setup_modals()
	_show_class_select()


func _setup_modals() -> void:
	if not modal_stack.has_method("toggle"):
		return
	# Modal nodes expected as children with names matching input actions
	pass


func _show_class_select() -> void:
	var scene: PackedScene = load("res://scenes/ui/class_select.tscn")
	var sel: Control = scene.instantiate()
	ui_layer.add_child(sel)
	sel.class_picked.connect(_on_class_picked)


func _on_class_picked(class_id: String) -> void:
	_class_id = class_id
	campaign = _CampaignManager.create_new(_data_loader)
	_start_zone("a1_clearfell")
	if game_hud.has_method("bind_campaign"):
		game_hud.call("bind_campaign", campaign)


func _start_zone(zone_id: String) -> void:
	for c in world_container.get_children():
		c.queue_free()
	var arena_scene: PackedScene = load("res://scenes/world/zone_arena.tscn")
	var arena: Node2D = arena_scene.instantiate()
	arena.zone_id = zone_id
	world_container.add_child(arena)
	campaign.enter_zone(zone_id)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and _data_loader != null:
		var cdef: Dictionary = _data_loader.get_character_class(_class_id)
		if not cdef.is_empty():
			var stats: Dictionary = cdef.get("base_stats", {})
			player.max_life = float(stats.get("max_life", 100))
			player.current_life = player.max_life
			player.max_mana = float(stats.get("max_mana", 40))
			player.current_mana = player.max_mana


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
			_toggle_modal("MapModal")


func _toggle_modal(name: String) -> void:
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", name)