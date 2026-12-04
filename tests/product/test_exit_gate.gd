extends GutTest
## Product intent: exit gated until bridge crossed.


var _world: WorldMap


func before_each() -> void:
	GameState.reset_run()
	_world = WorldFixture.parsed_map()


func after_each() -> void:
	if is_instance_valid(_world):
		_world.free()
	_world = null


func test_exit_blocked_before_bridge() -> void:
	assert_false(GameState.bridge_crossed)
	_world.on_leader_cell(_world.exit_cells[0])
	assert_false(GameState.slice_complete)


func test_exit_opens_after_bridge() -> void:
	_world.on_leader_cell(_world.bridge_cells[0])
	assert_true(GameState.bridge_crossed)
	_world.on_leader_cell(_world.exit_cells[0])
	assert_true(GameState.slice_complete)
