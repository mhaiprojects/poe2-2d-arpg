extends RefCounted
class_name PixelUiTheme

const _Pixel = preload("res://src/art/pixel_art_loader.gd")


static func apply(root: Node) -> void:
	var tex := _Pixel.texture("ui_panel_corner.png")
	if tex == null:
		return
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4
	sb.texture_margin_top = 4
	sb.texture_margin_right = 4
	sb.texture_margin_bottom = 4
	sb.modulate_color = Color(0.92, 0.9, 0.82)
	var theme := Theme.new()
	theme.set_stylebox("panel", "Panel", sb)
	theme.set_stylebox("panel", "PanelContainer", sb)
	theme.set_color("font_color", "Label", Color(0.92, 0.88, 0.72))
	theme.set_color("font_color", "Button", Color(0.95, 0.9, 0.75))
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(0.12, 0.14, 0.2, 0.95)
	btn.border_color = Color(0.55, 0.45, 0.28)
	btn.set_border_width_all(2)
	btn.set_corner_radius_all(0)
	theme.set_stylebox("normal", "Button", btn)
	if root is Control:
		(root as Control).theme = theme
	for child in root.get_children():
		if child is Control:
			(child as Control).theme = theme