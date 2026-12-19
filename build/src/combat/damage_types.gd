extends RefCounted
class_name DamageTypes

enum Type { PHYSICAL, FIRE, COLD, LIGHTNING, CHAOS }

const ORDER: Array[Type] = [Type.PHYSICAL, Type.FIRE, Type.COLD, Type.LIGHTNING, Type.CHAOS]

const KEY_TO_TYPE: Dictionary = {
	"physical": Type.PHYSICAL,
	"fire": Type.FIRE,
	"cold": Type.COLD,
	"lightning": Type.LIGHTNING,
	"chaos": Type.CHAOS,
}

const TYPE_TO_KEY: Array[String] = ["physical", "fire", "cold", "lightning", "chaos"]


static func key_for(type: Type) -> String:
	return TYPE_TO_KEY[type]