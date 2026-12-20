extends RefCounted
class_name PlayerSession

const SCHEMA_VERSION := 1

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Sheet = preload("res://src/character/character_sheet.gd")
const _Campaign = preload("res://src/campaign/campaign_manager.gd")
const _Inventory = preload("res://src/items/inventory.gd")
const _Equipment = preload("res://src/items/equipment_manager.gd")
const _Passives = preload("res://src/passives/passive_tree_service.gd")
const _Spirit = preload("res://src/gems/spirit_manager.gd")
const _Atlas = preload("res://src/endgame/atlas_graph.gd")
const _MapDevice = preload("res://src/endgame/map_device_runtime.gd")
const _AtlasPassives = preload("res://src/endgame/atlas_passive_service.gd")
const _Trials = preload("res://src/endgame/ascendancy_trials.gd")
const _Pinnacles = preload("res://src/endgame/pinnacle_bosses.gd")
const _Item = preload("res://src/items/item_instance.gd")
const _Gambling = preload("res://src/vendors/gambling_vendor.gd")
const _WorldEnc = preload("res://src/world/world_encounters.gd")

var rng_seed: int = 4242
var class_id: String = ""
var sheet: CharacterSheet
var campaign: RefCounted
var inventory: RefCounted
var equipment: RefCounted
var passives: RefCounted
var spirit: RefCounted
var gem_hosts: Array = []
var gem_stash_ids: Array[String] = []
var crisis_fragments: Array[String] = []
var endgame_unlocked: bool = false
var combat_rng_seed: int = 4242

var atlas: RefCounted
var atlas_passives: RefCounted
var map_device: RefCounted
var ascendancy_trials: RefCounted
var pinnacle_bosses: RefCounted
var audio_muted: bool = false

var _loader: RefCounted


static func class_start_node(class_id: String) -> String:
	return "%s_start" % class_id


static func create_new(p_class_id: String, loader: RefCounted = null, p_rng_seed: int = 4242) -> RefCounted:
	var session: RefCounted = load("res://src/player/player_session.gd").new()
	session._loader = loader if loader != null else _Loader.new()
	if not session._loader.loaded:
		session._loader.load_all()
	session.rng_seed = p_rng_seed
	session.combat_rng_seed = p_rng_seed
	session.class_id = p_class_id
	var cdef: Dictionary = session._loader.get_character_class(p_class_id)
	session.sheet = _Sheet.from_class_def(cdef)
	session.campaign = _Campaign.create_new(session._loader)
	session.inventory = _Inventory.new()
	session.equipment = _Equipment.new(session._loader)
	session.passives = _Passives.new(session._loader)
	session.passives.allocate(class_start_node(p_class_id))
	session.gem_hosts = []
	session.gem_stash_ids.clear()
	_apply_class_starting_loadout(session, cdef)
	session.sheet.sync_ascendancy_from_passives(session.passives)
	session.spirit = _Spirit.new()
	var spirit_cap := int(cdef.get("base_stats", {}).get("spirit", 100))
	session.spirit.set_max(spirit_cap)
	session.crisis_fragments.clear()
	session.endgame_unlocked = false
	session.atlas = _Atlas.new(session._loader, p_rng_seed)
	session.atlas.generate()
	session.atlas_passives = _AtlasPassives.new(session._loader)
	session.map_device = _MapDevice.new(session._loader, session.atlas, session.atlas_passives)
	session.ascendancy_trials = _Trials.new(session._loader, p_rng_seed)
	session.pinnacle_bosses = _Pinnacles.new(session._loader, p_rng_seed)
	return session


func to_save_dict() -> Dictionary:
	var hosts_out: Array = []
	for h: Variant in gem_hosts:
		if h is Dictionary:
			hosts_out.append((h as Dictionary).duplicate(true))
	return {
		"schema_version": SCHEMA_VERSION,
		"rng_seed": rng_seed,
		"combat_rng_seed": combat_rng_seed,
		"character": {
			"class_id": class_id,
			"level": campaign.progression.level,
			"xp": campaign.progression.xp,
			"passive_points_unspent": campaign.progression.passive_points,
			"stat_points_granted": campaign.progression.stat_points_granted,
			"attributes": {
				"strength": sheet.strength,
				"dexterity": sheet.dexterity,
				"intelligence": sheet.intelligence,
			},
			"life_mana_es": {
				"max_life": sheet.max_life,
				"max_mana": sheet.max_mana,
				"max_energy_shield": sheet.max_energy_shield,
			},
		},
		"inventory": inventory.to_save_dict(),
		"equipment": equipment.to_save_dict(),
		"gems": {
			"hosts": hosts_out,
			"stash_gem_ids": gem_stash_ids.duplicate(),
			"spirit": spirit.to_save_dict(),
		},
		"passives": passives.to_save_dict(),
		"ascendancy": {
			"id": passives.ascendancy_id if passives.ascendancy_id != "" else null,
			"points": passives.ascendancy_allocated.duplicate(),
			"points_available": passives.ascendancy_points_available,
		},
		"atlas": atlas.to_save_dict(),
		"atlas_passives": atlas_passives.to_save_dict(),
		"map_device": map_device.to_save_dict(),
		"stash": {
			"currency": inventory.currency.duplicate(true),
			"waystones": _waystones_from_inventory(),
		},
		"campaign": campaign.to_save_dict(),
		"crisis_fragments": crisis_fragments.duplicate(),
		"endgame_unlocked": endgame_unlocked,
		"ascendancy_trials": ascendancy_trials.to_save_dict() if ascendancy_trials != null else {},
		"pinnacle_bosses": pinnacle_bosses.to_save_dict() if pinnacle_bosses != null else {},
		"settings": { "audio_muted": audio_muted },
	}


