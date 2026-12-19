extends RefCounted
class_name DodgeRoll

const IFRAME_FRACTION := 529.0 / 1000.0
const DISPLACEMENT_METRES := 4.6


static func iframe_duration_seconds(roll_duration: float) -> float:
	return roll_duration * IFRAME_FRACTION


static func is_iframe_active(elapsed_in_roll: float, roll_duration: float) -> bool:
	return elapsed_in_roll <= iframe_duration_seconds(roll_duration)