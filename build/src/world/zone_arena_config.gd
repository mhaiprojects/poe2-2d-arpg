extends RefCounted
class_name ZoneArenaConfig

## Campaign arena world size (larger than default 1280×720 viewport for camera scroll).

const DEFAULT_ARENA_SIZE := Vector2(2560.0, 1920.0)
const LARGE_ARENA_SIZE := Vector2(3200.0, 2400.0)
const BOSS_ARENA_SIZE := Vector2(2048.0, 1536.0)


static func origin_for(size: Vector2) -> Vector2:
	return Vector2(-size.x * 0.5, -size.y * 0.5)


static func arena_size_for_zone(zone: Dictionary) -> Vector2:
	if bool(zone.get("is_boss_arena", false)):
		return BOSS_ARENA_SIZE
	var zid := String(zone.get("id", ""))
	if zid.contains("sands") or zid.contains("jungle") or zid.contains("vaal_streets"):
		return LARGE_ARENA_SIZE
	var lvl := int(zone.get("area_level", 1))
	if lvl >= 35:
		return LARGE_ARENA_SIZE
	return DEFAULT_ARENA_SIZE