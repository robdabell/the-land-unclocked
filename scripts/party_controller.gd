extends Node2D
class_name PartyController

signal leader_moved(leader: PartyMember)

const MEMBER_SCENE := preload("res://scenes/party_member.tscn")

var members: Array[PartyMember] = []
var world: WorldMap
var leader_was_moving := false
var leader_idle_for_rest := false


func build_party(spawn_cells: Array[Vector2i], world_ref: WorldMap) -> void:
	world = world_ref
	for child in get_children():
		child.queue_free()
	members.clear()

	for i in GameState.party.size():
		var data: Dictionary = GameState.party[i]
		var member: PartyMember = MEMBER_SCENE.instantiate()
		add_child(member)
		var cell: Vector2i = spawn_cells[mini(i, spawn_cells.size() - 1)]
		member.global_position = Iso.grid_to_world(cell) + Vector2(0, -8)
		member.setup(i, data, i == GameState.selected_index, world)
		members.append(member)

	_retarget_followers()
	if not GameState.party_changed.is_connected(_on_party_changed):
		GameState.party_changed.connect(_on_party_changed)
	if not GameState.member_abandoned.is_connected(_on_abandoned):
		GameState.member_abandoned.connect(_on_abandoned)
	if not GameState.member_died.is_connected(_on_died):
		GameState.member_died.connect(_on_died)


func _process(_delta: float) -> void:
	if members.is_empty():
		return
	if Input.is_action_just_pressed("switch_next"):
		GameState.cycle_selected(1)
	elif Input.is_action_just_pressed("switch_1"):
		_try_select(0)
	elif Input.is_action_just_pressed("switch_2"):
		_try_select(1)
	elif Input.is_action_just_pressed("switch_3"):
		_try_select(2)
	elif Input.is_action_just_pressed("switch_4"):
		_try_select(3)

	var leader := get_leader()
	if leader:
		leader_was_moving = leader.was_moving
		leader_idle_for_rest = bool(GameState.party[GameState.selected_index]["resting"])
		leader_moved.emit(leader)


func _try_select(index: int) -> void:
	if GameState.is_controllable(index):
		GameState.set_selected(index)
	else:
		GameState.notify("Cannot lead %s right now." % GameState.party[index]["display_name"])


func get_leader() -> PartyMember:
	if members.is_empty():
		return null
	if GameState.selected_index < 0 or GameState.selected_index >= members.size():
		return null
	return members[GameState.selected_index]


func get_member(index: int) -> PartyMember:
	if index < 0 or index >= members.size():
		return null
	return members[index]


func leader_position() -> Vector2:
	var leader := get_leader()
	return leader.global_position if leader else Vector2.ZERO


func _on_party_changed() -> void:
	for i in members.size():
		members[i].set_selected(i == GameState.selected_index)
	_retarget_followers()


func _on_abandoned(index: int) -> void:
	_retarget_followers()
	if index == GameState.selected_index:
		GameState.cycle_selected(1)


func _on_died(_index: int) -> void:
	_retarget_followers()


func _retarget_followers() -> void:
	var leader := get_leader()
	for i in members.size():
		var m: Dictionary = GameState.party[i]
		if not bool(m["alive"]) or bool(m["abandoned"]) or i == GameState.selected_index:
			members[i].set_follow_target(null)
			continue
		## Joss prefers following Wren when she is alive in the party.
		var couple := String(m["couple_id"])
		if couple != "" and String(m["id"]) == "joss":
			var wren := _member_by_id("wren")
			if wren and bool(GameState.party[wren.party_index]["alive"]) and not bool(GameState.party[wren.party_index]["abandoned"]):
				## If Wren is leader, follow her; else still bias toward her when close, else leader.
				if GameState.selected_index == wren.party_index:
					members[i].set_follow_target(wren)
					continue
		members[i].set_follow_target(leader)


func _member_by_id(id: String) -> PartyMember:
	for m in members:
		if m.member_id == id:
			return m
	return null
