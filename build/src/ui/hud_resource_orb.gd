extends Control
class_name HudResourceOrb

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

@export var orb_kind: String = "life"

var _frame: TextureRect
var _fill: ColorRect
var _value_label: Label
var _ratio: float = 1.0


func _ready() -> void:
	custom_minimum_size = Vector2(76, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_name := "ui_orb_%s.png" % orb_kind
	_frame = TextureRect.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.texture = _Pixel.texture(tex_name)
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var clip := Control.new()
	clip.name = "FillClip"
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.offset_left = 10
	clip.offset_top = 10
	clip.offset_right = -10
	clip.offset_bottom = -10
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	_fill = ColorRect.new()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.color = _fill_color()
	clip.add_child(_fill)
	_value_label = Label.new()
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_value_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_value_label.add_theme_font_size_override("font_size", 11)
	_value_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.9))
	_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_value_label)
	call_deferred("_relayout_fill")


func _fill_color() -> Color:
	if orb_kind == "mana":
		return Color(0.22, 0.42, 0.95, 0.92)
	return Color(0.78, 0.18, 0.14, 0.92)


func set_pool(current: float, maximum: float) -> void:
	_ratio = clampf(current / maxf(maximum, 1.0), 0.0, 1.0)
	_value_label.text = "%d/%d" % [int(current), int(maximum)]
	_relayout_fill()


func _relayout_fill() -> void:
	if _fill == null:
		return
	var parent := _fill.get_parent() as Control
	if parent == null:
		return
	var h: float = maxf(parent.size.y, 1.0)
	_fill.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_fill.offset_top = -h * _ratio
	_fill.offset_bottom = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_relayout_fill()