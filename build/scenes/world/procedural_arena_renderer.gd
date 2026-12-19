extends Node2D
class_name ProceduralArenaRenderer

const _BiomePalettes = preload("res://src/world/biome_palettes.gd")

@export var biome_id: String = "ogham_dark_gothic"
@export var arena_size: Vector2 = Vector2(1200, 900)

var _palette: Dictionary = {}
var _seed: int = 1


func setup(biome: String, rng_seed: int = 1) -> void:
	biome_id = biome
	_seed = rng_seed
	_palette = _BiomePalettes.get_palette(biome_id)
	queue_redraw()


func _draw() -> void:
	if _palette.is_empty():
		_palette = _BiomePalettes.get_palette(biome_id)
	var ground: Color = _palette.get("ground", Color.DARK_GRAY)
	var accent: Color = _palette.get("ground_accent", Color.GRAY)
	draw_rect(Rect2(Vector2.ZERO, arena_size), ground, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for i in 80:
		var px := rng.randf() * arena_size.x
		var py := rng.randf() * arena_size.y
		var r := rng.randf_range(8.0, 40.0)
		draw_circle(Vector2(px, py), r, accent.darkened(rng.randf_range(0.0, 0.3)))
	var prop: Color = _palette.get("prop", Color.WHITE)
	for i in 12:
		var px := rng.randf_range(80.0, arena_size.x - 80.0)
		var py := rng.randf_range(80.0, arena_size.y - 80.0)
		draw_circle(Vector2(px, py), rng.randf_range(12.0, 28.0), prop)
	var fog: Color = _palette.get("fog", Color(0, 0, 0, 0.3))
	var corners := PackedVector2Array([
		Vector2.ZERO,
		Vector2(arena_size.x, 0),
		Vector2(arena_size.x, arena_size.y),
		Vector2(0, arena_size.y),
	])
	draw_colored_polygon(corners, fog)