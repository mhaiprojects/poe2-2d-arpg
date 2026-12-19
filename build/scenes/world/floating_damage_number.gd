extends Node2D

var _text: String = ""
var _ttl: float = 0.8
var _elapsed: float = 0.0
var _crit: bool = false


func setup(amount: float, crit: bool = false) -> void:
	_text = str(int(round(amount)))
	_crit = crit
	if crit:
		modulate = Color(1.0, 0.85, 0.2)
	else:
		modulate = Color(1.0, 0.35, 0.35)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	position.y -= 40.0 * delta
	modulate.a = 1.0 - (_elapsed / _ttl)
	if _elapsed >= _ttl:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var size := 14
	if _crit:
		size = 16
	draw_string(font, Vector2(-12, 0), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)