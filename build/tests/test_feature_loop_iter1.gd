extends RefCounted
class_name TestFeatureLoopIter1

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _ES = preload("res://src/combat/energy_shield_recharge.gd")
const _STUN = preload("res://src/combat/stun_meter.gd")
const _Gambling = preload("res://src/vendors/gambling_vendor.gd")
const _World = preload("res://src/world/world_encounters.gd")
const _Session = preload("res://src/player/player_session.gd")
const _Item = preload("res://src/items/item_instance.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var checks: Array[String] = [
		"world_encounters_data",
		"es_recharge_delay",
		"es_recharge_rate",
		"light_stun_floor",
		"heavy_stun_cold_skip",
		"primed_for_stun",
		"gambling_vendor",
		"shrine_buff",
		"strongbox_loot",
		"session_gamble_hook",
	]
	for name: String in checks:
		var ok := false
		match name:
			"world_encounters_data":
				ok = _test_world_data()
			"es_recharge_delay":
				ok = _test_es_delay()
			"es_recharge_rate":
				ok = _test_es_rate()
			"light_stun_floor":
				ok = _test_light_stun()
			"heavy_stun_cold_skip":
				ok = _test_heavy_cold_skip()
			"primed_for_stun":
				ok = _test_primed()
			"gambling_vendor":
				ok = _test_gambling()
			"shrine_buff":
				ok = _test_shrine()
			"strongbox_loot":
				ok = _test_strongbox()
			"session_gamble_hook":
				ok = _test_session_gamble()
		if ok:
			passed += 1
		else:
			failed += 1
			print("FAIL iter1 %s" % name)
	return { "passed": passed, "failed": failed }


func _test_world_data() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	if loader.world_encounters.get("shrines", []).size() < 3:
		return false
	if loader.world_encounters.get("strongboxes", []).size() < 2:
		return false
	return true


func _test_es_delay() -> bool:
	var pool: RefCounted = _ES.new(200.0, 50.0)
	pool.on_damage_to_es_or_life()
	pool.tick(3.9)
	if pool.current > 50.01:
		return false
	var gained: float = pool.tick(0.2)
	if gained <= 0.0:
		return false
	return true


func _test_es_rate() -> bool:
	var pool: RefCounted = _ES.new(100.0, 0.0)
	pool.seconds_since_damage = 10.0
	var gained_rate: float = pool.tick(1.0)
	if absf(gained_rate - 12.5) > 0.5:
		return false
	return true


func _test_light_stun() -> bool:
	var low := _STUN.light_stun_chance(10.0, 100.0, false, false, true)
	if low != 0.0:
		return false
	var high := _STUN.light_stun_chance(100.0, 100.0, false, false, true)
	if high < 0.99:
		return false
	return true


func _test_heavy_cold_skip() -> bool:
	var meter: RefCounted = _STUN.new(50.0, 1.0)
	if meter.add_heavy_from_damage(80.0, 1.0, false, true):
		return false
	if not meter.add_heavy_from_damage(80.0, 1.0, false, false, true, false, true):
		return false
	return true


func _test_primed() -> bool:
	var meter: RefCounted = _STUN.new(100.0, 1.0)
	meter.enemy_rarity = "rare"
	meter.buildup = 59.0
	if meter.is_primed_for_stun():
		return false
	meter.buildup = 60.0
	if not meter.is_primed_for_stun():
		return false
	return true


func _test_gambling() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var vendor: RefCounted = _Gambling.new(loader, 77)
	if _Gambling.max_ilvl_for_act(1) != 15:
		return false
	var result: Dictionary = vendor.gamble("gloves", 12, 1, 50_000)
	if not result.get("ok", false):
		return false
	if result["item"] == null:
		return false
	return true


func _test_shrine() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var enc: RefCounted = _World.new(loader, 5)
	var shrine: Dictionary = enc.roll_shrine_for_zone("a1_mudburrow", 99)
	var buff: Dictionary = enc.activate_shrine(shrine)
	return buff.get("ok", false) and not String(buff.get("buff_id", "")).is_empty()


func _test_strongbox() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var enc: RefCounted = _World.new(loader, 12)
	var box: Dictionary = enc.roll_strongbox(15)
	var loot: Dictionary = enc.open_strongbox(box, 15, 0)
	return loot.get("items", []).size() >= 1 or not loot.get("currency", {}).is_empty()


func _test_session_gamble() -> bool:
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	var session: RefCounted = _Session.create_new("sorcerer", loader, 808)
	session.inventory.add_gold(100_000)
	session.campaign.flags["gambling_charges"] = 2
	var r: Dictionary = session.gamble_vendor_purchase("ring")
	if not r.get("ok", false):
		return false
	if session.inventory.gold >= 100_000:
		return false
	return session.campaign.flags.get("gambling_charges", 9) == 1