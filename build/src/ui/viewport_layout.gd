extends Node
## Web/mobile viewport: reduce portrait letterboxing without skewing anchored UI.

const DESIGN := Vector2(1280.0, 720.0)


func _ready() -> void:
	if not get_tree().root.size_changed.is_connected(_apply_layout):
		get_tree().root.size_changed.connect(_apply_layout)
	call_deferred("_apply_layout")


func _apply_layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 8.0 or vp.y < 8.0:
		return
	var portrait := vp.y > vp.x
	var win := get_window()
	if win == null:
		return
	if portrait and (OS.has_feature("web") or MobileInput.is_touch_ui_active()):
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	else:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_fit_backdrop(vp)


func _fit_backdrop(_vp: Vector2) -> void:
	var backdrop := get_tree().root.get_node_or_null("ViewportBackdrop")
	if backdrop is ColorRect:
		(backdrop as ColorRect).set_anchors_preset(Control.PRESET_FULL_RECT)


static func ui_safe_margins() -> Vector4:
	var vp := DisplayServer.window_get_size()
	if vp.x < 1 or vp.y < 1:
		return Vector4(12, 12, 12, 12)
	var portrait := vp.y > vp.x
	if portrait:
		return Vector4(10, 48, 10, 96)
	return Vector4(12, 12, 12, 72)