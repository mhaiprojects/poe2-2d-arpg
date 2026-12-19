extends RefCounted
class_name TestGemsRunesCharmsPinnacles

const _Loader = preload("res://src/data/data_pack_loader.gd")
const _Session = preload("res://src/player/player_session.gd")
const _Factory = preload("res://src/items/item_factory.gd")
const _Craft = preload("res://src/crafting/crafting_engine.gd")
const _Loot = preload("res://src/loot/loot_generator.gd")
const _GemCut = preload("res://src/gems/gemcutting_service.gd")
const _GemHost = preload("res://src/gems/gem_host.gd")
const _Spirit = preload("res://src/gems/spirit_manager.gd")
const _Flask = preload("res://src/items/flask_charm_runtime.gd")
const _Pinnacles = preload("res://src/endgame/pinnacle_bosses.gd")
const _Audio = preload("res://src/autoload/audio_director.gd")
const _Item = preload("res://src/items/item_instance.gd")


func run() -> Dictionary:
	var passed := 0
	var failed := 0
	var loader: RefCounted = _Loader.new()
	loader.load_all()
	_GemHost.register_support_defs(loader.support_gems_by_id)

	var checks: Array[String] = [
		"uncut_gemcutting",
		"spirit_meta_gems",
		"runes_socket_craft",
		"salvage_disenchant",
		"charms_auto",
		"keystones",
		"uniques_count",
		"pinnacle_bosses",
		"audio_sfx_mute",
	]
	for name: String in checks:
		var ok := false
		match name:
			"uncut_gemcutting":
				ok = _test_uncut(loader)
			"spirit_meta_gems":
				ok = _test_spirit_meta(loader)
			"runes_socket_craft":
				ok = _test_runes_craft(loader)
			"salvage_disenchant":
				ok = _test_salvage(loader)
			"charms_auto":
				ok = _test_charms(loader)
			"keystones":
				ok = _test_keystones(loader)
			"uniques_count":
				ok = _test_uniques(loader)
			"pinnacle_bosses":
				ok = _test_pinnacles(loader)
			"audio_sfx_mute":
				ok = _test_audio()
			_:
				ok = false
		if ok:
			passed += 1
		else:
			failed += 1
			print("FAIL gems/runes suite %s" % name)
	return { "passed": passed, "failed": failed }


func _test_uncut(loader: RefCounted) -> bool:
	var loot: RefCounted = _Loot.new(loader, 2024)
	var found := false
	for _i in 80:
		var bundle: Dictionary = loot.roll_kill_loot(40, 0)
		for item: Variant in bundle.get("items", []):
			if item != null and _GemCut.is_uncut_item(item):
				found = true
				var cut: RefCounted = _GemCut.new(loader)
				var targets: Array = cut.eligible_targets(item)
				if targets.is_empty():
					return false
				var carved: Dictionary = cut.carve_uncut(item, String(targets[0]))
				if not carved.get("ok", false):
					return false
				break
		if found:
			break
	if not found:
		var uncut: RefCounted = _Factory.from_base(loader, "uncut_skill_gem", 35)
		var cut2: RefCounted = _GemCut.new(loader)
		var res: Dictionary = cut2.carve_uncut(uncut, "heavy_strike")
		if not res.get("ok", false):
			return false
	var up: RefCounted = _GemCut.new(loader)
	var spirit_uncut: RefCounted = _Factory.from_base(loader, "uncut_spirit_gem", 50)
	return up.upgrade_gem_level(3, spirit_uncut).get("ok", false)


func _test_spirit_meta(loader: RefCounted) -> bool:
	var spirit: RefCounted = _Spirit.new()
	spirit.set_max(100)
	var host: RefCounted = _GemHost.new("spark", spirit)
	if not host.link_support(loader.support_gems_by_id["cast_on_freeze"]):
		return false
	if spirit.available() > 85:
		return false
	var fired := false
	for _i in 3:
		var evt: Dictionary = host.on_combat_trigger("freeze")
		if evt.get("fired", false):
			fired = true
			break
	return fired


