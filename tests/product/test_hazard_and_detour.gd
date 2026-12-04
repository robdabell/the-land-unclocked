extends GutTest
## Product intent: hazard contact costs health; rocky detour stays walkable.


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


func test_detour_path_is_walkable_around_choke() -> void:
	# Left and right side paths flanking the rock choke / hazard lane.
	var detour: Array[Vector2i] = [
		Vector2i(1, 5),
		Vector2i(2, 5),
		Vector2i(3, 5),
		Vector2i(9, 5),
		Vector2i(10, 5),
		Vector2i(11, 5),
		Vector2i(2, 4),
		Vector2i(3, 4),
		Vector2i(8, 4),
		Vector2i(9, 4),
	]
	for cell in detour:
		assert_true(_world.is_walkable(cell), "detour %s must be walkable" % cell)

	# Rocks in the choke are not a free pass.
	assert_false(_world.is_walkable(Vector2i(4, 4)))
	assert_false(_world.is_walkable(Vector2i(5, 4)))
