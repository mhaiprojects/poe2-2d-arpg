extends RefCounted
class_name CraftingEngine

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Item = preload("res://src/items/item_instance.gd")
const _Roller = preload("res://src/items/affix_roller.gd")

var _loader: RefCounted
var _roller: RefCounted
var pending_omen_id: String = ""
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(loader: RefCounted = null, seed: int = 0) -> void:
	_loader = loader if loader != null else _Loader.new()
	if not _loader.loaded:
		_loader.load_all()
	_roller = _Roller.new(_loader, seed)
	rng.seed = seed


func set_pending_omen(omen_id: String) -> void:
	pending_omen_id = omen_id


func can_apply_currency(item: RefCounted, currency_id: String) -> bool:
	if item == null:
		return false
	if item.corrupted and _blocks_corrupted(currency_id):
		return false
	var cdef: Dictionary = _loader.get_currency(currency_id)
	if cdef.is_empty():
		return false
	var action := String(cdef.get("craft_action", ""))
	if action.is_empty():
		return false
	return _action_valid_on_item(item, action)


func apply_currency(item: RefCounted, currency_id: String) -> Dictionary:
	var out := { "ok": false, "reason": "", "shards": {} }
	if not can_apply_currency(item, currency_id):
		out["reason"] = "invalid"
		return out
	var cdef: Dictionary = _loader.get_currency(currency_id)
	var action := String(cdef.get("craft_action", ""))
	var omen_effect := _consume_omen_if_needed(action)
	match action:
		"transmutation":
			out = _transmute(item)
		"augmentation":
			out = _augment(item, omen_effect)
		"regal":
			out = _regal(item, omen_effect)
		"exalted":
			out = _exalt(item, omen_effect)
		"chaos_reroll_one_mod":
			out = _chaos(item, omen_effect)
		"alchemy":
			out = _alchemy(item)
		"vaal_corrupt":
			out = _vaal(item, omen_effect)
		"add_rune_socket":
			out = _artificer_socket(item)
		"quality_armour", "quality_weapon", "quality_gem":
			out = _quality(item, cdef)
		_:
			out["reason"] = "unknown_action"
	return out


func apply_essence(item: RefCounted, essence_id: String) -> Dictionary:
	var out := { "ok": false, "reason": "" }
	var edef: Dictionary = _loader.get_essence(essence_id)
	if edef.is_empty() or item.corrupted:
		out["reason"] = "blocked"
		return out
	var group := String(edef.get("guarantees_group", ""))
	var tags: Array = item.item_tags(_loader)
	if item.rarity == _Item.Rarity.NORMAL:
		item.rarity = _Item.Rarity.MAGIC
		item.mods.clear()
		_add_guaranteed_mod(item, group, tags, true)
	elif item.rarity == _Item.Rarity.MAGIC:
		item.rarity = _Item.Rarity.RARE
		_add_guaranteed_mod(item, group, tags, true)
		if item.total_mod_count(_loader) < 3:
			_roll_random_mod(item, "")
	else:
		out["reason"] = "bad_rarity"
		return out
	out["ok"] = true
	return out


func disenchant(item: RefCounted) -> Dictionary:
	var out := { "ok": false, "shards": {} }
	if item == null:
		return out
	if item.rarity == _Item.Rarity.MAGIC:
		out["shards"] = { "transmutation_shard": 1 }
		out["ok"] = true
	elif item.rarity == _Item.Rarity.RARE:
		out["shards"] = { "regal_shard": 1 }
		out["ok"] = true
	return out


func salvage(item: RefCounted) -> Dictionary:
	var out := { "ok": false, "shards": {} }
	if item == null:
		return out
	var artificer := 0
	var quality_scrap := 0
	for s: Variant in item.sockets.get("rune", []):
		if s != null:
			artificer += 1
	quality_scrap = int(item.quality / 5)
	if artificer == 0 and quality_scrap == 0:
		out["reason"] = "nothing_to_salvage"
		return out
	if artificer > 0:
		out["shards"]["artificer_shard"] = artificer
	if quality_scrap > 0:
		out["shards"]["quality_scrap"] = quality_scrap
	out["ok"] = true
	return out


