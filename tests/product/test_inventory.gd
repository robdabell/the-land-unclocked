extends GutTest
## Product intent: per-character inventory pick/drop/use; hailing gate.


func before_each() -> void:
	GameState.reset_run()


func test_pick_drop_round_trip() -> void:
	var id := GameState.register_ground_item("food", Vector2i(4, 28))
	var before := (GameState.party[0]["inventory"] as Array).size()
	assert_true(GameState.pickup_ground_item(id, 0))
	assert_eq((GameState.party[0]["inventory"] as Array).size(), before + 1)
	assert_true(bool(GameState.ground_items[id]["taken"]))
	var slot := (GameState.party[0]["inventory"] as Array).size() - 1
	assert_true(GameState.drop_inventory_slot(0, slot, Vector2i(5, 28)))
	assert_eq((GameState.party[0]["inventory"] as Array).size(), before)


func test_full_pack_rejects_pickup() -> void:
	## Fill Mira to capacity without bag.
	var inv: Array = GameState.party[0]["inventory"]
	while inv.size() < GameState.slot_capacity(0):
		inv.append({"kind": "food", "name": "Tin"})
	GameState.party[0]["inventory"] = inv
	var id := GameState.register_ground_item("food", Vector2i(2, 2))
	assert_false(GameState.pickup_ground_item(id, 0))


func test_use_first_aid_heals_only_carrier() -> void:
	GameState.party[0]["health"] = 50.0
	GameState.party[1]["health"] = 50.0
	(GameState.party[0]["inventory"] as Array).append({"kind": "firstaid", "name": "Field kit"})
	var slot := (GameState.party[0]["inventory"] as Array).size() - 1
	assert_true(GameState.use_inventory_slot(0, slot))
	assert_gt(float(GameState.party[0]["health"]), 50.0)
	assert_eq(float(GameState.party[1]["health"]), 50.0)


func test_hailing_required_concept() -> void:
	## Companion far away cannot be hailed.
	assert_false(GameState.can_hail(Vector2(0, 0), Vector2(500, 0)))
	assert_true(GameState.can_hail(Vector2(0, 0), Vector2(40, 40)))
