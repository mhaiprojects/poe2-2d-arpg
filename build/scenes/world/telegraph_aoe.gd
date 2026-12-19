extends Node2D

var _duration: float = 0.8
var _elapsed: float = 0.0
var _radius: float = 48.0
var _callback: Callable


func begin(duration: float, radius: float, on_complete: Callable) -> void:
	_duration = duration
	_radius = radius
	_callback = on_complete
	_elapsed = 0.0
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
	var fill := Color(1.0, 0.2, 0.1, alpha * 0.35)
	var ring := Color(1.0, 0.35, 0.1, alpha)
	draw_circle(Vector2.ZERO, _radius, fill)
	draw_arc(Vector2.ZERO, _radius, 0, TAU, 48, ring, 3.0)