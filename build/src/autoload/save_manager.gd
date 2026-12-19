extends Node
## Autosave throttle and slot I/O (MVP stub).

const AUTOSAVE_MIN_SECONDS: float = 60.0
var _last_autosave_unix: float = 0.0


func autosave() -> void:
	var now := Time.get_unix_time_from_system()
	if now - _last_autosave_unix < AUTOSAVE_MIN_SECONDS:
		return
	_last_autosave_unix = now
	# Persist to user://save_slot_0.json in later slices.