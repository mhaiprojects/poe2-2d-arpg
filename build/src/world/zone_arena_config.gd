extends RefCounted
class_name ZoneArenaConfig

## Campaign arena world size (larger than default 1280×720 viewport for camera scroll).

const DEFAULT_ARENA_SIZE := Vector2(2560.0, 1920.0)


static func origin_for(size: Vector2) -> Vector2:
	return Vector2(-size.x * 0.5, -size.y * 0.5)