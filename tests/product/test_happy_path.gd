extends GutTest
## Product intent: crash → food → bridge → exit (state-level happy path).


var _world: WorldMap


func before_each() -> void:
	GameState.reset_run()
	_world = WorldFixture.parsed_map()


func after_each() -> void:
	if is_instance_valid(_world):
		_world.free()
	_world = null


func test_player_outcome_crash_food_bridge_exit() -> void:
	# Start at crash — party intact, objectives clear.
	assert_eq(GameState.party.size(), 4)
	assert_false(GameState.bridge_crossed)
	assert_false(GameState.slice_complete)
	assert_eq(GameState.food_collected, 0)

	# Pick up food on the path (shared ration).
	var hunger_before := float(GameState.party[0]["hunger"])
	GameState.heal_from_food(28.0)
	assert_eq(GameState.food_collected, 1)
	assert_gt(float(GameState.party[0]["hunger"]), hunger_before)

	# Cross the rickety bridge.
	_world.on_leader_cell(_world.bridge_cells[0])
	assert_true(GameState.bridge_crossed)

	# Reach canyon-mouth exit — slice complete.
	_world.on_leader_cell(_world.exit_cells[0])
	assert_true(GameState.slice_complete)
	assert_true(GameState.last_message.contains("Stage 1") or GameState.last_message.contains("Canyon mouth"))
