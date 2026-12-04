extends GutTest
## Technical: GameState needs, inventory, day/night, party drama.


func before_each() -> void:
	GameState.reset_run()


func test_party_starts_with_four_and_day_one() -> void:
	assert_eq(GameState.party.size(), 4)
	assert_eq(GameState.day, 1)
	assert_eq(GameState.selected_index, 0)
	assert_eq(String(GameState.selected()["id"]), "mira")
	assert_true(GameState.party[0].has("thirst"))
	assert_true(GameState.party[0].has("energy"))
	assert_true(GameState.party[0].has("patience"))


func test_asymmetric_patience_limits_calder_highest() -> void:
	## Calder (Clive-analogue) complains first — highest patience_limit.
	assert_gt(float(GameState.party[1]["patience_limit"]), float(GameState.party[0]["patience_limit"]))
	assert_eq(int(GameState.party[1]["complaint_priority"]), 0)
	assert_eq(String(GameState.party[2]["couple_id"]), "joss")
	assert_eq(String(GameState.party[3]["couple_id"]), "wren")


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
		assert_eq(float(member["health"]), 48.0)


func test_heal_from_food_raises_shared_ration() -> void:
	for i in GameState.party.size():
		GameState.party[i]["hunger"] = 40.0
	GameState.heal_from_food(25.0)
	assert_eq(GameState.food_collected, 1)
	for member in GameState.party:
		assert_eq(float(member["hunger"]), 65.0)


func test_food_and_water_restore_separately() -> void:
	GameState.party[0]["hunger"] = 40.0
	GameState.party[0]["thirst"] = 40.0
	GameState.restore_hunger(0, 20.0)
	assert_eq(float(GameState.party[0]["hunger"]), 60.0)
	assert_eq(float(GameState.party[0]["thirst"]), 40.0)
	GameState.restore_thirst(0, 25.0)
	assert_eq(float(GameState.party[0]["thirst"]), 65.0)
	assert_eq(float(GameState.party[0]["hunger"]), 60.0)


func test_tick_needs_drains_hunger_thirst_and_recovers_energy_when_idle() -> void:
	var h0 := float(GameState.party[0]["hunger"])
	var t0 := float(GameState.party[0]["thirst"])
	GameState.party[0]["energy"] = 50.0
	GameState.tick_needs(true, false) ## resting leader, not moving
	assert_lt(float(GameState.party[0]["hunger"]), h0)
	assert_lt(float(GameState.party[0]["thirst"]), t0)
	assert_gt(float(GameState.party[0]["energy"]), 50.0)


func test_tick_needs_drains_energy_when_moving() -> void:
	GameState.party[0]["energy"] = 50.0
	GameState.tick_needs(false, true)
	assert_lt(float(GameState.party[0]["energy"]), 50.0)


func test_abandonment_when_patience_breaks() -> void:
	## Drop Calder's patience; tick should abandon him (not leader).
	GameState.party[1]["patience"] = 5.0
	GameState.party[1]["speech_cooldown"] = 0.0
	GameState.tick_needs(false, true)
	assert_true(bool(GameState.party[1]["abandoned"]))


func test_leader_death_transfers_control() -> void:
	GameState.party[0]["health"] = 1.0
	GameState.damage_member(0, 5.0, "test")
	assert_false(bool(GameState.party[0]["alive"]))
	assert_ne(GameState.selected_index, 0)
	assert_true(GameState.is_controllable(GameState.selected_index))


func test_couple_grief_when_joss_dies() -> void:
	GameState.damage_member(3, 200.0, "test") ## kill Joss
	assert_false(bool(GameState.party[3]["alive"]))
	assert_true(bool(GameState.party[2]["mourning"])) ## Wren mourns


func test_inventory_pickup_use_food_not_thirst() -> void:
	var id := GameState.register_ground_item("food", Vector2i(5, 5))
	assert_true(GameState.pickup_ground_item(id, 0))
	assert_eq((GameState.party[0]["inventory"] as Array).size(), 2) ## started with ration + new
	GameState.party[0]["hunger"] = 40.0
	GameState.party[0]["thirst"] = 40.0
	## Use the last slot (picked food).
	var slot := (GameState.party[0]["inventory"] as Array).size() - 1
	assert_true(GameState.use_inventory_slot(0, slot))
	assert_gt(float(GameState.party[0]["hunger"]), 40.0)
	assert_eq(float(GameState.party[0]["thirst"]), 40.0)


func test_canteen_restores_thirst_not_hunger() -> void:
	GameState.party[0]["hunger"] = 40.0
	GameState.party[0]["thirst"] = 40.0
	(GameState.party[0]["inventory"] as Array).append({"kind": "canteen", "name": "Canteen", "charges": 1})
	var slot := (GameState.party[0]["inventory"] as Array).size() - 1
	assert_true(GameState.use_inventory_slot(0, slot))
	assert_gt(float(GameState.party[0]["thirst"]), 40.0)
	assert_eq(float(GameState.party[0]["hunger"]), 40.0)


func test_bag_expands_slots() -> void:
	assert_eq(GameState.slot_capacity(0), 4)
	var id := GameState.register_ground_item("bag", Vector2i(3, 3))
	assert_true(GameState.pickup_ground_item(id, 0))
	assert_true(bool(GameState.party[0]["has_bag"]))
	assert_eq(GameState.slot_capacity(0), 8)


func test_hailing_distance() -> void:
	assert_true(GameState.can_hail(Vector2.ZERO, Vector2(50, 0)))
	assert_false(GameState.can_hail(Vector2.ZERO, Vector2(200, 0)))


func test_day_night_clock_advances() -> void:
	assert_false(GameState.is_night())
	GameState.time_of_day = 19.9
	GameState.advance_clock(10.0) ## enough to cross into night within day length mapping
	## 10s * (24/180) = 1.33 hours → past 20.
	assert_true(GameState.is_night() or GameState.time_of_day >= 20.0 or GameState.time_of_day < 6.0)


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
	GameState.mark_bridge_crossed()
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
