class_name Iso
extends RefCounted
## Isometric grid helpers (diamond tiles).

const TILE_W := 64.0
const TILE_H := 32.0


static func grid_to_world(cell: Vector2i) -> Vector2:
	return Vector2(
		(cell.x - cell.y) * (TILE_W * 0.5),
		(cell.x + cell.y) * (TILE_H * 0.5)
	)


static func world_to_grid(world: Vector2) -> Vector2i:
	var gx := (world.x / (TILE_W * 0.5) + world.y / (TILE_H * 0.5)) * 0.5
	var gy := (world.y / (TILE_H * 0.5) - world.x / (TILE_W * 0.5)) * 0.5
	return Vector2i(int(floor(gx)), int(floor(gy)))
