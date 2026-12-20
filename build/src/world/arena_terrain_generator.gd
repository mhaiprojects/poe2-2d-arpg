extends RefCounted
class_name ArenaTerrainGenerator

const _Pixel = preload("res://src/art/pixel_art_loader.gd")

enum Kind { EMPTY = 0, GRASS = 1, DIRT = 2, STONE = 3, PATH = 4, WATER = 5, CLIFF = 6 }

const TILE_PX := 64.0


static func tile_dims(arena_size: Vector2) -> Vector2i:
	return Vector2i(
		int(ceil(arena_size.x / TILE_PX)),
		int(ceil(arena_size.y / TILE_PX))
	)


static func generate(arena_size: Vector2, zone_seed: int, biome_id: String = "") -> Dictionary:
	var dims := tile_dims(arena_size)
	var tw := dims.x
	var th := dims.y
	var cells := PackedInt32Array()
	cells.resize(tw * th)
	cells.fill(Kind.EMPTY)
	var rng := RandomNumberGenerator.new()
	rng.seed = zone_seed
	var cx := tw * 0.5
	var cy := th * 0.5
	for y in th:
		for x in tw:
			var idx := y * tw + x
			var dx := (float(x) - cx) / cx
			var dy := (float(y) - cy) / cy
			var dist := sqrt(dx * dx + dy * dy)
			var angle := atan2(dy, dx)
			var edge := 0.86 + 0.1 * sin(angle * 3.0 + rng.randf() * TAU) + 0.06 * cos(angle * 5.0)
			if dist > edge:
				cells[idx] = Kind.CLIFF
				continue
			if dist > edge - 0.07:
				cells[idx] = Kind.STONE
				continue
			var n := sin(x * 0.18 + y * 0.11 + zone_seed * 0.01) + cos(x * 0.07 - y * 0.14)
			var allow_water := biome_id.contains("vaal") or biome_id.contains("citadel")
			if allow_water and n < -1.55 and dist < 0.22:
				cells[idx] = Kind.WATER
			elif _on_path(x, y, cx, cy, tw, th, zone_seed):
				cells[idx] = Kind.PATH
			elif n > 1.35 and dist < 0.72:
				cells[idx] = Kind.DIRT
			else:
				cells[idx] = Kind.GRASS
	return { "tw": tw, "th": th, "cells": cells }


static func cell_kind(cells: PackedInt32Array, tw: int, tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= tw:
		return Kind.CLIFF
	var th := int(cells.size() / tw) if tw > 0 else 0
	if ty >= th:
		return Kind.CLIFF
	return cells[ty * tw + tx]


static func kind_texture_name(kind: int, biome_id: String) -> String:
	match kind:
		Kind.PATH:
			return _Pixel.path_tile_for_biome(biome_id)
		Kind.WATER:
			return _Pixel.water_tile_for_biome(biome_id)
		Kind.STONE, Kind.CLIFF:
			return _Pixel.stone_tile_for_biome(biome_id)
		Kind.DIRT:
			return _Pixel.dirt_tile_for_biome(biome_id)
		Kind.GRASS:
			return _Pixel.floor_tile_for_biome(biome_id)
		_:
			return _Pixel.floor_tile_for_biome(biome_id)


static func wall_texture_name(biome_id: String) -> String:
	return _Pixel.wall_tile_for_biome(biome_id)


static func _on_path(x: int, y: int, cx: float, cy: float, tw: int, th: int, seed: int) -> bool:
	var ix := int(cx)
	var iy := int(cy)
	var on_axis: bool = abs(x - ix) <= 1 or abs(y - iy) <= 1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 91
	var spur := (x * 17 + y * 13 + seed) % 29 == 0
	return on_axis or spur