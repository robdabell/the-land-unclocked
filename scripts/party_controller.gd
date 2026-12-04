extends Node2D
class_name PartyController

signal leader_moved(leader: PartyMember)

const MEMBER_SCENE := preload("res://scenes/party_member.tscn")

var members: Array[PartyMember] = []
var world: WorldMap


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


func _process(_delta: float) -> void:
	if members.is_empty():
		return
	if Input.is_action_just_pressed("switch_next"):
		GameState.cycle_selected(1)
	elif Input.is_action_just_pressed("switch_1"):
		GameState.set_selected(0)
	elif Input.is_action_just_pressed("switch_2"):
		GameState.set_selected(1)
	elif Input.is_action_just_pressed("switch_3"):
		GameState.set_selected(2)
	elif Input.is_action_just_pressed("switch_4"):
		GameState.set_selected(3)

	var leader := get_leader()
	if leader:
		leader_moved.emit(leader)


func get_leader() -> PartyMember:
	if members.is_empty():
		return null
	return members[GameState.selected_index]


func _on_party_changed() -> void:
	for i in members.size():
		members[i].set_selected(i == GameState.selected_index)
	_retarget_followers()


func _retarget_followers() -> void:
	var leader := get_leader()
	for i in members.size():
		if i == GameState.selected_index:
			members[i].set_follow_target(null)
		else:
			members[i].set_follow_target(leader)
