extends GutTest
## Technical: walkability, layout markers, objective cell hooks.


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


func test_walkable_tiles_and_void_blocked() -> void:
	assert_true(_world.is_walkable(Vector2i(6, 17))) # spawn sand/path
	assert_true(_world.is_walkable(_world.bridge_cells[0]))
	assert_true(_world.is_walkable(_world.food_cells[0]))
	assert_false(_world.is_walkable(Vector2i(0, 0))) # rock / edge
	# Chasm void flanking the bridge row (~~~ppppBBpp~~~RR)
	assert_false(_world.is_walkable(Vector2i(1, 8)))
	assert_false(_world.is_walkable(Vector2i(11, 8)))


func test_detour_path_around_hazard_is_walkable() -> void:
	# Side paths flanking the rock choke / hazard lane (not the rock cells themselves).
	var detour_samples: Array[Vector2i] = [
		Vector2i(1, 5),
		Vector2i(2, 5),
		Vector2i(3, 5),
		Vector2i(9, 5),
		Vector2i(10, 5),
		Vector2i(11, 5),
	]
	for cell in detour_samples:
		assert_true(_world.is_walkable(cell), "detour cell %s should be walkable" % cell)


func test_hazard_lane_is_walkable_but_marked() -> void:
	for cell in _world.hazard_cells:
		assert_true(_world.is_walkable(cell))


func test_on_leader_cell_sets_bridge_flag() -> void:
	_world.on_leader_cell(_world.bridge_cells[0])
	assert_true(GameState.bridge_crossed)
	assert_false(GameState.slice_complete)


func test_exit_requires_bridge() -> void:
	_world.on_leader_cell(_world.exit_cells[0])
	assert_false(GameState.slice_complete)
	GameState.mark_bridge_crossed()
	_world.on_leader_cell(_world.exit_cells[0])
	assert_true(GameState.slice_complete)
