extends Node
## Web/mobile viewport: reduce portrait letterboxing without skewing anchored UI.

const DESIGN := Vector2(1280.0, 720.0)
const PORTRAIT_WEB_DESIGN := Vector2(720.0, 1280.0)


func _ready() -> void:
	if not get_tree().root.size_changed.is_connected(_apply_layout):
		get_tree().root.size_changed.connect(_apply_layout)
	call_deferred("_apply_layout")


func _apply_layout() -> void:
	MobileInput._detect_touch_platform()
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 8.0 or vp.y < 8.0:
		return
	var portrait := vp.y > vp.x
	var touch_web := false
	if OS.has_feature("web"):
		touch_web = bool(
			JavaScriptBridge.eval(
				"(new URLSearchParams(window.location.search)).get('touch')==='1'",
				true
			)
		)
	var win := get_window()
	if win == null:
		return
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	# Web portrait: portrait design size + KEEP_HEIGHT fills device height (avoids ~1558px inflated internal viewport).
	if OS.has_feature("web") and portrait:
		win.content_scale_size = PORTRAIT_WEB_DESIGN
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT
	else:
		win.content_scale_size = DESIGN
		if OS.has_feature("web") or MobileInput.is_touch_ui_active() or touch_web or portrait:
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		else:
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