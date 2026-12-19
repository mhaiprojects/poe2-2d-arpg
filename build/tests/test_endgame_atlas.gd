extends RefCounted
class_name TestEndgameAtlas

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Waystone = preload("res://src/endgame/waystone_instance.gd")
const _Atlas = preload("res://src/endgame/atlas_graph.gd")
const _MapDevice = preload("res://src/endgame/map_device_runtime.gd")
const _Passives = preload("res://src/endgame/atlas_passive_service.gd")
const _Item = preload("res://src/items/item_instance.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _Loader.new()
	loader.load_all()

	var ws1: RefCounted = _Waystone.create(loader, 1)
	if _Waystone.map_tier(ws1) == 1:
		passed += 1
	else:
		failed += 1
		print("FAIL ws tier 1")

	var ws15: RefCounted = _Waystone.create(loader, 15)
	var t15: Dictionary = loader.get_waystone_tier(15)
	if _Waystone.map_tier(ws15) == 15 and int(t15.get("monster_level", 0)) == 80:
		passed += 1
	else:
		failed += 1
		print("FAIL ws T15 scaling")

	var mods_t1 := _Waystone.compute_map_modifiers(ws1, loader)
	var mods_t15 := _Waystone.compute_map_modifiers(ws15, loader)
	if float(mods_t15.get("monster_life_pct", 0)) > float(mods_t1.get("monster_life_pct", 0)):
		passed += 1
	else:
		failed += 1
		print("FAIL tier life scaling")

	var crafted: RefCounted = _Waystone.create(loader, 3)
	var tr: Dictionary = _Waystone.apply_crafted_currency(crafted, loader, "orb_of_transmutation", 42)
	if tr.get("ok", false) and crafted.rarity == _Item.Rarity.MAGIC:
		passed += 1
	else:
		failed += 1
		print("FAIL waystone transmute")

	var rare_ws: RefCounted = _Waystone.create(loader, 5)
	_Waystone.apply_crafted_currency(rare_ws, loader, "orb_of_alchemy", 99)
	if rare_ws.rarity == _Item.Rarity.RARE and rare_ws.mods.size() >= 4:
		passed += 1
	else:
		failed += 1
		print("FAIL waystone alchemy")

	var atlas_a: RefCounted = _Atlas.new(loader, 1001)
	atlas_a.generate()
	if atlas_a.nodes_by_id.size() >= 40:
		passed += 1
	else:
		failed += 1
		print("FAIL atlas node count %d" % atlas_a.nodes_by_id.size())

	var atlas_b: RefCounted = _Atlas.new(loader, 1001)
	atlas_b.generate()
	var same := true
	for k: Variant in atlas_a.nodes_by_id.keys():
		if not atlas_b.nodes_by_id.has(k):
			same = false
			break
	if same and atlas_a.nodes_by_id.size() == atlas_b.nodes_by_id.size():
		passed += 1
	else:
		failed += 1
		print("FAIL atlas deterministic seed")

	var hideout: Dictionary = atlas_a.nodes_by_id.get(atlas_a.hideout_id, {})
	if bool(hideout.get("revealed", false)) and not bool(hideout.get("fog", true)):
		passed += 1
	else:
		failed += 1
		print("FAIL hideout fog")

	var target_id := ""
	for nid: Variant in atlas_a.nodes_by_id.keys():
		var n: Dictionary = atlas_a.nodes_by_id[nid]
		if bool(n.get("revealed", false)) and String(nid) != atlas_a.hideout_id:
			target_id = String(nid)
			break
	if not target_id.is_empty() and atlas_a.is_reachable(atlas_a.hideout_id, target_id):
		passed += 1
	else:
		failed += 1
		print("FAIL reachability")

	var tower_id := ""
	for nid: Variant in atlas_a.nodes_by_id.keys():
		var n: Dictionary = atlas_a.nodes_by_id[nid]
		if bool(n.get("lost_tower", false)):
			tower_id = String(nid)
			break
	if tower_id.is_empty():
		failed += 1
		print("FAIL no tower in atlas")
	else:
		atlas_a.complete_node(tower_id)
		var socked: bool = atlas_a.socket_tower_tablet(tower_id, "tablet_breach")
		if socked:
			passed += 1
		else:
			failed += 1
			print("FAIL tablet socket")
		var irradiated := 0
		for nid2: Variant in atlas_a.nodes_by_id.keys():
			var nn: Dictionary = atlas_a.nodes_by_id[nid2]
			if (nn.get("irradiation", []) as Array).size() > 0:
				irradiated += 1
		if irradiated > 0:
			passed += 1
		else:
			failed += 1
			print("FAIL irradiation count")
		var mechs: Array[String] = atlas_a.merged_mechanics_for_node(tower_id)
		if tower_id != "":
			# pick a nearby irradiated node
			for nid3: Variant in atlas_a.nodes_by_id.keys():
				var nd: Dictionary = atlas_a.nodes_by_id[nid3]
				if (nd.get("irradiation", []) as Array).size() > 0:
					mechs = atlas_a.merged_mechanics_for_node(String(nid3))
					if "breach" in mechs:
						passed += 1
					else:
						failed += 1
						print("FAIL breach inject")
					break

	var pass_svc: RefCounted = _Passives.new(loader)
	pass_svc.earn_from_tier_clear(1)
	pass_svc.earn_from_tier_clear(1)
	if pass_svc.points_available >= 1:
		passed += 1
	else:
		failed += 1
		print("FAIL atlas points from tier")

	if pass_svc.allocate("atlas_start") and pass_svc.allocate("ws_drop_1"):
		passed += 1
	else:
		failed += 1
		print("FAIL atlas allocate")

	var stats: Dictionary = pass_svc.aggregated_stats()
	if float(stats.get("waystone_drop_pct", 0.0)) > 0.0:
		passed += 1
	else:
		failed += 1
		print("FAIL atlas stats aggregate")

	var atlas_md: RefCounted = _Atlas.new(loader, 5555)
	atlas_md.generate()
	var device: RefCounted = _MapDevice.new(loader, atlas_md, pass_svc)
	var ws: RefCounted = _Waystone.create(loader, 2)
	device.slot_waystone(ws)
	var target: String = ""
	for nid: Variant in atlas_md.nodes_by_id.keys():
		var nd: Dictionary = atlas_md.nodes_by_id[nid]
		if bool(nd.get("revealed", false)) and String(nid) != atlas_md.hideout_id:
			if not bool(nd.get("citadel", false)):
				target = String(nid)
				break
	var portals: Dictionary = device.open_portals(target, 77)
	if portals.get("ok", false) and int(portals.get("portals", 0)) == 6:
		passed += 1
	else:
		failed += 1
		print("FAIL map device portals")

	var enter: Dictionary = device.enter_portal()
	if enter.get("ok", false) and int(enter.get("map_tier", 0)) == 2:
		passed += 1
	else:
		failed += 1
		print("FAIL enter portal")

	device.on_map_success()
	if int(device.portals_remaining) == 5:
		passed += 1
	else:
		failed += 1
		print("FAIL portal consume")

	var pins: Dictionary = device.try_open_pinnacle(
		["crisis_fragment_faded", "crisis_fragment_ancient", "crisis_fragment_weathered"]
	)
	if pins.get("ok", false) and String(pins.get("encounter", "")) == "arbiter_of_ash":
		passed += 1
	else:
		failed += 1
		print("FAIL pinnacle open")

	return { "passed": passed, "failed": failed }