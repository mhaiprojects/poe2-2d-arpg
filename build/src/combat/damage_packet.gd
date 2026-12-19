extends RefCounted
class_name DamagePacket

var amounts: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func clear() -> void:
	for i in amounts.size():
		amounts[i] = 0.0


func get_amount(type: DamageTypes.Type) -> float:
	return amounts[type]


func set_amount(type: DamageTypes.Type, value: float) -> void:
	amounts[type] = maxf(0.0, value)


func add_amount(type: DamageTypes.Type, value: float) -> void:
	amounts[type] += value


func sum() -> float:
	var t := 0.0
	for v in amounts:
		t += v
	return t


func duplicate_packet() -> DamagePacket:
	var p := DamagePacket.new()
	p.amounts = amounts.duplicate()
	return p


static func from_base_added(base: Dictionary, added: Dictionary = {}) -> DamagePacket:
	var p := DamagePacket.new()
	for key: String in DamageTypes.TYPE_TO_KEY:
		var t: DamageTypes.Type = DamageTypes.KEY_TO_TYPE[key]
		var b: Dictionary = base.get(key, {}) if base.has(key) else {}
		var mn := float(b.get("min", 0.0))
		var mx := float(b.get("max", mn))
		var roll := (mn + mx) * 0.5
		var add: Dictionary = added.get(key, {}) if added.has(key) else {}
		roll += float(add.get("flat", add.get("min", 0.0)))
		p.set_amount(t, roll)
	return p


static func from_flat_dict(flat: Dictionary) -> DamagePacket:
	var p := DamagePacket.new()
	for key: String in flat:
		if DamageTypes.KEY_TO_TYPE.has(key):
			p.set_amount(DamageTypes.KEY_TO_TYPE[key], float(flat[key]))
	return p