extends Control
class_name EndgameMechanicsHud

@onready var _breach: Label = $BreachLabel
@onready var _delirium: Label = $DeliriumLabel
@onready var _expedition: Label = $ExpeditionLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func update_from_host(host: Node) -> void:
	if host == null:
		return
	if host.breach != null and _breach:
		_breach.text = "Breach: r=%.0f t=%.1fs" % [float(host.breach.ring_radius), float(host.breach.timer_elapsed)]
	if host.delirium != null and _delirium:
		_delirium.text = "Delirium: depth %d fog=%.0f" % [int(host.delirium.depth), float(host.delirium.fog_radius)]
	if host.expedition != null and _expedition:
		_expedition.text = "Expedition: charges %d state %d" % [
			int(host.expedition.charges_placed.size()),
			int(host.expedition.state),
		]