extends Node2D

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

var _duration: float = 0.8
var _tex: Texture2D
var _elapsed: float = 0.0
var _radius: float = 48.0
var _callback: Callable
var _kind: String = "ring"


func begin(duration: float, radius: float, on_complete: Callable, kind: String = "ring") -> void:
	_duration = duration
	_radius = radius
	_callback = on_complete
	_elapsed = 0.0
	_kind = kind
	_tex = _Pixel.texture(_Pixel.telegraph_texture_for_kind(kind))
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= _duration:
		if _callback.is_valid():
			_callback.call()
		queue_free()


func _draw() -> void:
	var alpha := clampf(1.0 - (_elapsed / _duration), 0.2, 0.85)
	if _tex != null:
		var scale := _radius / 16.0
		match _kind:
			"beam":
				draw_texture_rect(
					_tex,
					Rect2(-8 * scale, -_radius, 16 * scale, _radius * 2.0),
					false,
					Color(1, 1, 1, alpha)
				)
			"cone":
				draw_texture_rect(
					_tex,
					Rect2(-_radius * 0.8, -_radius * 0.2, _radius * 1.6, _radius * 1.2),
					false,
					Color(1, 1, 1, alpha)
				)
			_:
				draw_texture_rect(
					_tex,
					Rect2(-16 * scale, -16 * scale, 32 * scale, 32 * scale),
					false,
					Color(1, 1, 1, alpha)
				)
	else:
		draw_circle(Vector2.ZERO, _radius, Color(1.0, 0.2, 0.1, alpha * 0.35))
		draw_arc(Vector2.ZERO, _radius, 0, TAU, 48, Color(1.0, 0.35, 0.1, alpha), 3.0)