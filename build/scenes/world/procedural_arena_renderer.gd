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


func setup(biome: String, rng_seed: int = 1) -> void:
	biome_id = biome
	_seed = rng_seed
	_palette = _BiomePalettes.get_palette(biome_id)
	_floor_tex = _Pixel.texture(_Pixel.floor_tile_for_biome(biome_id))
	_wall_tex = _Pixel.texture("tile_wall.png")
	queue_redraw()


func _draw() -> void:
	if _palette.is_empty():
		_palette = _BiomePalettes.get_palette(biome_id)
	if _floor_tex != null:
		var tile := 16.0
		var tw := int(ceil(arena_size.x / tile))
		var th := int(ceil(arena_size.y / tile))
		for ty in th:
			for tx in tw:
				draw_texture_rect(
					_floor_tex,
					Rect2(tx * tile, ty * tile, tile, tile),
					false
				)
	else:
		var ground: Color = _palette.get("ground", Color.DARK_GRAY)
		draw_rect(Rect2(Vector2.ZERO, arena_size), ground, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for i in 14:
		var prop := _Pixel.texture("prop_rock.png")
		if prop == null:
			break
		var px := rng.randf_range(80.0, arena_size.x - 80.0)
		var py := rng.randf_range(80.0, arena_size.y - 80.0)
		draw_texture_rect(prop, Rect2(px - 16, py - 16, 32, 32), false)
	# pixel-art border walls
	if _wall_tex != null:
		var tile := 16.0
		for x in int(arena_size.x / tile):
			draw_texture_rect(_wall_tex, Rect2(x * tile, 0, tile, tile), false)
			draw_texture_rect(_wall_tex, Rect2(x * tile, arena_size.y - tile, tile, tile), false)
		for y in int(arena_size.y / tile):
			draw_texture_rect(_wall_tex, Rect2(0, y * tile, tile, tile), false)
			draw_texture_rect(_wall_tex, Rect2(arena_size.x - tile, y * tile, tile, tile), false)
	var fog: Color = _palette.get("fog", Color(0, 0, 0, 0.25))
	draw_rect(Rect2(Vector2.ZERO, Vector2(arena_size.x, 48)), fog, true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(48, arena_size.y)), fog, true)
	draw_rect(Rect2(Vector2(arena_size.x - 48, 0), Vector2(48, arena_size.y)), fog, true)
	draw_rect(Rect2(Vector2(0, arena_size.y - 48), Vector2(arena_size.x, 48)), fog, true)