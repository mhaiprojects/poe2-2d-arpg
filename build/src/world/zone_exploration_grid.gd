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


func seed_spawn_only(_zone_seed: int) -> void:
	var cx := COLS / 2
	var cy := ROWS / 2
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cc := cx + dx
			var rr := cy + dy
			if cc >= 2 and rr >= 2 and cc < COLS - 2 and rr < ROWS - 2:
				_explored[cell_index(cc, rr)] = 1


func seed_organic_start(zone_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = zone_seed
	var cx := COLS / 2
	var cy := ROWS / 2
	for dy in range(-5, 6):
		for dx in range(-7, 8):
			var cc := cx + dx
			var rr := cy + dy
			if cc < 2 or rr < 2 or cc >= COLS - 2 or rr >= ROWS - 2:
				continue
			if abs(dx) <= 4 + rng.randi_range(0, 2) and abs(dy) <= 3 + rng.randi_range(0, 1):
				_explored[cell_index(cc, rr)] = 1
	for arm in 4:
		var dir := Vector2i(1, 0) if arm == 0 else Vector2i(-1, 0) if arm == 1 else Vector2i(0, 1) if arm == 2 else Vector2i(0, -1)
		var c := Vector2i(cx, cy)
		for step in rng.randi_range(6, 12):
			c += dir
			if c.x < 3 or c.y < 3 or c.x >= COLS - 3 or c.y >= ROWS - 3:
				break
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var cc := c.x + ox
					var rr := c.y + oy
					if cc >= 0 and rr >= 0 and cc < COLS and rr < ROWS:
						_explored[cell_index(cc, rr)] = 1


func is_explored(col: int, row: int) -> bool:
	if col < 0 or row < 0 or col >= COLS or row >= ROWS:
		return false
	return _explored[cell_index(col, row)] == 1


## Continuous fog sample in world-cell space (u/v are 0..1 within the cell).
func fog_strength_at(col: int, row: int, u: float, v: float) -> float:
	if is_explored(col, row):
		return 0.0
	var px := float(col) + clampf(u, 0.0, 1.0)
	var py := float(row) + clampf(v, 0.0, 1.0)
	var best := 0.0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var cc := col + dx
			var rr := row + dy
			if not is_explored(cc, rr):
				continue
			var dist := Vector2(px - (float(cc) + 0.5), py - (float(rr) + 0.5)).length()
			best = maxf(best, 1.0 - dist / 2.8)
	if best > 0.02:
		return clampf(0.92 - best * 0.55, 0.12, 0.92)
	return 0.92


func explored_bytes() -> PackedByteArray:
	return _explored.duplicate()


func load_bytes(data: PackedByteArray) -> void:
	if data.size() == COLS * ROWS:
		_explored = data.duplicate()