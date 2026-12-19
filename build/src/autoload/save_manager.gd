extends Node
## JSON save slots with throttle for autosave.

const AUTOSAVE_MIN_SECONDS: float = 60.0
const SCHEMA_VERSION := 1
const SLOT_PRIMARY := "user://save_slot_0.json"

var _last_autosave_unix: float = 0.0
var active_session: RefCounted = null


func slot_path(slot_name: String = "primary") -> String:
	if slot_name == "primary":
		return SLOT_PRIMARY
	return "user://%s.json" % slot_name


func has_save(slot_name: String = "primary") -> bool:
	return FileAccess.file_exists(slot_path(slot_name))


func get_save_summary(slot_name: String = "primary") -> Dictionary:
	if not has_save(slot_name):
		return {}
	var text := _read_text(slot_path(slot_name))
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed
	var ch: Dictionary = d.get("character", {})
	return {
		"class_id": String(ch.get("class_id", "")),
		"level": int(ch.get("level", 1)),
		"zone_id": String(d.get("campaign", {}).get("current_zone_id", "")),
		"endgame_unlocked": bool(d.get("endgame_unlocked", false)),
	}


func bind_session(session: RefCounted) -> void:
	active_session = session


func save_session(session: RefCounted = null, slot_name: String = "primary") -> bool:
	var src: RefCounted = session if session != null else active_session
	if src == null or not src.has_method("to_save_dict"):
		return false
	var path := slot_path(slot_name)
	var json_text := JSON.stringify(src.to_save_dict(), "\t")
	return _write_text(path, json_text)


func load_session(slot_name: String = "primary", loader: RefCounted = null) -> RefCounted:
	const _PlayerSession = preload("res://src/player/player_session.gd")
	var path := slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return null
	var text := _read_text(path)
	if text.is_empty():
		return null
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var restored: RefCounted = _PlayerSession.from_save_dict(parsed as Dictionary, loader)
	if restored == null:
		return null
	active_session = restored
	_apply_session_settings(restored)
	return restored


func _apply_session_settings(session: RefCounted) -> void:
	if session == null:
		return
	if not is_inside_tree():
		return
	var audio: Node = get_node_or_null("/root/AudioDirector")
	if audio != null and audio.has_method("set_muted"):
		audio.call("set_muted", bool(session.audio_muted))


func delete_save(slot_name: String = "primary") -> void:
	var path := slot_path(slot_name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func autosave() -> void:
	var now := Time.get_unix_time_from_system()
	if now - _last_autosave_unix < AUTOSAVE_MIN_SECONDS:
		return
	_last_autosave_unix = now
	save_session()


func save_now() -> bool:
	_last_autosave_unix = Time.get_unix_time_from_system()
	return save_session()


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _write_text(path: String, body: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write %s" % path)
		return false
	f.store_string(body)
	f.flush()
	f.close()
	return true