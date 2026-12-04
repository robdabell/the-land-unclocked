extends GutTest
## Technical: walkability, layout markers, objective cell hooks, Stage 2 size.


var _world: WorldMap


func before_each() -> void:
	GameState.reset_run()
	_world = WorldFixture.parsed_map()


func after_each() -> void:
	if is_instance_valid(_world):
		_world.free()
	_world = null


func test_layout_markers_present() -> void:
	assert_gt(_world.spawn_cells.size(), 0)
	assert_gt(_world.food_cells.size(), 0)
	assert_gt(_world.bridge_cells.size(), 0)
	assert_gt(_world.exit_cells.size(), 0)
	assert_gt(_world.hazard_cells.size(), 0)
	assert_gt(_world.swamp_cells.size(), 0)
	assert_gt(_world.fork_swamp_cells.size(), 0)
	assert_gt(_world.fork_ridge_cells.size(), 0)


func test_map_at_least_double_stage1_walkable() -> void:
	## Stage 1 canyon had 133 walkable cells; Stage 2 must be ≥2×.
	var walkable := _world.walkable_count()
	assert_gte(walkable, 266, "walkable cells should be ≥2× Stage 1 (133)")
	assert_eq(_world.MAP_W, 24)
	assert_eq(_world.MAP_H, 36)


func test_walkable_tiles_and_void_blocked() -> void:
	assert_true(_world.is_walkable(_world.spawn_cells[0]))
	assert_true(_world.is_walkable(_world.bridge_cells[0]))
	assert_true(_world.is_walkable(_world.food_cells[0]))
	assert_true(_world.is_walkable(_world.swamp_cells[0]))
	assert_false(_world.is_walkable(Vector2i(0, 0))) # rock rim
	## Chasm void flanking the bridge.
	assert_false(_world.is_walkable(Vector2i(6, 18)))
	assert_false(_world.is_walkable(Vector2i(7, 18)))


func test_detour_and_fork_paths_walkable() -> void:
	assert_true(_world.is_walkable(_world.fork_swamp_cells[0]))
	assert_true(_world.is_walkable(_world.fork_ridge_cells[0]))
	for cell in _world.hazard_cells:
		assert_true(_world.is_walkable(cell))


func test_on_leader_cell_sets_bridge_flag() -> void:
	_world.on_leader_cell(_world.bridge_cells[0])
	assert_true(GameState.bridge_crossed)
	assert_false(GameState.slice_complete)


func test_fork_marks_route_choice() -> void:
	_world.on_leader_cell(_world.fork_swamp_cells[0])
	assert_eq(GameState.fork_taken, "swamp")
	GameState.fork_taken = ""
	_world.on_leader_cell(_world.fork_ridge_cells[0])
	assert_eq(GameState.fork_taken, "ridge")


func test_exit_requires_bridge() -> void:
	_world.on_leader_cell(_world.exit_cells[0])
	assert_false(GameState.slice_complete)
	GameState.mark_bridge_crossed()
	_world.on_leader_cell(_world.exit_cells[0])
	assert_true(GameState.slice_complete)
