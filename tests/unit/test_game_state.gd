extends GutTest
## Technical: GameState hunger/health/day and objective flags.


func before_each() -> void:
	GameState.reset_run()


func test_party_starts_with_four_and_day_one() -> void:
	assert_eq(GameState.party.size(), 4)
	assert_eq(GameState.day, 1)
	assert_eq(GameState.selected_index, 0)
	assert_eq(String(GameState.selected()["id"]), "mira")


func test_apply_hunger_drains_all_members() -> void:
	var before: Array[float] = []
	for member in GameState.party:
		before.append(float(member["hunger"]))
	GameState.apply_hunger(5.0)
	for i in GameState.party.size():
		assert_eq(float(GameState.party[i]["hunger"]), before[i] - 5.0)


func test_apply_hunger_damages_when_starved() -> void:
	for i in GameState.party.size():
		GameState.party[i]["hunger"] = 0.0
		GameState.party[i]["health"] = 50.0
	GameState.apply_hunger(4.0)
	for member in GameState.party:
		assert_eq(float(member["hunger"]), 0.0)
		assert_eq(float(member["health"]), 48.0) # 50 - 4*0.5


func test_heal_from_food_raises_shared_ration() -> void:
	for i in GameState.party.size():
		GameState.party[i]["hunger"] = 40.0
	GameState.heal_from_food(25.0)
	assert_eq(GameState.food_collected, 1)
	for member in GameState.party:
		assert_eq(float(member["hunger"]), 65.0)


func test_damage_party_sets_hazard_flag() -> void:
	assert_false(GameState.hazard_encountered)
	GameState.damage_party(18.0, "snap")
	assert_true(GameState.hazard_encountered)
	for member in GameState.party:
		assert_eq(float(member["health"]), 82.0)


func test_objective_flags_bridge_then_exit() -> void:
	assert_false(GameState.bridge_crossed)
	assert_false(GameState.slice_complete)
	GameState.mark_bridge_crossed()
	assert_true(GameState.bridge_crossed)
	GameState.mark_bridge_crossed() # idempotent
	assert_true(GameState.bridge_crossed)
	GameState.complete_slice()
	assert_true(GameState.slice_complete)


func test_set_selected_clamps_and_cycles() -> void:
	GameState.set_selected(99)
	assert_eq(GameState.selected_index, 3)
	GameState.set_selected(0)
	GameState.cycle_selected(1)
	assert_eq(GameState.selected_index, 1)
	assert_eq(String(GameState.selected()["id"]), "calder")
