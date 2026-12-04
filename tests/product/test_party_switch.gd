extends GutTest
## Product intent: party switch keeps selection / followers coherent.


var _party: PartyController
var _world: WorldMap


func before_each() -> void:
	GameState.reset_run()
	_world = WorldFixture.parsed_map()
	_party = PartyController.new()
	add_child_autofree(_party)
	_party.build_party(_world.spawn_cells, _world)
	await get_tree().process_frame


func after_each() -> void:
	if is_instance_valid(_world):
		_world.free()
	_world = null


func test_switch_updates_selected_and_follower_targets() -> void:
	assert_eq(_party.members.size(), 4)
	assert_true(_party.members[0].is_selected)
	assert_eq(_party.members[0].follow_target, null)
	for i in range(1, 4):
		assert_eq(_party.members[i].follow_target, _party.members[0])

	GameState.set_selected(2) # Wren
	await get_tree().process_frame

	assert_eq(GameState.selected_index, 2)
	assert_eq(String(GameState.selected()["id"]), "wren")
	assert_true(_party.members[2].is_selected)
	assert_eq(_party.members[2].follow_target, null)
	assert_false(_party.members[0].is_selected)
	assert_eq(_party.members[0].follow_target, _party.members[2])
	assert_eq(_party.members[1].follow_target, _party.members[2])
	assert_eq(_party.members[3].follow_target, _party.members[2])
	assert_eq(_party.get_leader(), _party.members[2])


func test_cycle_wraps_and_keeps_one_leader() -> void:
	GameState.set_selected(3)
	GameState.cycle_selected(1)
	await get_tree().process_frame
	assert_eq(GameState.selected_index, 0)
	var selected_count := 0
	for member in _party.members:
		if member.is_selected:
			selected_count += 1
	assert_eq(selected_count, 1)
