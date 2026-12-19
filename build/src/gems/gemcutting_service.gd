extends RefCounted
class_name GemcuttingService

const _Loader = preload("res://src/data/data_pack_loader.gd")

const UNCUT_SKILL_BASE := "uncut_skill_gem"
const UNCUT_SUPPORT_BASE := "uncut_support_gem"
const UNCUT_SPIRIT_BASE := "uncut_spirit_gem"

var loader: RefCounted


func _init(p_loader: RefCounted = null) -> void:
	loader = p_loader if p_loader != null else _Loader.new()
	if not loader.loaded:
		loader.load_all()


static func is_uncut_item(item: RefCounted) -> bool:
	if item == null:
		return false
	var bid := String(item.base_id)
	return bid in [UNCUT_SKILL_BASE, UNCUT_SUPPORT_BASE, UNCUT_SPIRIT_BASE]


static func uncut_kind(item: RefCounted) -> String:
	if item == null:
		return ""
	match String(item.base_id):
		UNCUT_SKILL_BASE:
			return "skill"
		UNCUT_SUPPORT_BASE:
			return "support"
		UNCUT_SPIRIT_BASE:
			return "spirit"
		_:
			return ""


func eligible_targets(item: RefCounted) -> Array[String]:
	var kind := uncut_kind(item)
	var out: Array[String] = []
	match kind:
		"skill":
			for gid: Variant in loader.skill_gems_by_id:
				if _gem_level_ok(String(gid), item.ilvl):
					out.append(String(gid))
		"support":
			for gid: Variant in loader.support_gems_by_id:
				if _gem_level_ok(String(gid), item.ilvl):
					out.append(String(gid))
		"spirit":
			for gid: Variant in loader.spirit_gems_by_id:
				out.append(String(gid))
	return out


func carve_uncut(item: RefCounted, target_gem_id: String) -> Dictionary:
	if not is_uncut_item(item):
		return { "ok": false, "reason": "not_uncut" }
	var kind := uncut_kind(item)
	var valid := eligible_targets(item)
	if not valid.has(target_gem_id):
		return { "ok": false, "reason": "ineligible" }
	return {
		"ok": true,
		"gem_kind": kind,
		"gem_id": target_gem_id,
		"gem_level": _level_from_ilvl(item.ilvl),
		"consumes_item": true,
	}


func upgrade_gem_level(current_level: int, uncut: RefCounted) -> Dictionary:
	if not is_uncut_item(uncut):
		return { "ok": false }
	var cap := _level_from_ilvl(uncut.ilvl)
	if current_level >= cap:
		return { "ok": false, "reason": "at_cap" }
	return { "ok": true, "new_level": current_level + 1, "consumes_item": true }


func _level_from_ilvl(ilvl: int) -> int:
	return clampi(1 + ilvl / 10, 1, 20)


func _gem_level_ok(_gem_id: String, ilvl: int) -> bool:
	return ilvl >= 1