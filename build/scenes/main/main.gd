extends Node2D

const _CampaignManager = preload("res://src/campaign/campaign_manager.gd")
const _PackLoader = preload("res://src/data/data_pack_loader.gd")
const _MapDevice = preload("res://src/endgame/map_device_runtime.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")
const _PlayerSession = preload("res://src/player/player_session.gd")
const _PixelTheme = preload("res://src/ui/pixel_ui_theme.gd")
const _MapOverlay = preload("res://scenes/ui/zone_map_overlay.gd")
const _MobileHud = preload("res://scenes/ui/mobile_touch_hud.gd")

@onready var world_container: Node2D = $WorldContainer
@onready var ui_layer: CanvasLayer = $UI
@onready var modal_stack: Control = $UI/ModalStack
@onready var game_hud: Control = $UI/GameHud

var _zone_map_overlay: Control

var campaign: RefCounted
var _data_loader: RefCounted
var _class_id: String = ""
var map_device: RefCounted
var endgame_unlocked: bool = false
var _current_map_node_id: String = ""
var session: RefCounted
var _zone_fade: ColorRect


func _ready() -> void:
	_data_loader = _PackLoader.new()
	_data_loader.load_all()
	map_device = _MapDevice.new(_data_loader)
	_setup_viewport_backdrop()
	_wire_map_modal()
	_wire_pause_modal()
	_setup_pixel_ui()
	_setup_zone_map_overlay()
	_setup_mobile_hud()
	_setup_zone_transition_fade()
	_show_class_select()


