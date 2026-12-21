extends Node2D
class_name ProceduralArenaRenderer

const _BiomePalettes = preload("res://src/world/biome_palettes.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")
const _TerrainGen = preload("res://src/world/arena_terrain_generator.gd")
const _Autotile = preload("res://src/world/arena_terrain_autotile.gd")

@export var biome_id: String = "ogham_dark_gothic"
@export var arena_size: Vector2 = Vector2(2560, 1920)

var _palette: Dictionary = {}
var _seed: int = 1
var _tile_map: Dictionary = {}

var _macro_root: Node2D
var _tiles_root: Node2D
var _props_root: Node2D
var _water_root: Node2D

const FLOOR_TILE_OVERLAP := 1.08
const FLOOR_MACRO_PX := 128
const FLOOR_MACRO_RENDER_PX := 256
const FLOOR_DETAIL_INTERIOR_SKIP := true


func setup(biome: String, rng_seed: int = 1) -> void:
	biome_id = biome
	_seed = rng_seed
	_palette = _BiomePalettes.get_palette(biome_id)
	_tile_map = _TerrainGen.generate(arena_size, rng_seed, biome_id)
	_rebuild_visuals()


func get_terrain_kind_at_local(local_pos: Vector2) -> int:
	var tw: int = int(_tile_map.get("tw", 0))
	var th: int = int(_tile_map.get("th", 0))
	var cells: PackedInt32Array = _tile_map.get("cells", PackedInt32Array())
	if tw <= 0 or cells.is_empty():
		return _TerrainGen.Kind.GRASS
	var tx := clampi(int(local_pos.x / _TerrainGen.TILE_PX), 0, tw - 1)
	var ty := clampi(int(local_pos.y / _TerrainGen.TILE_PX), 0, th - 1)
	return _TerrainGen.cell_kind(cells, tw, tx, ty)


func _rebuild_visuals() -> void:
	for child in [ _macro_root, _tiles_root, _props_root, _water_root ]:
		if child != null:
			child.queue_free()
	_macro_root = Node2D.new()
	_macro_root.name = "MacroFloor"
	add_child(_macro_root)
	_tiles_root = Node2D.new()
	_tiles_root.name = "FloorTiles"
	add_child(_tiles_root)
	_props_root = Node2D.new()
	_props_root.name = "Props"
	add_child(_props_root)
	_water_root = Node2D.new()
	_water_root.name = "Water"
	add_child(_water_root)
	_build_macro_floor_underlay()
	_build_terrain_tiles()
	_build_props()
	_build_water_shimmer()


func _build_macro_floor_underlay() -> void:
	var tw: int = int(_tile_map.get("tw", 0))
	var th: int = int(_tile_map.get("th", 0))
	var cells: PackedInt32Array = _tile_map.get("cells", PackedInt32Array())
	if tw <= 0 or cells.is_empty():
		return
	var tile := _TerrainGen.TILE_PX
	var macro_tex_name := _Pixel.floor_macro_for_biome(biome_id)
	var macro_tex := _Pixel.texture(macro_tex_name)
	if macro_tex == null:
		return
	var pts: Array = []
	var macro_px := FLOOR_MACRO_RENDER_PX
	var step := maxi(1, macro_px / tile / 2)
	for y in range(0, th, step):
		for x in range(0, tw, step):
			var cx := x + step / 2
			var cy := y + step / 2
			if cx >= tw or cy >= th:
				continue
			var kind: int = cells[cy * tw + cx]
			if kind == _TerrainGen.Kind.EMPTY or kind == _TerrainGen.Kind.WATER or kind == _TerrainGen.Kind.CLIFF:
				continue
			var jitter := Vector2(
				float((x * 7 + y * 13) % 7) - 3.0,
				float((x * 11 + y * 5) % 7) - 3.0
			)
			pts.append(
				Vector2(
					float(cx) * tile + tile * 0.5 + jitter.x,
					float(cy) * tile + tile * 0.5 + jitter.y
				)
			)
	if pts.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = QuadMesh.new()
	(mm.mesh as QuadMesh).size = Vector2(macro_px, macro_px)
	mm.instance_count = pts.size()
	for i in pts.size():
		var rot := float((i * 3 + _seed) % 4) * (PI * 0.5)
		mm.set_instance_transform_2d(i, Transform2D(rot, pts[i]))
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.texture = macro_tex
	mmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mmi.modulate = Color(1.0, 1.0, 1.0, 0.92)
	mmi.z_index = -2
	_macro_root.add_child(mmi)