static func from_save_dict(data: Dictionary, loader: RefCounted = null) -> RefCounted:
	var session: RefCounted = load("res://src/player/player_session.gd").new()
	session._loader = loader if loader != null else _Loader.new()
	if not session._loader.loaded:
		session._loader.load_all()
	if int(data.get("schema_version", 0)) != SCHEMA_VERSION:
		return null
	session.rng_seed = int(data.get("rng_seed", 4242))
	session.combat_rng_seed = int(data.get("combat_rng_seed", session.rng_seed))
	var ch: Dictionary = data.get("character", {})
	session.class_id = String(ch.get("class_id", "warrior"))
	var cdef: Dictionary = session._loader.get_character_class(session.class_id)
	session.sheet = _Sheet.from_class_def(cdef)
	session.sheet.strength = int(ch.get("attributes", {}).get("strength", session.sheet.strength))
	session.sheet.dexterity = int(ch.get("attributes", {}).get("dexterity", session.sheet.dexterity))
	session.sheet.intelligence = int(ch.get("attributes", {}).get("intelligence", session.sheet.intelligence))
	var pools: Dictionary = ch.get("life_mana_es", {})
	session.sheet.max_life = float(pools.get("max_life", session.sheet.max_life))
	session.sheet.max_mana = float(pools.get("max_mana", session.sheet.max_mana))
	session.sheet.max_energy_shield = float(pools.get("max_energy_shield", session.sheet.max_energy_shield))

	session.campaign = _Campaign.from_save_dict(session._loader, data.get("campaign", {}))
	var prog_override: Dictionary = {
		"level": int(ch.get("level", session.campaign.progression.level)),
		"xp": int(ch.get("xp", session.campaign.progression.xp)),
		"passive_points": int(ch.get("passive_points_unspent", session.campaign.progression.passive_points)),
		"stat_points_granted": int(ch.get("stat_points_granted", session.campaign.progression.stat_points_granted)),
	}
	session.campaign.progression.apply_save_dict(prog_override)

	session.inventory = _Inventory.from_save_dict(data.get("inventory", {}))
	session.equipment = _Equipment.from_save_dict(session._loader, data.get("equipment", {}))
	session.passives = _Passives.from_save_dict(session._loader, data.get("passives", {}))
	var asc: Dictionary = data.get("ascendancy", {})
	if asc.get("id") != null:
		session.passives.ascendancy_id = String(asc.get("id", ""))
	session.passives.ascendancy_allocated.clear()
	for an: Variant in asc.get("points", []):
		session.passives.ascendancy_allocated.append(String(an))
	session.passives.ascendancy_points_available = int(
		asc.get("points_available", session.passives.ascendancy_points_available)
	)
	session.sheet.sync_ascendancy_from_passives(session.passives)

	session.spirit = _Spirit.from_save_dict(data.get("gems", {}).get("spirit", {}))
	session.gem_hosts = []
	for gh: Variant in data.get("gems", {}).get("hosts", []):
		session.gem_hosts.append((gh as Dictionary).duplicate(true))
	session.gem_stash_ids.clear()
	for gid: Variant in data.get("gems", {}).get("stash_gem_ids", []):
		session.gem_stash_ids.append(String(gid))

	session.atlas = _Atlas.from_save_dict(session._loader, data.get("atlas", {}))
	session.atlas_passives = _AtlasPassives.from_save_dict(session._loader, data.get("atlas_passives", {}))
	session.map_device = _MapDevice.from_save_dict(
		session._loader, session.atlas, session.atlas_passives, data.get("map_device", {})
	)
	session.crisis_fragments.clear()
	for cf: Variant in data.get("crisis_fragments", []):
		session.crisis_fragments.append(String(cf))
	session.endgame_unlocked = bool(data.get("endgame_unlocked", false))
	session.ascendancy_trials = _Trials.from_save_dict(
		session._loader, data.get("ascendancy_trials", {})
	)
	session.pinnacle_bosses = _Pinnacles.from_save_dict(
		session._loader, data.get("pinnacle_bosses", {})
	)
	session.audio_muted = bool(data.get("settings", {}).get("audio_muted", false))
	return session