func _setup_viewport_backdrop() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -100
	layer.name = "ViewportBackdropLayer"
	var rect := ColorRect.new()
	rect.name = "ViewportBackdrop"
	rect.color = Color(0.05, 0.06, 0.09, 1.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	add_child(layer)


func _process(_delta: float) -> void:
	if OS.has_feature("web"):
		_publish_web_probe()


func _publish_web_probe() -> void:
	var probe := _screen_probe()
	JavaScriptBridge.eval("window.__POE2_SCREEN=%s" % JSON.stringify(probe), true)
	var cmd: Variant = JavaScriptBridge.eval("window.__POE2_CMD||''", true)
	match String(cmd):
		"toggle_map":
			_toggle_zone_map()
			JavaScriptBridge.eval("window.__POE2_CMD=''", true)
		"toggle_inventory":
			_toggle_modal("InventoryModal")
			JavaScriptBridge.eval("window.__POE2_CMD=''", true)


func _screen_probe() -> Dictionary:
	var phase := "menu"
	var cs := ui_layer.get_node_or_null("ClassSelectScreen")
	var class_ui: Dictionary = {}
	if cs != null and cs.visible:
		phase = "class_select"
		if cs.has_method("normalized_play_rect"):
			class_ui["play"] = cs.call("normalized_play_rect")
		if cs.has_method("normalized_rect_for_class_pick"):
			class_ui["druid_pick"] = cs.call("normalized_rect_for_class_pick", "druid")
	elif _zone_map_overlay != null and _zone_map_overlay.visible:
		phase = "map"
	elif MobileInput.zone_map_open:
		phase = "map"
	else:
		var player := get_tree().get_first_node_in_group("player")
		if player != null and game_hud.visible:
			phase = "gameplay"
	var life := 0
	var max_life := 0
	var player_node := get_tree().get_first_node_in_group("player")
	if player_node != null:
		life = int(player_node.current_life)
		max_life = int(player_node.max_life)
	var map_btn: Dictionary = {}
	var vp_sz := get_viewport().get_visible_rect().size
	var mob := get_node_or_null("MobileTouchHud")
	if mob != null and mob.has_method("map_button_canvas_rect"):
		var r: Rect2 = mob.call("map_button_canvas_rect")
		map_btn = { "x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y }
		if vp_sz.x > 1.0 and vp_sz.y > 1.0:
			map_btn["cx"] = (r.position.x + r.size.x * 0.5) / vp_sz.x
			map_btn["cy"] = (r.position.y + r.size.y * 0.5) / vp_sz.y
			map_btn["nw"] = r.size.x / vp_sz.x
			map_btn["nh"] = r.size.y / vp_sz.y
	return {
		"phase": phase,
		"life": life,
		"max_life": max_life,
		"viewport_w": int(vp_sz.x),
		"viewport_h": int(vp_sz.y),
		"touch_hud": MobileInput.touch_hud_should_show(),
		"map_btn": map_btn,
		"class_ui": class_ui,
		"map_open": _zone_map_overlay != null and _zone_map_overlay.visible,
		"map_close": _map_touch_close_probe(),
		"zone_id": ZoneMapRegistry.current_zone_id,
	}


func _map_touch_close_probe() -> Dictionary:
	if _zone_map_overlay == null or not _zone_map_overlay.visible:
		return {}
	if _zone_map_overlay.has_method("normalized_touch_close_rect"):
		return _zone_map_overlay.call("normalized_touch_close_rect")
	return {}


func _setup_pixel_ui() -> void:
	_PixelTheme.apply(modal_stack)
	_PixelTheme.apply(game_hud)


func _setup_zone_map_overlay() -> void:
	var map_layer := CanvasLayer.new()
	map_layer.name = "ZoneMapLayer"
	map_layer.layer = 25
	add_child(map_layer)
	_zone_map_overlay = _MapOverlay.new()
	_zone_map_overlay.name = "ZoneMapOverlay"
	map_layer.add_child(_zone_map_overlay)
	_zone_map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_map_overlay.set_offsets_preset(Control.PRESET_FULL_RECT)


func _setup_mobile_hud() -> void:
	var hud: CanvasLayer = _MobileHud.new()
	hud.name = "MobileTouchHud"
	add_child(hud)


func _toggle_zone_map() -> void:
	if _zone_map_overlay == null:
		return
	if _zone_map_overlay.has_method("toggle"):
		_zone_map_overlay.call("toggle")


func _wire_map_modal() -> void:
	var map_modal := modal_stack.get_node_or_null("MapModal")
	if map_modal != null and map_modal.has_signal("traverse_requested"):
		if not map_modal.traverse_requested.is_connected(_on_map_traverse):
			map_modal.traverse_requested.connect(_on_map_traverse)


func _show_class_select() -> void:
	game_hud.visible = false
	var scene: PackedScene = load("res://scenes/ui/class_select.tscn")
	var sel: Control = scene.instantiate()
	sel.name = "ClassSelectScreen"
	ui_layer.add_child(sel)
	if not sel.class_picked.is_connected(_on_class_picked):
		sel.class_picked.connect(_on_class_picked)
	if sel.has_signal("endgame_sandbox_picked"):
		if not sel.endgame_sandbox_picked.is_connected(_on_endgame_sandbox):
			sel.endgame_sandbox_picked.connect(_on_endgame_sandbox)
	if sel.has_signal("continue_requested"):
		if not sel.continue_requested.is_connected(_on_continue_game):
			sel.continue_requested.connect(_on_continue_game)


func _on_class_picked(class_id: String) -> void:
	game_hud.visible = true
	_class_id = class_id
	session = _PlayerSession.create_new(class_id, _data_loader)
	SaveManager.bind_session(session)
	ZoneMapRegistry.reset_for_new_game()
	_bind_session_refs()
	_start_zone("a1_clearfell")
	if game_hud.has_method("bind_session"):
		game_hud.call("bind_session", session)
	elif game_hud.has_method("bind_campaign"):
		game_hud.call("bind_campaign", campaign)


func _on_continue_game() -> void:
	game_hud.visible = true
	var loaded: RefCounted = SaveManager.load_session("primary", _data_loader)
	if loaded == null:
		_show_class_select()
		return
	session = loaded
	_bind_session_refs()
	_start_zone(campaign.current_zone_id)
	if endgame_unlocked:
		GameState.mode = GameState.GameMode.HUB
	if game_hud.has_method("bind_session"):
		game_hud.call("bind_session", session)
	elif game_hud.has_method("bind_campaign"):
		game_hud.call("bind_campaign", campaign)


func _on_endgame_sandbox(class_id: String) -> void:
	game_hud.visible = true
	_class_id = class_id
	session = _PlayerSession.create_new(class_id, _data_loader, 5555)
	SaveManager.bind_session(session)
	_bind_session_refs()
	endgame_unlocked = true
	session.endgame_unlocked = true
	GameState.mode = GameState.GameMode.HUB
	_open_map_device_modal()
	_apply_player_stats()


func _on_endgame_after_act3() -> void:
	endgame_unlocked = true
	if session != null:
		session.endgame_unlocked = true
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


func _setup_zone_transition_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.name = "ZoneTransitionLayer"
	_zone_fade = ColorRect.new()
	_zone_fade.name = "ZoneTransitionFade"
	_zone_fade.color = Color(0.02, 0.03, 0.06, 1.0)
	_zone_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_fade.modulate.a = 0.0
	_zone_fade.visible = false
	layer.add_child(_zone_fade)
	ui_layer.add_child(layer)


func _start_zone(zone_id: String) -> void:
	if _zone_fade == null:
		_swap_zone_arena(zone_id)
		return
	_zone_fade.visible = true
	_zone_fade.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_zone_fade, "modulate:a", 1.0, 0.32)
	tw.tween_callback(_swap_zone_arena.bind(zone_id))
	tw.tween_property(_zone_fade, "modulate:a", 0.0, 0.42)
	tw.tween_callback(func() -> void:
		if _zone_fade != null:
			_zone_fade.visible = false
	)


func _swap_zone_arena(zone_id: String) -> void:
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
	call_deferred("_apply_player_stats")
	get_tree().create_timer(0.12).timeout.connect(_apply_player_stats)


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
	call_deferred("_apply_player_stats")
	var mech_hud_scene: PackedScene = load("res://scenes/ui/endgame_mechanics_hud.tscn")
	if mech_hud_scene != null:
		var hud: Control = mech_hud_scene.instantiate()
		ui_layer.add_child(hud)


func _apply_player_stats() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if session != null and session.sheet != null:
		if session.equipment.has_method("apply_to_character_sheet"):
			session.equipment.call("apply_to_character_sheet", session.sheet)
		player.max_life = maxf(1.0, float(session.sheet.max_life))
		player.current_life = player.max_life
		player.max_mana = maxf(1.0, float(session.sheet.max_mana))
		player.current_mana = player.max_mana
	elif _data_loader != null and not _class_id.is_empty():
		var cdef: Dictionary = _data_loader.get_character_class(_class_id)
		if not cdef.is_empty():
			var stats: Dictionary = cdef.get("base_stats", {})
			player.max_life = float(stats.get("max_life", 100))
			player.current_life = player.max_life
			player.max_mana = float(stats.get("max_mana", 40))
			player.current_mana = player.max_mana
	if player.has_method("apply_class_visual"):
		player.call("apply_class_visual", _class_id)
	if player.has_method("grant_spawn_protection"):
		player.call("grant_spawn_protection", 55.0)


func _open_map_device_modal() -> void:
	var map_modal := modal_stack.get_node_or_null("MapModal")
	if map_modal != null and map_modal.has_method("bind_map_device"):
		map_modal.call("bind_map_device", map_device)
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", "MapModal")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.is_action_pressed("toggle_zone_map"):
			_toggle_zone_map()
			get_viewport().set_input_as_handled()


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
		elif event.is_action_pressed("open_ascendancy"):
			_toggle_ascendancy_modal()
		elif event.is_action_pressed("open_trials"):
			_toggle_trials_modal()
		elif event.is_action_pressed("weapon_swap"):
			_on_weapon_swap_hotkey()
		elif event.is_action_pressed("open_map_device"):
			if endgame_unlocked:
				_open_map_device_modal()
			else:
				_toggle_modal("MapModal")


func _toggle_modal(name: String) -> void:
	if name == "PauseModal" and modal_stack.has_method("is_open") and not modal_stack.call("is_open"):
		if session != null:
			SaveManager.bind_session(session)
		SaveManager.autosave()
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", name)


func _bind_session_refs() -> void:
	campaign = session.campaign
	map_device = session.map_device
	_class_id = session.class_id
	endgame_unlocked = session.endgame_unlocked
	_wire_map_modal()


func _wire_pause_modal() -> void:
	var pause := modal_stack.get_node_or_null("PauseModal")
	if pause != null and pause.has_signal("save_requested"):
		if not pause.save_requested.is_connected(_on_manual_save):
			pause.save_requested.connect(_on_manual_save)
	if pause != null and pause.has_signal("resume_requested"):
		if not pause.resume_requested.is_connected(_on_pause_resume):
			pause.resume_requested.connect(_on_pause_resume)


func _toggle_ascendancy_modal() -> void:
	if session == null:
		return
	var asc_modal := modal_stack.get_node_or_null("AscendancyModal")
	if asc_modal != null and asc_modal.has_method("bind_session"):
		asc_modal.call("bind_session", session)
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", "AscendancyModal")


func _toggle_trials_modal() -> void:
	if session == null:
		return
	var trials_modal := modal_stack.get_node_or_null("TrialsModal")
	if trials_modal != null and trials_modal.has_method("bind_session"):
		trials_modal.call("bind_session", session)
	if modal_stack.has_method("toggle"):
		modal_stack.call("toggle", "TrialsModal")


func _on_weapon_swap_hotkey() -> void:
	if session == null:
		return
	session.swap_weapon_sets()
	AudioDirector.play_weapon_swap()


func _on_manual_save() -> void:
	if session != null:
		SaveManager.bind_session(session)
	SaveManager.save_now()


func _on_pause_resume() -> void:
	if modal_stack.has_method("close_all"):
		modal_stack.call("close_all")