func _blocks_corrupted(currency_id: String) -> bool:
	var cdef: Dictionary = _loader.get_currency(currency_id)
	var blocked: Array = cdef.get("blocked_states", [])
	if "corrupted" in blocked:
		return true
	# Default: corrupted blocks all except artificer (empty blocked_states)
	return currency_id != "artificers_orb"


func _action_valid_on_item(item: RefCounted, action: String) -> bool:
	match action:
		"transmutation":
			return item.rarity == _Item.Rarity.NORMAL
		"augmentation":
			return item.rarity == _Item.Rarity.MAGIC and item.total_mod_count(_loader) == 1
		"regal":
			return item.rarity == _Item.Rarity.MAGIC
		"exalted":
			return item.rarity == _Item.Rarity.RARE and (
				item.can_add_prefix(_loader) or item.can_add_suffix(_loader)
			)
		"chaos_reroll_one_mod":
			return item.rarity == _Item.Rarity.RARE and item.total_mod_count(_loader) > 0
		"alchemy":
			return item.rarity == _Item.Rarity.NORMAL
		"vaal_corrupt":
			return not item.corrupted
		"add_rune_socket":
			return _can_add_socket(item)
		"quality_armour", "quality_weapon", "quality_gem":
			return item.quality < _Item.MAX_QUALITY
		_:
			return false


func _transmute(item: RefCounted) -> Dictionary:
	item.rarity = _Item.Rarity.MAGIC
	item.mods.clear()
	_roll_random_mod(item, "")
	return { "ok": true }


func _augment(item: RefCounted, omen: String) -> Dictionary:
	_roll_random_mod(item, omen)
	return { "ok": true }


func _regal(item: RefCounted, omen: String) -> Dictionary:
	item.rarity = _Item.Rarity.RARE
	if omen == "regal_guarantee_prefix":
		_roll_random_mod(item, "guarantee_prefix")
	else:
		_roll_random_mod(item, omen)
	return { "ok": true }


func _exalt(item: RefCounted, omen: String) -> Dictionary:
	_roll_random_mod(item, omen)
	return { "ok": true }


func _chaos(item: RefCounted, omen: String) -> Dictionary:
	if item.mods.is_empty():
		return { "ok": false, "reason": "no_mods" }
	var idx := rng.randi_range(0, item.mods.size() - 1)
	if omen == "remove_random_suffix":
		idx = _pick_random_suffix_index(item, idx)
	item.mods.remove_at(idx)
	_roll_random_mod(item, omen if omen == "guarantee_prefix" or omen == "guarantee_suffix" else "")
	return { "ok": true }


func _alchemy(item: RefCounted) -> Dictionary:
	item.rarity = _Item.Rarity.RARE
	item.mods.clear()
	for _i in 4:
		_roll_random_mod(item, "")
	return { "ok": true }


func _vaal(item: RefCounted, omen: String) -> Dictionary:
	item.corrupted = true
	var weights := [40, 10, 15, 5, 10, 20]
	if omen == "vaal_favorable_outcome":
		weights = [20, 5, 25, 5, 15, 30]
	var roll := _weighted_pick(weights)
	match roll:
		0:
			pass
		1:
			if item.rarity == _Item.Rarity.RARE:
				item.mods.clear()
		2:
			item.quality = mini(item.quality + 1, _Item.MAX_QUALITY)
		3:
			pass
		4:
			item.implicits.append({ "stat": "corrupted_implicit_life", "value": 10.0 })
		5:
			for mod: Dictionary in item.mods:
				for stat: Variant in mod.get("values", {}):
					mod["values"][stat] = float(mod["values"][stat]) * (1.0 + rng.randf_range(-0.1, 0.1))
	return { "ok": true, "vaal_outcome": roll }


