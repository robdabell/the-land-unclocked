extends GutTest
## Product intent: hunger drains; food heals the shared ration.


func before_each() -> void:
	GameState.reset_run()


func test_hunger_drains_over_ticks() -> void:
	var start: Array[float] = []
	for member in GameState.party:
		start.append(float(member["hunger"]))
	# Mimic main.gd hunger cadence (~3s → 1.2 drain).
	GameState.apply_hunger(1.2)
	GameState.apply_hunger(1.2)
	for i in GameState.party.size():
		assert_almost_eq(float(GameState.party[i]["hunger"]), start[i] - 2.4, 0.001)


func test_food_heals_shared_ration_for_whole_party() -> void:
	for i in GameState.party.size():
		GameState.party[i]["hunger"] = 30.0
	GameState.heal_from_food(28.0)
	assert_eq(GameState.food_collected, 1)
	for member in GameState.party:
		assert_eq(float(member["hunger"]), 58.0)
	# Second pickup stacks the ration counter and caps at max.
	GameState.heal_from_food(50.0)
	assert_eq(GameState.food_collected, 2)
	for member in GameState.party:
		assert_eq(float(member["hunger"]), 100.0)
