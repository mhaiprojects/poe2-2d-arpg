extends Control
class_name AtlasMapDeviceModal

const _MapDevice = preload("res://src/endgame/map_device_runtime.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Loader = preload("res://src/data/data_pack_loader.gd")

signal traverse_requested(node_id: String)

var map_device: RefCounted
var loader: RefCounted
var _selected_node_id: String = ""
var _craft_engine: RefCounted

@onready var _node_list: ItemList = $Margin/VBox/AtlasPanel/NodeList
@onready var _tier_label: Label = $Margin/VBox/WaystoneRow/TierLabel
@onready var _portal_label: Label = $Margin/VBox/PortalRow/PortalLabel
@onready var _passive_label: Label = $Margin/VBox/PassivesLabel
@onready var _tablet_label: Label = $Margin/VBox/TabletLabel
@onready var _mech_label: Label = $Margin/VBox/MechHudLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	loader = _Loader.new()
	loader.load_all()
	map_device = _MapDevice.new(loader)
	_craft_engine = _Craft.new(loader, 901)
	_refresh_node_list()
	_slot_default_waystone()
	_update_labels()


func bind_map_device(device: RefCounted) -> void:
	if device != null:
		map_device = device
		_refresh_node_list()
		_update_labels()


func _slot_default_waystone() -> void:
	var ws: RefCounted = _Waystone.create(loader, 1)
	map_device.slot_waystone(ws)


func _refresh_node_list() -> void:
	if _node_list == null:
		return
	_node_list.clear()
	var atlas: RefCounted = map_device.atlas
	for nid: Variant in atlas.nodes_by_id.keys():
		var n: Dictionary = atlas.nodes_by_id[nid]
		if not bool(n.get("revealed", false)):
			continue
		var label: String = "%s | %s" % [str(nid), String(n.get("biome", "?"))]
		if bool(n.get("lost_tower", false)):
			label += " [Tower]"
		if bool(n.get("citadel", false)):
			label += " [Citadel]"
		if String(n.get("mechanic", "")) != "none":
			label += " (%s)" % String(n.get("mechanic", ""))
		_node_list.add_item(label)
		_node_list.set_item_metadata(_node_list.item_count - 1, str(nid))


func _update_labels() -> void:
	if map_device.slotted_waystone == null:
		return
	var tier: int = _Waystone.map_tier(map_device.slotted_waystone)
	if _tier_label:
		_tier_label.text = "Waystone T%d (%d mods)" % [
			tier,
			_Waystone.explicit_mod_count(map_device.slotted_waystone, loader),
		]
	var limits: Dictionary = _Waystone.portal_limits(map_device.slotted_waystone, loader)
	if _portal_label:
		_portal_label.text = "Portals: %d (max) | Open: %d | Respawns: %d" % [
			int(limits.get("portals", 6)),
			int(map_device.portals_remaining),
			int(map_device.respawns_remaining),
		]
	if _passive_label:
		var stats: Dictionary = map_device.passives.aggregated_stats()
		_passive_label.text = "Atlas passives: %d pts | drop+%.0f%% pack+%.0f%%" % [
			int(map_device.passives.points_available),
			float(stats.get("waystone_drop_pct", 0.0)),
			float(stats.get("pack_size_pct", 0.0)),
		]
	if _mech_label and not _selected_node_id.is_empty():
		var mechs: Array = map_device.atlas.merged_mechanics_for_node(_selected_node_id)
		_mech_label.text = "Mechanics HUD: %s" % ", ".join(mechs)


func _on_craft_transmute() -> void:
	_craft_engine.apply_currency(map_device.slotted_waystone, "orb_of_transmutation")
	_update_labels()


func _on_craft_alchemy() -> void:
	_craft_engine.apply_currency(map_device.slotted_waystone, "orb_of_alchemy")
	_update_labels()


func _on_tier_plus() -> void:
	var ws: RefCounted = map_device.slotted_waystone
	var t: int = mini(_Waystone.map_tier(ws) + 1, 15)
	map_device.slot_waystone(_Waystone.create(loader, t))
	_update_labels()


func _on_node_selected(index: int) -> void:
	_selected_node_id = String(_node_list.get_item_metadata(index))
	_update_labels()
	if bool(map_device.atlas.nodes_by_id.get(_selected_node_id, {}).get("lost_tower", false)):
		if _tablet_label:
			_tablet_label.text = "Tower: socket tablet after clear (T click Socket)"


func _on_traverse() -> void:
	if _selected_node_id.is_empty():
		return
	var opened: Dictionary = map_device.open_portals(_selected_node_id)
	if opened.get("ok", false):
		traverse_requested.emit(_selected_node_id)
		_update_labels()


func _on_socket_tablet() -> void:
	if _selected_node_id.is_empty():
		return
	var node: Dictionary = map_device.atlas.nodes_by_id.get(_selected_node_id, {})
	if not bool(node.get("lost_tower", false)):
		return
	map_device.atlas.complete_node(_selected_node_id)
	map_device.atlas.socket_tower_tablet(_selected_node_id, "tablet_breach")
	if _tablet_label:
		_tablet_label.text = "Tablet breach irradiating radius 2"
	_refresh_node_list()
	_update_labels()