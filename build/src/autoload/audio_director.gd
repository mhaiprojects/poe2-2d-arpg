extends Node
## Procedural PCM SFX via AudioStreamGenerator (native + Web export).

var muted: bool = false
var last_sfx_id: String = ""
var play_counts: Dictionary = {}

const SAMPLE_RATE := 22050
const SFX_PROFILES: Dictionary = {
	"combat_hit": { "freq": 180.0, "duration": 0.06, "gain": 0.35 },
	"combat_crit": { "freq": 420.0, "duration": 0.09, "gain": 0.45 },
	"dodge_whoosh": { "freq": 90.0, "duration": 0.12, "gain": 0.25 },
	"loot_chime": { "freq": 880.0, "duration": 0.14, "gain": 0.3 },
	"level_up": { "freq": 523.0, "duration": 0.22, "gain": 0.4 },
	"weapon_swap": { "freq": 300.0, "duration": 0.05, "gain": 0.28 },
	"charm_trigger": { "freq": 660.0, "duration": 0.1, "gain": 0.32 },
}


func set_muted(value: bool) -> void:
	muted = value


func is_muted() -> bool:
	return muted


func toggle_muted() -> bool:
	muted = not muted
	return muted


func play_combat_hit(pitch: float = 1.0) -> void:
	_play("combat_hit", pitch)


func play_critical_hit(pitch: float = 1.0) -> void:
	_play("combat_crit", pitch)


func play_dodge_whoosh(pitch: float = 1.0) -> void:
	_play("dodge_whoosh", pitch)


func play_loot_chime(pitch: float = 1.0) -> void:
	_play("loot_chime", pitch)


func play_level_up(pitch: float = 1.0) -> void:
	_play("level_up", pitch)


func play_weapon_swap(pitch: float = 1.0) -> void:
	_play("weapon_swap", pitch)


func play_charm_trigger(pitch: float = 1.0) -> void:
	_play("charm_trigger", pitch)


func play_blip(pitch: float = 1.0) -> void:
	_play("loot_chime", pitch)


func get_play_count(sfx_id: String) -> int:
	return int(play_counts.get(sfx_id, 0))


func _play(sfx_id: String, pitch: float) -> void:
	last_sfx_id = sfx_id
	if muted:
		return
	play_counts[sfx_id] = int(play_counts.get(sfx_id, 0)) + 1
	var player := _ensure_player(sfx_id)
	if player == null:
		return
	var stream := _build_pcm_stream(sfx_id, pitch)
	player.stream = stream
	player.play()


func _ensure_player(sfx_id: String) -> AudioStreamPlayer:
	var node_name := "SfxPlayer_%s" % sfx_id
	var existing: Node = get_node_or_null(node_name)
	if existing is AudioStreamPlayer:
		return existing as AudioStreamPlayer
	if not is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = &"Master"
	add_child(p)
	return p


func _build_pcm_stream(sfx_id: String, pitch: float) -> AudioStreamWAV:
	var profile: Dictionary = SFX_PROFILES.get(sfx_id, SFX_PROFILES["combat_hit"])
	var duration := float(profile.get("duration", 0.05))
	var freq := float(profile.get("freq", 200.0)) * pitch
	var gain := float(profile.get("gain", 0.3))
	var sample_count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in sample_count:
		var t := float(i) / float(SAMPLE_RATE)
		var env := 1.0 - (t / duration)
		var sample := sin(t * freq * PI * 2.0) * gain * env
		var s16 := int(clampi(int(sample * 32767.0), -32768, 32767))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav