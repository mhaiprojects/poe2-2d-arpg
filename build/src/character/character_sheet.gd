extends RefCounted
class_name CharacterSheet

var class_id: String = ""
var strength: int = 0
var dexterity: int = 0
var intelligence: int = 0
var max_life: float = 0.0
var max_mana: float = 0.0
var max_energy_shield: float = 0.0
var accuracy: float = 0.0
var evasion: float = 0.0


static func from_class_def(class_def: Dictionary) -> CharacterSheet:
	var s: CharacterSheet = CharacterSheet.new()
	s.class_id = String(class_def.get("id", ""))
	var stats: Dictionary = class_def.get("base_stats", {})
	s.strength = int(stats.get("strength", 0))
	s.dexterity = int(stats.get("dexterity", 0))
	s.intelligence = int(stats.get("intelligence", 0))
	s.max_life = float(stats.get("max_life", 0))
	s.max_mana = float(stats.get("max_mana", 0))
	s.max_energy_shield = float(stats.get("max_energy_shield", 0))
	s.accuracy = float(stats.get("accuracy", 0))
	s.evasion = float(stats.get("evasion", 0))
	return s


static func life_per_strength() -> int:
	return 2


static func accuracy_per_dexterity() -> int:
	return 6


static func mana_per_intelligence() -> int:
	return 2