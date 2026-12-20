extends Node2D

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

var _text: String = ""
var _ttl: float = 0.8
var _elapsed: float = 0.0
var _crit: bool = false
var _font_tex: Texture2D


func setup(amount: float, crit: bool = false) -> void:
	_text = str(int(round(amount)))
	_crit = crit
	_font_tex = _Pixel.texture("ui_bitmap_font.png")
	if crit:
		modulate = Color(1.0, 0.85, 0.2)
	else:
		modulate = Color(1.0, 0.55, 0.45)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	position.y -= 42.0 * delta
	modulate.a = 1.0 - (_elapsed / _ttl)
	if _elapsed >= _ttl:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _font_tex == null or _text.is_empty():
		var font := ThemeDB.fallback_font
		var size := 16 if _crit else 14
		draw_string(font, Vector2(-12, 0), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		return
	var digit_w := 8.0
	var digit_h := 8.0
	var scale_v := 2.0 if _crit else 1.75
	var total_w := _text.length() * digit_w * scale_v
	var x0 := -total_w * 0.5
	for i in _text.length():
		var ch := _text[i]
		if not ch.is_valid_int():
			continue
		var d := int(ch)
		var src := Rect2(d * digit_w, 0, digit_w, digit_h)
		var dst := Rect2(x0 + i * digit_w * scale_v, -digit_h * scale_v, digit_w * scale_v, digit_h * scale_v)
		draw_texture_rect_region(_font_tex, dst, src, modulate)