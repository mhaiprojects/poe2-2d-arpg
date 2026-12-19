extends RefCounted
class_name MonsterStats

const _PackLoader = preload("res://src/data/data_pack_loader.gd")


static func life_for(monster_def: Dictionary, area_level: int, loader: RefCounted) -> float:
	if monster_def.get("is_boss", false):
		return float(monster_def.get("base_life", 1000.0))
	var curve: Dictionary = loader.monster_level_curve.get("standard", {})
	var base := float(curve.get("life_base", 40))
	var per := float(curve.get("life_per_level", 18))
	var mult := float(monster_def.get("base_stats", {}).get("life_mult", 1.0))
	return (base + per * float(area_level)) * mult


static func damage_for(monster_def: Dictionary, area_level: int, loader: RefCounted) -> float:
	if monster_def.has("base_damage"):
		var bd: Dictionary = monster_def.get("base_damage", {})
		var total := 0.0
		for k in bd.keys():
			var band: Dictionary = bd[k]
			total += (float(band.get("min", 0)) + float(band.get("max", 0))) * 0.5
		return total
	var curve: Dictionary = loader.monster_level_curve.get("standard", {})
	var base := float(curve.get("damage_base", 5))
	var per := float(curve.get("damage_per_level", 2.5))
	var mult := float(monster_def.get("base_stats", {}).get("damage_mult", 1.0))
	return (base + per * float(area_level)) * mult