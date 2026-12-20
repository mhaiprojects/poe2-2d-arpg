extends Camera2D

const _PanMax := 220.0


func _process(_delta: float) -> void:
	if TouchWorldNav == null:
		return
	var off: Vector2 = TouchWorldNav.camera_pan_offset
	if off.length_squared() > 1.0:
		position = off.limit_length(_PanMax)
	else:
		position = Vector2.ZERO