func _artificer_socket(item: RefCounted) -> Dictionary:
	if not _can_add_socket(item):
		return { "ok": false, "reason": "socket_cap" }
	var rune_arr: Array = item.sockets.get("rune", [])
	rune_arr.append(null)
	item.sockets["rune"] = rune_arr
	return { "ok": true }


func _quality(item: RefCounted, cdef: Dictionary) -> Dictionary:
	var tags: Array = item.item_tags(_loader)
	var valid: Array = cdef.get("valid_item_tags", [])
	if not _tag_overlap(tags, valid):
		return { "ok": false, "reason": "wrong_tag" }
	var inc := int(cdef.get("quality_increment", 5))
	item.quality = mini(item.quality + inc, _Item.MAX_QUALITY)
	return { "ok": true }


func _can_add_socket(item: RefCounted) -> bool:
	var base: Dictionary = item.get_base_def(_loader)
	var cap := int(base.get("rune_socket_cap", 0))
	return item.rune_socket_count() < cap


func _consume_omen_if_needed(_action: String) -> String:
	if pending_omen_id.is_empty():
		return ""
	var odef: Dictionary = _loader.get_omen(pending_omen_id)
	var effect := String(odef.get("effect_id", ""))
	pending_omen_id = ""
	return effect


func _roll_random_mod(item: RefCounted, omen_effect: String) -> void:
	var tags: Array = item.item_tags(_loader)
	var blocked: Array = item.mod_groups_present(_loader)
	var want_prefix := true
	if omen_effect == "guarantee_suffix":
		want_prefix = false
	elif omen_effect == "guarantee_prefix":
		want_prefix = true
	elif item.can_add_prefix(_loader) and not item.can_add_suffix(_loader):
		want_prefix = true
	elif item.can_add_suffix(_loader) and not item.can_add_prefix(_loader):
		want_prefix = false
	else:
		want_prefix = rng.randi_range(0, 1) == 0
	if not item.can_add_prefix(_loader):
		want_prefix = false
	if not item.can_add_suffix(_loader):
		want_prefix = true
	var mod: Dictionary = _roller.roll_mod(tags, item.ilvl, want_prefix, blocked)
	if mod.is_empty():
		mod = _roller.roll_mod(tags, item.ilvl, not want_prefix, [])
	if mod.is_empty():
		var pool: Array[Dictionary] = _roller.eligible_affixes(tags, item.ilvl, want_prefix)
		if pool.is_empty():
			pool = _roller.eligible_affixes(tags, item.ilvl, not want_prefix)
		if not pool.is_empty():
			mod = _roller.build_mod_from_affix(pool[0])
	if mod.is_empty():
		return
	item.mods.append(mod)


func _add_guaranteed_mod(item: RefCounted, group: String, tags: Array, want_prefix: bool) -> void:
	var blocked: Array = item.mod_groups_present(_loader)
	var pool: Array[Dictionary] = _roller.eligible_affixes(tags, item.ilvl, want_prefix)
	for a: Dictionary in pool:
		if String(a.get("group", "")) == group:
			item.mods.append(_roller.build_mod_from_affix(a))
			return
	var mod: Dictionary = _roller.roll_mod(tags, item.ilvl, want_prefix, blocked)
	if not mod.is_empty():
		item.mods.append(mod)


func _pick_random_suffix_index(item: RefCounted, fallback: int) -> int:
	var suffixes: Array[int] = []
	for i in item.mods.size():
		var aid := String(item.mods[i].get("affix_id", ""))
		if not item._affix_is_prefix(_loader, aid):
			suffixes.append(i)
	if suffixes.is_empty():
		return fallback
	return suffixes[rng.randi_range(0, suffixes.size() - 1)]


func _tag_overlap(item_tags: Array, required_any: Array) -> bool:
	for t: Variant in required_any:
		if String(t) in item_tags:
			return true
	return required_any.is_empty()


func _weighted_pick(weights: Array) -> int:
	var total := 0
	for w: Variant in weights:
		total += int(w)
	var roll := rng.randi_range(1, total)
	var acc := 0
	for i in weights.size():
		acc += int(weights[i])
		if roll <= acc:
			return i
	return weights.size() - 1