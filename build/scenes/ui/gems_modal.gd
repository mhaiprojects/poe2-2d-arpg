extends Control

@export var title: String = "Gems & Sockets [G]"

const _SocketCanvas = preload("res://scenes/ui/gem_socket_canvas.gd")

var _body_label: Label
var _socket_canvas: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 380)
	panel.offset_left = -260
	panel.offset_top = -190
	panel.offset_right = 260
	panel.offset_bottom = 190
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var ttl := Label.new()
	ttl.text = title
	vb.add_child(ttl)
	_socket_canvas = _SocketCanvas.new()
	_socket_canvas.custom_minimum_size = Vector2(480, 300)
	vb.add_child(_socket_canvas)
	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(480, 48)
	vb.add_child(_body_label)
	refresh()


func refresh() -> void:
	if _body_label == null:
		return
	var session: RefCounted = SaveManager.active_session
	if session == null:
		_body_label.text = "No active session."
		return
	_body_label.text = "Spirit %d / %d reserved" % [session.spirit.spirit_reserved, session.spirit.spirit_max]
	if _socket_canvas != null:
		_socket_canvas.queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		refresh()