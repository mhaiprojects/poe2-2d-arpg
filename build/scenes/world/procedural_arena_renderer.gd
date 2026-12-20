extends Node2D
class_name ProceduralArenaRenderer

const _BiomePalettes = preload("res://src/world/biome_palettes.gd")
const _Pixel = preload("res://src/art/pixel_art_loader.gd")

@export var biome_id: String = "ogham_dark_gothic"
@export var arena_size: Vector2 = Vector2(1200, 900)

var _palette: Dictionary = {}
var _seed: int = 1
var _floor_tex: Texture2D
var _wall_tex: Texture2D

var _tiles_root: Node2D
var _props_root: Node2D


func setup(biome: String, rng_seed: int = 1) -> void:
	biome_id = biome
	_seed = rng_seed
	_palette = _BiomePalettes.get_palette(biome_id)
	_floor_tex = _Pixel.texture(_Pixel.floor_tile_for_biome(biome_id))
	_wall_tex = _Pixel.texture("tile_wall.png")
	_rebuild_visuals()


func _rebuild_visuals() -> void:
	if _tiles_root != null:
		_tiles_root.queue_free()
	if _props_root != null:
		_props_root.queue_free()
	_tiles_root = Node2D.new()
	_tiles_root.name = "FloorTiles"
	add_child(_tiles_root)
	_props_root = Node2D.new()
	_props_root.name = "Props"
	add_child(_props_root)
	_build_floor()
	_build_border_walls()
	_build_props()
	var fog: Color = _palette.get("fog", Color(0, 0, 0, 0.25))
	_add_fog_strip(Rect2(Vector2.ZERO, Vector2(arena_size.x, 48)), fog)
	_add_fog_strip(Rect2(Vector2.ZERO, Vector2(48, arena_size.y)), fog)
	_add_fog_strip(Rect2(Vector2(arena_size.x - 48, 0), Vector2(48, arena_size.y)), fog)
	_add_fog_strip(Rect2(Vector2(0, arena_size.y - 48), Vector2(arena_size.x, 48)), fog)


func _build_floor() -> void:
	var tile := 32.0
	var ground: Color = _palette.get("ground", Color(0.12, 0.1, 0.14))
	var backdrop := Polygon2D.new()
	backdrop.color = ground
	backdrop.polygon = PackedVector2Array([
		Vector2.ZERO,
		Vector2(arena_size.x, 0),
		arena_size,
		Vector2(0, arena_size.y),
	])
	_tiles_root.add_child(backdrop)
	if _floor_tex == null:
		return
	var tw := int(ceil(arena_size.x / tile))
	var th := int(ceil(arena_size.y / tile))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = QuadMesh.new()
	(mm.mesh as QuadMesh).size = Vector2(tile, tile)
	mm.instance_count = tw * th
	var idx := 0
	for ty in th:
		for tx in tw:
			var xform := Transform2D(0.0, Vector2(tx * tile + tile * 0.5, ty * tile + tile * 0.5))
			mm.set_instance_transform_2d(idx, xform)
			idx += 1
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.texture = _floor_tex
	mmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tiles_root.add_child(mmi)


func _build_border_walls() -> void:
	if _wall_tex == null:
		return
	var tile := 32.0
	var x_count := int(arena_size.x / tile)
	var y_count := int(arena_size.y / tile)
	for x in x_count:
		_tiles_root.add_child(_wall_sprite(Vector2(x * tile, 0)))
		_tiles_root.add_child(_wall_sprite(Vector2(x * tile, arena_size.y - tile)))
	for y in y_count:
		_tiles_root.add_child(_wall_sprite(Vector2(0, y * tile)))
		_tiles_root.add_child(_wall_sprite(Vector2(arena_size.x - tile, y * tile)))


func _wall_sprite(pos: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = _wall_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.position = pos
	return spr


func _build_props() -> void:
	var prop_tex := _Pixel.texture("prop_rock.png")
	if prop_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for i in 14:
		var px := rng.randf_range(80.0, arena_size.x - 80.0)
		var py := rng.randf_range(80.0, arena_size.y - 80.0)
		var spr := Sprite2D.new()
		spr.texture = prop_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.position = Vector2(px, py)
		spr.scale = Vector2(2.0, 2.0)
		_props_root.add_child(spr)


func _add_fog_strip(rect: Rect2, col: Color) -> void:
	var fog := ColorRect.new()
	fog.color = col
	fog.position = rect.position
	fog.size = rect.size
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fog)