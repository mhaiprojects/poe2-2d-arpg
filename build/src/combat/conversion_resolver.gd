extends RefCounted
class_name ConversionResolver

## Conversion edge: percent of source pool moved to target (regular removes; gain does not).
class Edge:
	var from_type: DamageTypes.Type
	var to_type: DamageTypes.Type
	var percent: float
	var is_gain: bool = false
	var is_inherent: bool = false

	func _init(from_t: DamageTypes.Type, to_t: DamageTypes.Type, pct: float, gain := false, inherent := false) -> void:
		from_type = from_t
		to_type = to_t
		percent = pct
		is_gain = gain
		is_inherent = inherent


static func apply(packet: DamagePacket, edges: Array) -> DamagePacket:
	var pkt := packet.duplicate_packet()
	# Inherent regular first
	_apply_edges_for_types(pkt, edges, true, false)
	_apply_edges_for_types(pkt, edges, false, false)
	_apply_edges_for_types(pkt, edges, false, true)
	return pkt


static func _apply_edges_for_types(pkt: DamagePacket, edges: Array, inherent_only: bool, gain_only: bool) -> void:
	for type in DamageTypes.ORDER:
		var pool_before := pkt.get_amount(type)
		if pool_before <= 0.0 and not gain_only:
			continue
		var relevant: Array[Edge] = []
		for e: Variant in edges:
			if not (e is Edge):
				continue
			var edge: Edge = e
			if edge.from_type != type:
				continue
			if edge.is_gain != gain_only:
				continue
			if inherent_only and not (edge.is_inherent and not edge.is_gain):
				continue
			if not inherent_only and edge.is_inherent:
				continue
			relevant.append(edge)
		if relevant.is_empty():
			continue
		if not gain_only:
			var regular_edges: Array[Edge] = []
			var sum_reg := 0.0
			for edge in relevant:
				if edge.is_gain:
					continue
				regular_edges.append(edge)
				sum_reg += edge.percent
			if regular_edges.is_empty():
				continue
			if sum_reg > 100.0:
				for edge in regular_edges:
					edge.percent = edge.percent / sum_reg * 100.0
			var initial_pool := pkt.get_amount(type)
			var total_moved := 0.0
			for edge in regular_edges:
				var moved := initial_pool * edge.percent / 100.0
				pkt.add_amount(edge.to_type, moved)
				total_moved += moved
			pkt.set_amount(type, maxf(0.0, initial_pool - total_moved))
		else:
			var snap := pool_before if pool_before > 0.0 else pkt.get_amount(type)
			for edge in relevant:
				var moved := snap * edge.percent / 100.0
				pkt.add_amount(edge.to_type, moved)