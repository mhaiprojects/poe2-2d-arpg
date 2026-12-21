extends RefCounted
class_name ZoneMapDrawing

const _GridClass = preload("res://src/world/zone_exploration_grid.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")

const WALL_MARGIN_CELLS := 2

const LEGEND: Array[Dictionary] = [
	{ "label": "Explored terrain", "color": Color(0.42, 0.52, 0.4, 0.95) },
	{ "label": "Soft fog edge", "color": Color(0.08, 0.1, 0.14, 0.72) },
	{ "label": "Arena wall", "color": Color(0.18, 0.2, 0.26, 0.98) },
	{ "label": "You (pin)", "color": Color(0.95, 0.92, 0.55) },
	{ "label": "Waypoint / vendor", "color": Color(0.35, 0.85, 0.95) },
	{ "label": "Boss / exit", "color": Color(0.75, 0.35, 0.85) },
]


static func is_walkable(col: int, row: int, cols: int, rows: int) -> bool:
	return (
		col >= WALL_MARGIN_CELLS
		and col < cols - WALL_MARGIN_CELLS
		and row >= WALL_MARGIN_CELLS
		and row < rows - WALL_MARGIN_CELLS
	)


static func terrain_outline_points(cols: int, rows: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for row in rows:
		for col in cols:
			if not is_walkable(col, row, cols, rows):
				continue
			var edge := false
			for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if not is_walkable(col + d.x, row + d.y, cols, rows):
					edge = true
					break
			if edge:
				pts.append(Vector2(col + 0.5, row + 0.5))
	return _convex_hull(pts)


static func draw_terrain_map(
	canvas: CanvasItem,
	map_rect: Rect2,
	zone_id: String,
	draw_legend: bool,
	icon_scale: float = 1.0,
	draw_poi_labels: bool = true
) -> void:
	var grid: RefCounted = ZoneMapRegistry.get_grid(zone_id)
	if grid == null:
		canvas.draw_rect(map_rect, Color(0.05, 0.06, 0.09, 0.94), true)
		return
	var cols: int = _GridClass.COLS
	var rows: int = _GridClass.ROWS
	var inner := map_rect.grow(-8.0)
	var origin := inner.position
	var cw := inner.size.x / float(cols)
	var ch := inner.size.y / float(rows)
	canvas.draw_rect(inner, Color(0.04, 0.05, 0.08, 0.96), true)
	var basemap := _Pixel.texture(_Pixel.zone_basemap_for_zone(zone_id))
	if basemap != null:
		canvas.draw_texture_rect(basemap, inner, false)
	var zone_seed := hash(zone_id)
	_draw_subcell_fog(canvas, inner, cols, rows, grid, cw, ch)
	for row in rows:
		for col in cols:
			if not is_walkable(col, row, cols, rows):
				continue
			var explored: bool = grid.call("is_explored", col, row)
			var inset_explored := 0.04
			var cell_rect := Rect2(
				origin + Vector2(col * cw, row * ch),
				Vector2(cw, ch)
			)
			if not explored:
				continue
			var r := Rect2(
				cell_rect.position + Vector2(cw * inset_explored, ch * inset_explored),
				cell_rect.size * (1.0 - inset_explored * 2.0)
			)
			if _fogged_neighbor(grid, col, row, cols, rows):
				_draw_soft_fog_cell(canvas, r)
	for row in rows:
		for col in cols:
			if not is_walkable(col, row, cols, rows):
				continue
			if grid.call("is_explored", col, row):
				continue
			var fog_s := _fog_corner_strength(grid, col, row, cols, rows)
			if fog_s < 0.25:
				var wr := Rect2(origin + Vector2(col * cw, row * ch), Vector2(cw, ch))
				canvas.draw_rect(wr, Color(0.06, 0.05, 0.07, 0.88), true)
	_draw_terrain_outline(canvas, inner, cols, rows, grid, zone_id)
	_draw_pois(canvas, inner, cols, rows, zone_id, icon_scale, draw_poi_labels)
	_draw_player_marker(canvas, inner, cols, rows, grid, icon_scale)
	if draw_legend:
		_draw_legend(canvas, map_rect)


static func _draw_terrain_outline(
	canvas: CanvasItem,
	inner: Rect2,
	cols: int,
	rows: int,
	grid: RefCounted,
	_zone_id: String
) -> void:
	var cw := inner.size.x / float(cols)
	var ch := inner.size.y / float(rows)
	var segments: PackedVector2Array = PackedVector2Array()
	for row in rows:
		for col in cols:
			if not is_walkable(col, row, cols, rows):
				continue
			var explored: bool = grid.call("is_explored", col, row)
			var x0 := inner.position.x + col * cw
			var y0 := inner.position.y + row * ch
			var x1 := x0 + cw
			var y1 := y0 + ch
			if row == 0 or not is_walkable(col, row - 1, cols, rows) or not grid.call("is_explored", col, row - 1):
				_append_edge(segments, Vector2(x0, y0), Vector2(x1, y0), explored)
			if row >= rows - 1 or not is_walkable(col, row + 1, cols, rows) or not grid.call("is_explored", col, row + 1):
				_append_edge(segments, Vector2(x0, y1), Vector2(x1, y1), explored)
			if col == 0 or not is_walkable(col - 1, row, cols, rows) or not grid.call("is_explored", col - 1, row):
				_append_edge(segments, Vector2(x0, y0), Vector2(x0, y1), explored)
			if col >= cols - 1 or not is_walkable(col + 1, row, cols, rows) or not grid.call("is_explored", col + 1, row):
				_append_edge(segments, Vector2(x1, y0), Vector2(x1, y1), explored)
	for i in range(0, segments.size(), 4):
		var a: Vector2 = segments[i]
		var b: Vector2 = segments[i + 1]
		var lit: bool = segments[i + 2].x > 0.5
		var line_col: Color = Color(0.85, 0.75, 0.45, 0.72) if lit else Color(0.25, 0.28, 0.34, 0.45)
		canvas.draw_line(a, b, line_col, 2.0 if lit else 1.2)


static func _terrain_tex_for_cell(col: int, row: int, zone_seed: int) -> String:
	var n := sin(col * 0.41 + row * 0.27 + zone_seed * 0.02) + cos(col * 0.17 - row * 0.33)
	if n < -0.9:
		return "tile_water.png"
	if abs(col - _GridClass.COLS / 2) <= 1 or abs(row - _GridClass.ROWS / 2) <= 1:
		return "tile_path.png"
	if n > 0.8:
		return "tile_dirt.png"
	if n > 0.2:
		return "tile_grass.png"
	return "tile_stone_floor.png"


static func _fog_corner_strength(grid: RefCounted, col: int, row: int, cols: int, rows: int) -> float:
	if grid.call("is_explored", col, row):
		return 0.0
	var best := 0.0
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var nc := col + d.x
		var nr := row + d.y
		if not is_walkable(nc, nr, cols, rows):
			continue
		if grid.call("is_explored", nc, nr):
			best = maxf(best, 1.0)
	for d2: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var nc2 := col + d2.x
		var nr2 := row + d2.y
		if is_walkable(nc2, nr2, cols, rows) and grid.call("is_explored", nc2, nr2):
			best = maxf(best, 0.55)
	return best


static func _draw_soft_fog_cell(canvas: CanvasItem, cell: Rect2) -> void:
	var layers := 4
	for i in layers:
		var t := float(i) / float(layers)
		var inset := cell.grow(-cell.size.x * (0.08 + t * 0.14))
		var a := lerpf(0.42, 0.12, t)
		canvas.draw_rect(inset, Color(0.02, 0.03, 0.05, a), true)


static func _draw_subcell_fog(
	canvas: CanvasItem,
	inner: Rect2,
	cols: int,
	rows: int,
	grid: RefCounted,
	cw: float,
	ch: float
) -> void:
	const SUB := 4
	var origin := inner.position
	for row in rows:
		for col in cols:
			if not is_walkable(col, row, cols, rows):
				continue
			for sy in SUB:
				for sx in SUB:
					var u := (float(sx) + 0.5) / float(SUB)
					var v := (float(sy) + 0.5) / float(SUB)
					if not grid.has_method("fog_strength_at"):
						continue
					var fog_a: float = grid.call("fog_strength_at", col, row, u, v)
					if fog_a < 0.04:
						continue
					var sub_rect := Rect2(
						origin + Vector2(col * cw + cw * float(sx) / float(SUB), row * ch + ch * float(sy) / float(SUB)),
						Vector2(cw / float(SUB) + 0.5, ch / float(SUB) + 0.5)
					)
					canvas.draw_rect(sub_rect, Color(0.02, 0.03, 0.05, fog_a), true)


static func _fogged_neighbor(grid: RefCounted, col: int, row: int, cols: int, rows: int) -> bool:
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var nc := col + d.x
		var nr := row + d.y
		if not is_walkable(nc, nr, cols, rows):
			continue
		if not grid.call("is_explored", nc, nr):
			return true
	return false


static func _append_edge(segments: PackedVector2Array, a: Vector2, b: Vector2, explored: bool) -> void:
	segments.append(a)
	segments.append(b)
	segments.append(Vector2(1.0 if explored else 0.0, 0.0))
	segments.append(Vector2.ZERO)


static func _convex_hull(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var sorted: Array = points.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		if a.x == b.x:
			return a.y < b.y
		return a.x < b.x
	)
	var lower: PackedVector2Array = PackedVector2Array()
	for p: Variant in sorted:
		var pt: Vector2 = p
		while lower.size() >= 2 and _cross(lower[lower.size() - 2], lower[lower.size() - 1], pt) <= 0:
			lower.resize(lower.size() - 1)
		lower.append(pt)
	var upper: PackedVector2Array = PackedVector2Array()
	for i in range(sorted.size() - 1, -1, -1):
		var pt: Vector2 = sorted[i]
		while upper.size() >= 2 and _cross(upper[upper.size() - 2], upper[upper.size() - 1], pt) <= 0:
			upper.resize(upper.size() - 1)
		upper.append(pt)
	var out := PackedVector2Array()
	for i in range(1, lower.size()):
		out.append(lower[i])
	for i in range(1, upper.size()):
		out.append(upper[i])
	return out


static func _cross(o: Vector2, a: Vector2, b: Vector2) -> float:
	return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)


