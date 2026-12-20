extends RefCounted
class_name ArenaTerrainAutotile

const _TerrainGen = preload("res://src/world/arena_terrain_generator.gd")

static func tile_px() -> int:
	return int(_TerrainGen.TILE_PX)


static func blend_group(kind: int) -> int:
	match kind:
		_TerrainGen.Kind.GRASS, _TerrainGen.Kind.DIRT, _TerrainGen.Kind.PATH:
			return 0
		_TerrainGen.Kind.STONE, _TerrainGen.Kind.CLIFF:
			return 1
		_TerrainGen.Kind.WATER:
			return 2
		_:
			return 3


static func neighbor_mask(
	cells: PackedInt32Array,
	tw: int,
	th: int,
	x: int,
	y: int,
	kind: int
) -> int:
	var g := blend_group(kind)
	var mask := 0
	if blend_group(_TerrainGen.cell_kind(cells, tw, x, y - 1)) != g:
		mask |= 1
	if blend_group(_TerrainGen.cell_kind(cells, tw, x + 1, y)) != g:
		mask |= 2
	if blend_group(_TerrainGen.cell_kind(cells, tw, x, y + 1)) != g:
		mask |= 4
	if blend_group(_TerrainGen.cell_kind(cells, tw, x - 1, y)) != g:
		mask |= 8
	return mask


static func atlas_texture_name(base_tile_name: String) -> String:
	return base_tile_name.replace(".png", "_atlas.png")


static func region_for_mask(mask: int) -> Rect2:
	var col := mask % 4
	var row := int(mask / 4)
	var px := tile_px()
	return Rect2(col * px, row * px, px, px)