func _waystones_from_inventory() -> Array:
	var out: Array = []
	for slot: Variant in inventory.bag_slots:
		if slot == null:
			continue
		var item: RefCounted = slot
		if "waystone" in item and not (item.waystone as Dictionary).is_empty():
			out.append(item.to_dict())
	for ws: Variant in inventory.stash_items:
		if ws != null:
			out.append((ws as RefCounted).to_dict())
	return out


func add_crisis_fragment(fragment_id: String) -> void:
	if fragment_id.is_empty() or crisis_fragments.has(fragment_id):
		return
	crisis_fragments.append(fragment_id)


static func _apply_class_starting_loadout(session: RefCounted, cdef: Dictionary) -> void:
	var weapon_id := String(cdef.get("starting_weapon_id", ""))
	if not weapon_id.is_empty():
		var weapon: RefCounted = _Item.from_dict({
			"base_id": weapon_id,
			"ilvl": 1,
			"rarity": "normal",
		})
		session.equipment.equip(weapon, session.sheet)
	var skill_id := String(cdef.get("starting_skill_gem_id", ""))
	if not skill_id.is_empty():
		session.gem_hosts.append({
			"skill_gem_id": skill_id,
			"socket_count": 2,
			"support_gem_ids": [],
		})


func select_ascendancy(asc_id: String) -> bool:
	return sheet.select_ascendancy(class_id, asc_id, passives)


func allocate_ascendancy_node(node_id: String) -> bool:
	return sheet.allocate_ascendancy_node(node_id, passives)


func swap_weapon_sets() -> void:
	equipment.swap_weapon_sets()
	passives.set_active_weapon_set(equipment.active_weapon_set)
	sheet.sync_ascendancy_from_passives(passives)


func prepare_skill_cast(host: RefCounted) -> int:
	if host == null or not host.has_method("required_weapon_set_for_cast"):
		return equipment.active_weapon_set
	var need: int = host.call("required_weapon_set_for_cast", equipment.active_weapon_set)
	if need != equipment.active_weapon_set:
		equipment.set_active_weapon_set(need)
		passives.set_active_weapon_set(need)
	return need


func combat_stat_aggregator() -> RefCounted:
	var gear: RefCounted = equipment.aggregate_stats()
	var extra: Dictionary = gear.stats.duplicate(true)
	if ascendancy_trials != null:
		var trial_stats: Dictionary = ascendancy_trials.aggregated_trial_stats()
		for k: Variant in trial_stats:
			extra[String(k)] = float(extra.get(k, 0.0)) + float(trial_stats[k])
	return sheet.combat_stat_aggregator(passives, extra)


func restore_gem_hosts_runtime() -> Array:
	const _GemHost = preload("res://src/gems/gem_host.gd")
	var out: Array = []
	for raw: Variant in gem_hosts:
		var d: Dictionary = raw
		var host: RefCounted = _GemHost.new(String(d.get("skill_gem_id", "")), spirit)
		host.socket_count = int(d.get("socket_count", 2))
		for sid: Variant in d.get("support_gem_ids", []):
			host.support_gem_ids.append(String(sid))
		if d.has("weapon_set_binding"):
			host.bind_weapon_set(String(d.get("weapon_set_binding", "active")))
		out.append(host)
	return out


func grant_ascendancy_points_from_trials(amount: int) -> void:
	if passives == null:
		return
	passives.ascendancy_points_available = mini(8, passives.ascendancy_points_available + amount)
	sheet.sync_ascendancy_from_passives(passives)


func gamble_vendor_purchase(item_class: String) -> Dictionary:
	if not bool(campaign.flags.get("gambler_unlocked", false)):
		return { "ok": false, "reason": "gambler_locked" }
	var vendor: RefCounted = _Gambling.new(_loader, combat_rng_seed)
	vendor.purchase_charges = int(campaign.flags.get("gambling_charges", 3))
	var result: Dictionary = vendor.gamble(
		item_class,
		campaign.progression.level,
		campaign.current_act,
		inventory.gold
	)
	if result.get("ok", false):
		inventory.spend_gold(int(result.get("cost", 0)))
		inventory.add_item(result["item"])
		campaign.flags["gambling_charges"] = int(result.get("charges_remaining", 0))
	return result


func on_unique_monster_killed() -> void:
	var vendor: RefCounted = _Gambling.new(_loader, combat_rng_seed)
	vendor.purchase_charges = int(campaign.flags.get("gambling_charges", 3))
	vendor.on_unique_monster_slain()
	campaign.flags["gambling_charges"] = vendor.purchase_charges


func roll_zone_shrine(zone_seed: int = 0) -> Dictionary:
	var enc: RefCounted = _WorldEnc.new(_loader, combat_rng_seed)
	return enc.roll_shrine_for_zone(campaign.current_zone_id, zone_seed if zone_seed != 0 else rng_seed)


func open_zone_strongbox(zone_level: int) -> Dictionary:
	var enc: RefCounted = _WorldEnc.new(_loader, combat_rng_seed)
	var box: Dictionary = enc.roll_strongbox(zone_level)
	return enc.open_strongbox(box, zone_level, 0)