static func _draw_pois(
	canvas: CanvasItem,
	inner: Rect2,
	cols: int,
	rows: int,
	zone_id: String,
	icon_scale: float,
	draw_labels: bool = true
) -> void:
	var cw := inner.size.x / float(cols)
	var ch := inner.size.y / float(rows)
	var pois: Array = ZoneMapRegistry.get_pois(zone_id)
	var grid: RefCounted = ZoneMapRegistry.get_grid(zone_id)
	var idx := 0
	for poi: Variant in pois:
		var pd: Dictionary = poi
		var wp: Vector2 = pd.get("world_pos", Vector2.ZERO)
		var cell: Vector2i = grid.call("world_to_cell", wp, ZoneMapRegistry.arena_origin, ZoneMapRegistry.arena_size)
		if not is_walkable(cell.x, cell.y, cols, rows):
			continue
		var px := inner.position + Vector2((cell.x + 0.5) * cw, (cell.y + 0.5) * ch)
		var icon := String(pd.get("icon", ""))
		var tex := _Pixel.texture(icon) if not icon.is_empty() else null
		var sz := 14.0 * icon_scale
		if tex != null:
			canvas.draw_texture_rect(tex, Rect2(px - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false)
		else:
			canvas.draw_circle(px, 5.0 * icon_scale, _poi_fallback_color(String(pd.get("type", ""))))
		var label := String(pd.get("label", ""))
		if label.is_empty() or not draw_labels:
			idx += 1
			continue
		var label_ofs := poi_label_offset(idx)
		canvas.draw_string(
			ThemeDB.fallback_font,
			px + label_ofs,
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			int(12 * icon_scale),
			Color(0.96, 0.94, 0.86)
		)
		idx += 1


static func poi_label_offset(idx: int) -> Vector2:
	var ring := int(idx / 4) + 1
	var angle := (idx % 4) * PI * 0.5 + 0.2
	return Vector2(cos(angle), sin(angle)) * (12.0 + ring * 8.0)


static func _poi_fallback_color(t: String) -> Color:
	match t:
		"boss":
			return Color(0.75, 0.2, 0.85)
		"waypoint":
			return Color(0.35, 0.85, 0.95)
		"exit":
			return Color(0.45, 0.95, 1.0)
		"shrine":
			return Color(0.4, 0.9, 0.55)
		"strongbox":
			return Color(0.95, 0.7, 0.25)
		"vendor":
			return Color(0.95, 0.8, 0.35)
		_:
			return Color.WHITE


static func _draw_player_marker(
	canvas: CanvasItem,
	inner: Rect2,
	cols: int,
	rows: int,
	grid: RefCounted,
	icon_scale: float
) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var player := tree.get_first_node_in_group("player")
	if player == null:
		return
	var cw := inner.size.x / float(cols)
	var ch := inner.size.y / float(rows)
	var pc: Vector2i = grid.call(
		"world_to_cell",
		player.global_position,
		ZoneMapRegistry.arena_origin,
		ZoneMapRegistry.arena_size
	)
	var pp := inner.position + Vector2((pc.x + 0.5) * cw, (pc.y + 0.5) * ch)
	var tex := _Pixel.texture("map_player_pin.png")
	var sz := 16.0 * icon_scale
	if tex != null:
		canvas.draw_texture_rect(tex, Rect2(pp - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false)
	else:
		canvas.draw_circle(pp, 6.0 * icon_scale, Color(0.95, 0.92, 0.55))
		canvas.draw_circle(pp, 7.0 * icon_scale, Color.WHITE, false, 1.0)


static func _draw_legend(canvas: CanvasItem, map_rect: Rect2) -> void:
	var box_h := 14.0 * LEGEND.size() + 24.0
	var box := Rect2(map_rect.end.x - minf(240.0, map_rect.size.x * 0.42) - 8, map_rect.end.y - box_h - 10, minf(240.0, map_rect.size.x * 0.42), box_h)
	canvas.draw_rect(box, Color(0.04, 0.05, 0.08, 0.92), true)
	canvas.draw_rect(box, Color(0.55, 0.45, 0.28, 0.85), false, 2)
	canvas.draw_string(ThemeDB.fallback_font, box.position + Vector2(10, 18), "Map legend", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.82, 0.55))
	var y := box.position.y + 32.0
	for entry: Dictionary in LEGEND:
		canvas.draw_rect(Rect2(box.position.x + 10, y - 9, 14, 14), entry["color"], true)
		canvas.draw_string(ThemeDB.fallback_font, Vector2(box.position.x + 30, y + 2), String(entry["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.88, 0.86, 0.78))
		y += 14.0