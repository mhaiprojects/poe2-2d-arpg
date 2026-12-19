extends Control

signal closed

@onready var title_label: Label = $Margin/VBox/Title
@onready var body_label: Label = $Margin/VBox/Body
@onready var sekhemas_btn: Button = $Margin/VBox/Row/SekhemasBtn
@onready var chaos_btn: Button = $Margin/VBox/Row/ChaosBtn
@onready var close_btn: Button = $Margin/VBox/CloseBtn

var _session: RefCounted


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if sekhemas_btn != null:
		sekhemas_btn.pressed.connect(_on_sekhemas)
	if chaos_btn != null:
		chaos_btn.pressed.connect(_on_chaos)
	if close_btn != null:
		close_btn.pressed.connect(_on_close)


func bind_session(session: RefCounted) -> void:
	_session = session
	_refresh()


func _refresh() -> void:
	if _session == null or body_label == null:
		return
	var trials = _session.ascendancy_trials
	if trials == null:
		body_label.text = "No trial service."
		return
	if trials.is_active():
		body_label.text = "Active: %s | Honour %.0f/%.0f | Chaos round %d" % [
			trials.active_trial_id,
			trials.honour_current,
			trials.honour_max,
			trials.chaos_round,
		]
	else:
		body_label.text = "Ascendancy trials grant points (max 8). Sekhemas: Honour + Boons. Chaos: Ultimatum modifiers."


func _on_sekhemas() -> void:
	if _session == null:
		return
	var trials = _session.ascendancy_trials
	if trials == null:
		return
	trials.start_sekhemas(_session.sheet, 1)
	_refresh()


func _on_chaos() -> void:
	if _session == null:
		return
	var trials = _session.ascendancy_trials
	if trials == null:
		return
	trials.start_chaos()
	_refresh()


func _on_close() -> void:
	closed.emit()
	visible = false