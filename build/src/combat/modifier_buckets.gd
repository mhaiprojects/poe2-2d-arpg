extends RefCounted
class_name ModifierBuckets

const INC_FLOOR := 0.01


static func apply_increased(packet: DamagePacket, inc_by_type: Dictionary, red_by_type: Dictionary) -> DamagePacket:
	var pkt := packet.duplicate_packet()
	for type in DamageTypes.ORDER:
		var key := DamageTypes.key_for(type)
		var inc := float(inc_by_type.get(key, 0.0))
		var red := float(red_by_type.get(key, 0.0))
		var mult := maxf(INC_FLOOR, 1.0 + inc / 100.0 - red / 100.0)
		pkt.set_amount(type, pkt.get_amount(type) * mult)
	return pkt


static func apply_more(packet: DamagePacket, more_sources: Array, less_sources: Array) -> DamagePacket:
	var pkt := packet.duplicate_packet()
	var mult := 1.0
	for m: Variant in more_sources:
		mult *= 1.0 + float(m) / 100.0
	for l: Variant in less_sources:
		mult *= 1.0 - float(l) / 100.0
	for type in DamageTypes.ORDER:
		pkt.set_amount(type, pkt.get_amount(type) * mult)
	return pkt


static func apply_more_per_type(packet: DamagePacket, more_by_type: Dictionary, less_by_type: Dictionary) -> DamagePacket:
	var pkt := packet.duplicate_packet()
	for type in DamageTypes.ORDER:
		var key := DamageTypes.key_for(type)
		var mult := 1.0
		for m: Variant in more_by_type.get(key, []):
			mult *= 1.0 + float(m) / 100.0
		for l: Variant in less_by_type.get(key, []):
			mult *= 1.0 - float(l) / 100.0
		pkt.set_amount(type, pkt.get_amount(type) * mult)
	return pkt