extends RefCounted
class_name SpriteSheetAnim

## Build SpriteFrames from a horizontal strip or a rows×cols sheet (nearest-neighbour).


static func horizontal_strip(tex: Texture2D, frame_w: int, frame_h: int, anim_name: String = "default") -> SpriteFrames:
	var frames := SpriteFrames.new()
	if tex == null:
		return frames
	var size := tex.get_size()
	var count := int(size.x / float(frame_w))
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, 8.0)
	frames.set_animation_loop(anim_name, true)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * frame_w, 0, frame_w, frame_h)
		frames.add_frame(anim_name, at)
	return frames


static func grid_sheet(
	tex: Texture2D,
	frame_w: int,
	frame_h: int,
	row_anim_names: PackedStringArray,
	fps: float = 7.0
) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if tex == null:
		return frames
	for row in row_anim_names.size():
		var anim := String(row_anim_names[row])
		if not frames.has_animation(anim):
			frames.add_animation(anim)
		frames.set_animation_speed(anim, fps)
		var oneshot := anim in ["attack", "cast", "hit", "death"]
		frames.set_animation_loop(anim, not oneshot)
		for col in 4:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(col * frame_w, row * frame_h, frame_w, frame_h)
			frames.add_frame(anim, at)
	return frames