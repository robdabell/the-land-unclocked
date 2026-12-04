extends GutTest
## Product intent: crash → bridge → fork → exit (Stage 2 happy path).


var _world: WorldMap


func before_each() -> void:
	GameState.reset_run()
	_world = WorldFixture.parsed_map()


func after_each() -> void:
	if is_instance_valid(_world):
		_world.free()
	_world = null


func test_player_outcome_crash_bridge_fork_exit() -> void:
	assert_eq(GameState.party.size(), 4)
	assert_false(GameState.bridge_crossed)
	assert_false(GameState.slice_complete)
	assert_eq(GameState.fork_taken, "")

	## Inventory food use restores hunger only for carrier.
	var hunger_before := float(GameState.party[0]["hunger"])
	var thirst_before := float(GameState.party[0]["thirst"])
	GameState.use_inventory_slot(0, 0) ## Mira's starting ration
	assert_gt(float(GameState.party[0]["hunger"]), hunger_before)
	assert_eq(float(GameState.party[0]["thirst"]), thirst_before)

	## Cross the rickety bridge.
	_world.on_leader_cell(_world.bridge_cells[0])
	assert_true(GameState.bridge_crossed)

	## Take swamp fork (route choice).
	_world.on_leader_cell(_world.fork_swamp_cells[0])
	assert_eq(GameState.fork_taken, "swamp")

	## Reach mountain-pass exit.
	_world.on_leader_cell(_world.exit_cells[0])
	assert_true(GameState.slice_complete)
	assert_true(
		GameState.last_message.contains("Stage 2")
		or GameState.last_message.contains("pass")
		or GameState.last_message.contains("Pass")
	)
