extends GutTest
## Technical: isometric grid helpers.


func test_grid_to_world_origin() -> void:
	assert_eq(Iso.grid_to_world(Vector2i(0, 0)), Vector2.ZERO)


func test_grid_to_world_known_offsets() -> void:
	# Diamond: +x moves right/down; +y moves left/down.
	assert_eq(Iso.grid_to_world(Vector2i(1, 0)), Vector2(Iso.TILE_W * 0.5, Iso.TILE_H * 0.5))
	assert_eq(Iso.grid_to_world(Vector2i(0, 1)), Vector2(-Iso.TILE_W * 0.5, Iso.TILE_H * 0.5))
	assert_eq(Iso.grid_to_world(Vector2i(2, 2)), Vector2(0.0, Iso.TILE_H * 2.0))


func test_world_to_grid_roundtrip_cell_centers() -> void:
	for cell in [Vector2i(0, 0), Vector2i(3, 5), Vector2i(7, 17), Vector2i(10, 8)]:
		var world := Iso.grid_to_world(cell)
		assert_eq(Iso.world_to_grid(world), cell, "roundtrip failed for %s" % cell)
