extends Node
class_name EndgameZoneHost

const _Breach = preload("res://src/endgame/mechanics/breach_mechanic.gd")
const _Ritual = preload("res://src/endgame/mechanics/ritual_mechanic.gd")
const _Delirium = preload("res://src/endgame/mechanics/delirium_mechanic.gd")
const _Expedition = preload("res://src/endgame/mechanics/expedition_mechanic.gd")
const _Loader = preload("res://src/data/data_pack_loader.gd")

var loader: RefCounted
var active_mechanics: Array[String] = []
var breach: RefCounted
var ritual: RefCounted
var delirium: RefCounted
var expedition: RefCounted


func setup(mechanics: Array) -> void:
	loader = _Loader.new()
	loader.load_all()
	active_mechanics.clear()
	for m: Variant in mechanics:
		active_mechanics.append(String(m))
	if "breach" in active_mechanics:
		breach = _Breach.new(loader)
	if "ritual" in active_mechanics:
		ritual = _Ritual.new(loader, 1)
	if "delirium" in active_mechanics:
		delirium = _Delirium.new(loader)
	if "expedition" in active_mechanics:
		expedition = _Expedition.new(loader)


func _process(delta: float) -> void:
	if breach != null:
		breach.tick(delta)
	if ritual != null:
		ritual.tick(delta)
	if delirium != null:
		delirium.tick(delta)
	if expedition != null:
		expedition.tick(delta)