func _test_runes_craft(loader: RefCounted) -> bool:
	var craft: RefCounted = _Craft.new(loader, 3030)
	var item: RefCounted = _Factory.from_base(loader, "iron_sword", 30)
	if not craft.apply_currency(item, "artificers_orb").get("ok", false):
		return false
	if not item.socket_rune_or_core(loader, "lesser_rune_of_fury"):
		return false
	var stats: Dictionary = item.collect_stats(loader)
	if float(stats.get("physical_damage_+%", 0.0)) < 12.0:
		return false
	craft.apply_currency(item, "orb_of_alchemy")
	var vaal: Dictionary = craft.apply_currency(item, "vaal_orb")
	return vaal.get("ok", false) and item.corrupted


func _test_salvage(loader: RefCounted) -> bool:
	var craft: RefCounted = _Craft.new(loader, 4040)
	var item: RefCounted = _Factory.from_base(loader, "plate_vest", 40)
	craft.apply_currency(item, "artificers_orb")
	item.quality = 10
	var sal: Dictionary = craft.salvage(item)
	if not sal.get("ok", false):
		return false
	var magic: RefCounted = _Factory.from_base(loader, "iron_ring", 20)
	craft.apply_currency(magic, "orb_of_transmutation")
	var dis: Dictionary = craft.disenchant(magic)
	return dis.get("ok", false) and dis.get("shards", {}).has("transmutation_shard")


func _test_charms(loader: RefCounted) -> bool:
	var fc: RefCounted = _Flask.new(loader)
	fc.equip_charm(0, "charm_bleed")
	fc.equip_charm(1, "charm_elemental")
	var effects: Array[Dictionary] = []
	var n: int = fc.on_player_hit_ailment("bleed", effects)
	if n < 1 or effects.is_empty():
		return false
	effects.clear()
	fc.charm_cooldown_remaining = 0.0
	n = fc.on_player_hit_ailment("shock", effects)
	return n >= 1


func _test_keystones(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 5050)
	for kid: String in [
		"keystone_chaos_inoculation",
		"keystone_resolute_technique",
		"keystone_eldritch_battery",
		"keystone_giants_blood",
	]:
		if not session.passives.allocate(kid):
			return false
	var stats: Dictionary = session.passives.aggregated_stats()
	return (
		float(stats.get("chaos_inoculation", 0.0)) > 0.0
		and float(stats.get("resolute_technique", 0.0)) > 0.0
		and float(stats.get("eldritch_battery", 0.0)) > 0.0
		and float(stats.get("giants_blood", 0.0)) > 0.0
	)


func _test_uniques(loader: RefCounted) -> bool:
	return loader.uniques_by_id.size() >= 16


func _test_pinnacles(loader: RefCounted) -> bool:
	var session: RefCounted = _Session.create_new("warrior", loader, 6060)
	var pin: RefCounted = session.pinnacle_bosses
	if pin.all_boss_ids().size() < 5:
		return false
	var before: int = session.atlas_passives.points_available
	for bid: String in pin.all_boss_ids():
		if bid == "arbiter_of_ash":
			session.add_crisis_fragment("a")
			session.add_crisis_fragment("b")
			session.add_crisis_fragment("c")
		else:
			pin.mark_mechanic_milestone(String(pin.boss_def(bid).get("mechanic_tag", "")))
		var res: Dictionary = pin.on_defeat(bid, session)
		if not res.get("ok", false):
			return false
	return pin.defeated_count() == 5 and session.atlas_passives.points_available > before


func _test_audio() -> bool:
	var audio: Node = _Audio.new()
	audio.set_muted(false)
	audio.play_combat_hit()
	audio.play_weapon_swap()
	if audio.get_play_count("combat_hit") < 1:
		return false
	audio.set_muted(true)
	audio.play_loot_chime()
	return audio.get_play_count("loot_chime") == 0 and audio.is_muted()