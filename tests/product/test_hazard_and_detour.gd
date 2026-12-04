extends GutTest
## Product intent: hazard contact costs health; swamp/ridge routes stay walkable.


var _world: WorldMap


func before_each() -> void:
	GameState.reset_run()
	_world = WorldFixture.parsed_map()


func after_each() -> void:
	if is_instance_valid(_world):
		_world.free()
	_world = null


func test_hazard_contact_costs_health() -> void:
	var health_before := float(GameState.party[0]["health"])
	GameState.damage_party(18.0, "The ridge beast snaps close.")
	assert_true(GameState.hazard_encountered)
	assert_eq(float(GameState.party[0]["health"]), health_before - 18.0)
	for member in GameState.party:
		assert_lt(float(member["health"]), 100.0)


func test_swamp_and_ridge_routes_around_hazard() -> void:
	## Swamp west of the hazard lane.
	for cell in [Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6)]:
		assert_true(_world.is_walkable(cell), "swamp route %s" % cell)
	## Ridge path through/around hazard markers.
	for cell in [Vector2i(13, 6), Vector2i(14, 6), Vector2i(15, 6)]:
		assert_true(_world.is_walkable(cell), "ridge route %s" % cell)
	## Rock choke cells are blocked.
	assert_false(_world.is_walkable(Vector2i(8, 4)))
	assert_false(_world.is_walkable(Vector2i(11, 4)))
