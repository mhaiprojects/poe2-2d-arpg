extends Panel

const _PackLoader = preload("res://src/data/data_pack_loader.gd")

var _session: RefCounted
var _loader: RefCounted
var _asc_list: ItemList
var _node_list: ItemList
var _status: Label
var _pick_btn: Button
var _alloc_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_loader = _PackLoader.new()
	_loader.load_all()
	offset_right = 520.0
	offset_bottom = 420.0
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	var vb := VBoxContainer.new()
	margin.add_child(vb)
	var title := Label.new()
	title.text = "Ascendancy [Shift+A]"
	vb.add_child(title)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_status)
	var row := HBoxContainer.new()
	vb.add_child(row)
	_asc_list = ItemList.new()
	_asc_list.custom_minimum_size = Vector2(200, 220)
	_asc_list.item_selected.connect(_on_asc_selected)
	row.add_child(_asc_list)
	_node_list = ItemList.new()
	_node_list.custom_minimum_size = Vector2(260, 220)
	row.add_child(_node_list)
	var actions := HBoxContainer.new()
	vb.add_child(actions)
	_pick_btn = Button.new()
	_pick_btn.text = "Choose Ascendancy"
	_pick_btn.pressed.connect(_on_pick_ascendancy)
	actions.add_child(_pick_btn)
	_alloc_btn = Button.new()
	_alloc_btn.text = "Allocate Selected Node"
	_alloc_btn.pressed.connect(_on_alloc_node)
	actions.add_child(_alloc_btn)


func bind_session(session: RefCounted) -> void:
	_session = session
	_refresh()


func _refresh() -> void:
	_asc_list.clear()
	_node_list.clear()
	if _session == null:
		_status.text = "No active session."
		return
	var cid := String(_session.class_id)
	var cdef: Dictionary = _loader.get_character_class(cid)
	var unlocked := false
	if _session.campaign != null:
		unlocked = bool(_session.campaign.ascendancy_unlocked)
	var points := int(_session.passives.ascendancy_points_available)
	var current := String(_session.passives.ascendancy_id)
	_status.text = (
		"Class: %s | Unlocked: %s | Picked: %s | Points: %d"
		% [cid, str(unlocked), current if not current.is_empty() else "(none)", points]
	)
	_pick_btn.disabled = (not unlocked) or (not current.is_empty())
	_alloc_btn.disabled = current.is_empty() or points <= 0
	for asc_id: Variant in cdef.get("ascendancy_options", []):
		var aid := String(asc_id)
		var adef: Dictionary = _loader.ascendancies_by_id.get(aid, {})
		var label := String(adef.get("display_name", aid))
		var idx := _asc_list.add_item(label)
		_asc_list.set_item_metadata(idx, aid)
		if aid == current:
			_asc_list.select(idx)
			_populate_nodes(adef)
	if not current.is_empty():
		_pick_btn.disabled = true


func _on_asc_selected(idx: int) -> void:
	var aid := String(_asc_list.get_item_metadata(idx))
	var adef: Dictionary = _loader.ascendancies_by_id.get(aid, {})
	_populate_nodes(adef)


func _populate_nodes(adef: Dictionary) -> void:
	_node_list.clear()
	for n: Variant in adef.get("nodes", []):
		var nd: Dictionary = n
		var nid := String(nd.get("id", ""))
		var stat_txt := ""
		for s: Variant in nd.get("stats", []):
			var sd: Dictionary = s
			stat_txt += "%s +%s " % [String(sd.get("stat", "")), str(sd.get("value", ""))]
		var taken: bool = false
		if _session != null:
			taken = _session.passives.ascendancy_allocated.has(nid)
		var idx := _node_list.add_item("%s%s — %s" % [nid, " [OK]" if taken else "", stat_txt.strip_edges()])
		_node_list.set_item_metadata(idx, nid)


func _on_pick_ascendancy() -> void:
	if _session == null:
		return
	var selected: PackedInt32Array = _asc_list.get_selected_items()
	if selected.is_empty():
		return
	var aid := String(_asc_list.get_item_metadata(selected[0]))
	if _session.select_ascendancy(aid):
		SaveManager.bind_session(_session)
		_refresh()


func _on_alloc_node() -> void:
	if _session == null:
		return
	var selected: PackedInt32Array = _node_list.get_selected_items()
	if selected.is_empty():
		return
	var nid := String(_node_list.get_item_metadata(selected[0]))
	if _session.allocate_ascendancy_node(nid):
		SaveManager.bind_session(_session)
		_refresh()