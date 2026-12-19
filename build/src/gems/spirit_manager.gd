extends RefCounted
class_name SpiritManager

var spirit_max: int = 0
var spirit_reserved: int = 0
var _global_support_ranks: Dictionary = {}


func set_max(max_spirit: int) -> void:
	spirit_max = maxi(0, max_spirit)
	_clamp_reserved()


func available() -> int:
	return spirit_max - spirit_reserved


func can_reserve(amount: int, support_key: String, allow_existing: bool = false) -> bool:
	if allow_existing and _global_support_ranks.has(support_key):
		return available() + int(_global_support_ranks[support_key].get("amount", 0)) >= amount
	if _global_support_ranks.has(support_key) and not allow_existing:
		return false
	return available() >= amount


func reserve(support_key: String, amount: int) -> bool:
	if amount <= 0:
		return true
	if not can_reserve(amount, support_key, _global_support_ranks.has(support_key)):
		return false
	if _global_support_ranks.has(support_key):
		spirit_reserved -= int(_global_support_ranks[support_key].get("amount", 0))
	_global_support_ranks[support_key] = { "amount": amount }
	spirit_reserved += amount
	return true


func release(support_key: String) -> void:
	if not _global_support_ranks.has(support_key):
		return
	spirit_reserved -= int(_global_support_ranks[support_key].get("amount", 0))
	_global_support_ranks.erase(support_key)


func _clamp_reserved() -> void:
	spirit_reserved = mini(spirit_reserved, spirit_max)


func to_save_dict() -> Dictionary:
	return {
		"spirit_max": spirit_max,
		"spirit_reserved": spirit_reserved,
		"support_ranks": _global_support_ranks.duplicate(true),
	}


static func from_save_dict(data: Dictionary) -> SpiritManager:
	var sm: SpiritManager = SpiritManager.new()
	sm.spirit_max = int(data.get("spirit_max", 0))
	sm.spirit_reserved = int(data.get("spirit_reserved", 0))
	sm._global_support_ranks = data.get("support_ranks", {}).duplicate(true)
	sm._clamp_reserved()
	return sm