func _build_terrain_tiles() -> void:
	var tw: int = int(_tile_map.get("tw", 0))
	var th: int = int(_tile_map.get("th", 0))
	var cells: PackedInt32Array = _tile_map.get("cells", PackedInt32Array())
	if tw <= 0 or cells.is_empty():
		return
	var tile := _TerrainGen.TILE_PX
	var buckets: Dictionary = {}
	for y in th:
		for x in tw:
			var kind: int = cells[y * tw + x]
			if kind == _TerrainGen.Kind.EMPTY or kind == _TerrainGen.Kind.WATER:
				continue
			var render_kind := kind
			if kind == _TerrainGen.Kind.CLIFF:
				render_kind = _TerrainGen.Kind.STONE
			var tex_name := _TerrainGen.kind_texture_name(render_kind, biome_id)
			var mask := _Autotile.neighbor_mask(cells, tw, th, x, y, kind)
			if FLOOR_DETAIL_INTERIOR_SKIP and mask == 0:
				continue
			var bucket_key := "%s|%d" % [tex_name, mask]
			if not buckets.has(bucket_key):
				buckets[bucket_key] = { "tex": tex_name, "mask": mask, "pts": [] }
			var jitter_hash := (x * 17 + y * 31 + mask * 5) % 9
			var scale_jitter := 1.0 + (float(jitter_hash) - 4.0) * 0.016
			var pos_jx := float((x * 13 + y * 7) % 5) - 2.0
			var pos_jy := float((x * 11 + y * 19) % 5) - 2.0
			(buckets[bucket_key]["pts"] as Array).append(
				Vector4(
					x * tile + tile * 0.5 + pos_jx,
					y * tile + tile * 0.5 + pos_jy,
					float((x * 17 + y * 31 + mask * 5) % 4),
					scale_jitter
				)
			)
	for bucket_key: Variant in buckets.keys():
		var entry: Dictionary = buckets[bucket_key]
		var positions: Array = entry["pts"]
		var tex_name := String(entry["tex"])
		var mask: int = int(entry["mask"])
		var display_tex: Texture2D = _autotile_texture(tex_name, mask)
		if display_tex == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.mesh = QuadMesh.new()
		(mm.mesh as QuadMesh).size = Vector2(tile * FLOOR_TILE_OVERLAP, tile * FLOOR_TILE_OVERLAP)
		mm.instance_count = positions.size()
		for i in positions.size():
			var pt: Vector4 = positions[i]
			var rot_quarter := int(pt.z) if mask == 0 else 0
			var ang := float(rot_quarter) * (PI * 0.5)
			var xf := Transform2D(ang, Vector2(pt.x, pt.y))
			var sj := pt.w if pt.w > 0.9 else 1.0
			xf = xf.scaled(Vector2(sj, sj))
			mm.set_instance_transform_2d(i, xf)
		var mmi := MultiMeshInstance2D.new()
		mmi.multimesh = mm
		mmi.texture = display_tex
		mmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mmi.modulate = Color(1.0, 1.0, 1.0, 0.88)
		mmi.z_index = -1
		_tiles_root.add_child(mmi)
	var wall_tex := _Pixel.texture(_TerrainGen.wall_texture_name(biome_id))
	if wall_tex != null:
		for y in th:
			for x in tw:
				if cells[y * tw + x] != _TerrainGen.Kind.CLIFF:
					continue
				var spr := Sprite2D.new()
				spr.texture = wall_tex
				spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				spr.centered = false
				spr.position = Vector2(x * tile, y * tile)
				_tiles_root.add_child(spr)


func _build_water_shimmer() -> void:
	var tw: int = int(_tile_map.get("tw", 0))
	var th: int = int(_tile_map.get("th", 0))
	var cells: PackedInt32Array = _tile_map.get("cells", PackedInt32Array())
	var tex := _Pixel.texture("tile_water.png")
	if tex == null or tw <= 0:
		return
	var tile := _TerrainGen.TILE_PX
	var pts: Array = []
	for y in th:
		for x in tw:
			if cells[y * tw + x] == _TerrainGen.Kind.WATER:
				pts.append(Vector2(x * tile + tile * 0.5, y * tile + tile * 0.5))
	if pts.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = QuadMesh.new()
	(mm.mesh as QuadMesh).size = Vector2(tile, tile)
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform_2d(i, Transform2D(0.0, pts[i]))
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.texture = tex
	mmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mmi.modulate = Color(0.85, 0.95, 1.05, 0.92)
	_water_root.add_child(mmi)


func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var tw: int = int(_tile_map.get("tw", 0))
	var th: int = int(_tile_map.get("th", 0))
	var cells: PackedInt32Array = _tile_map.get("cells", PackedInt32Array())
	var tile := _TerrainGen.TILE_PX
	for i in 44:
		var tx := rng.randi_range(2, maxi(3, tw - 3))
		var ty := rng.randi_range(2, maxi(3, th - 3))
		if cells[ty * tw + tx] == _TerrainGen.Kind.CLIFF or cells[ty * tw + tx] == _TerrainGen.Kind.WATER:
			continue
		var prop_name := _Pixel.pick_prop_texture(biome_id, rng)
		var prop_tex := _Pixel.texture(prop_name)
		if prop_tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = prop_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.position = Vector2(tx * tile + tile * 0.5, ty * tile + tile * 0.5)
		spr.scale = Vector2(2.0, 2.0)
		_props_root.add_child(spr)


func _autotile_texture(base_tile_name: String, mask: int) -> Texture2D:
	var atlas_name := _Autotile.atlas_texture_name(base_tile_name)
	var atlas := _Pixel.texture(atlas_name)
	if atlas != null:
		var at := AtlasTexture.new()
		at.atlas = atlas
		at.region = _Autotile.region_for_mask(mask)
		return at
	return _Pixel.texture(base_tile_name)