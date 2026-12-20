extends RefCounted
class_name ZoneExplorationGrid

const COLS := 48
const ROWS := 36

var _explored: PackedByteArray = PackedByteArray()


func _init() -> void:
	_explored.resize(COLS * ROWS)
	_explored.fill(0)


func cell_index(col: int, row: int) -> int:
	return row * COLS + col


func world_to_cell(world_pos: Vector2, arena_origin: Vector2, arena_size: Vector2) -> Vector2i:
	var local := world_pos - arena_origin
	var col := clampi(int(local.x / (arena_size.x / float(COLS))), 0, COLS - 1)
	var row := clampi(int(local.y / (arena_size.y / float(ROWS))), 0, ROWS - 1)
	return Vector2i(col, row)


func reveal_at_world(world_pos: Vector2, arena_origin: Vector2, arena_size: Vector2, radius_cells: int = 2) -> void:
	var c := world_to_cell(world_pos, arena_origin, arena_size)
	for dy in range(-radius_cells, radius_cells + 1):
		for dx in range(-radius_cells, radius_cells + 1):
			var cc := c.x + dx
			var rr := c.y + dy
			if cc < 0 or rr < 0 or cc >= COLS or rr >= ROWS:
				continue
			_explored[cell_index(cc, rr)] = 1


func reveal_all() -> void:
	_explored.fill(1)


func is_explored(col: int, row: int) -> bool:
	if col < 0 or row < 0 or col >= COLS or row >= ROWS:
		return false
	return _explored[cell_index(col, row)] == 1


func explored_bytes() -> PackedByteArray:
	return _explored.duplicate()


func load_bytes(data: PackedByteArray) -> void:
	if data.size() == COLS * ROWS:
		_explored = data.duplicate()