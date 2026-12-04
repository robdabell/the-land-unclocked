extends Node2D
## Stage 2 bootstrap: expanded plateau + needs + inventory + party AI.

@onready var world: WorldMap = $World
@onready var party: PartyController = $Party
@onready var camera: Camera2D = $Camera2D
@onready var pickups: Node2D = $Pickups
@onready var hazards: Node2D = $Hazards

var _needs_tick := 0.0
var _inv_slot := 0
var _night_veil: CanvasModulate


func _ready() -> void:
	var splash: CanvasLayer = preload("res://scenes/splash.tscn").instantiate()
	add_child(splash)
	await get_tree().process_frame
	party.build_party(world.spawn_cells, world)
	_spawn_world_items()
	_spawn_hazard()
	_setup_night_veil()
	party.leader_moved.connect(_on_leader_moved)
	world.water_edge.connect(_on_water_edge)
	var leader := party.get_leader()
	if leader:
		camera.global_position = leader.global_position
	GameState.notify("Wreckage behind you. Cross the bridge — swamp west or ridge east — then the mountain pass.")


func _setup_night_veil() -> void:
	_night_veil = CanvasModulate.new()
	_night_veil.color = Color(1, 1, 1, 1)
	add_child(_night_veil)
	GameState.day_changed.connect(func(_d, night): _apply_night(night))
	_apply_night(GameState.is_night())


func _apply_night(night: bool) -> void:
	if _night_veil:
		_night_veil.color = Color(0.55, 0.62, 0.88, 1.0) if night else Color(1, 1, 1, 1)


func _process(delta: float) -> void:
	GameState.advance_clock(delta)

	_needs_tick += delta
	if _needs_tick >= GameState.NEEDS_TICK_SEC:
		_needs_tick = 0.0
		GameState.tick_needs(party.leader_idle_for_rest, party.leader_was_moving)

	_handle_inventory_input()

	var leader := party.get_leader()
	if leader:
		camera.global_position = camera.global_position.lerp(leader.global_position, 0.12)


func _handle_inventory_input() -> void:
	if Input.is_action_just_pressed("interact"):
		## Toggle inventory (world keeps running).
		GameState.toggle_inventory()
		return

	if not GameState.inventory_open:
		return

	if Input.is_action_just_pressed("inv_slot_next"):
		_inv_slot = (_inv_slot + 1) % maxi(GameState.slot_capacity(GameState.inventory_focus_index), 1)
	if Input.is_action_just_pressed("inv_pick"):
		_try_pick()
	if Input.is_action_just_pressed("inv_drop"):
		_try_drop()
	if Input.is_action_just_pressed("inv_use"):
		_try_use()
	if Input.is_action_just_pressed("inv_cycle_pack"):
		_cycle_pack_focus()


func _try_pick() -> void:
	var leader := party.get_leader()
	if leader == null:
		return
	var carrier := GameState.inventory_focus_index
	if carrier != GameState.selected_index:
		var other := party.get_member(carrier)
		if other == null or not GameState.can_hail(leader.global_position, other.global_position):
			GameState.notify("Out of hailing distance.")
			return
	var cell := Iso.world_to_grid(party.get_member(carrier).global_position if carrier != GameState.selected_index else leader.global_position)
	## Prefer item near the carrier.
	var carrier_node := party.get_member(carrier)
	var near_id := GameState.nearest_ground_item(Iso.world_to_grid(carrier_node.global_position), 1)
	if near_id < 0:
		## Also try distance to world item nodes.
		for child in pickups.get_children():
			if child is WorldItem:
				var wi := child as WorldItem
				if wi.global_position.distance_to(carrier_node.global_position) <= 28.0:
					near_id = wi.item_id
					break
	if near_id < 0:
		GameState.notify("Nothing in reach to pick up.")
		return
	GameState.pickup_ground_item(near_id, carrier)


func _try_drop() -> void:
	var carrier := GameState.inventory_focus_index
	var node := party.get_member(carrier)
	if node == null:
		return
	var leader := party.get_leader()
	if carrier != GameState.selected_index:
		if leader == null or not GameState.can_hail(leader.global_position, node.global_position):
			GameState.notify("Out of hailing distance.")
			return
	var inv: Array = GameState.party[carrier]["inventory"]
	if inv.is_empty():
		GameState.notify("Pack is empty.")
		return
	var slot := mini(_inv_slot, inv.size() - 1)
	GameState.drop_inventory_slot(carrier, slot, Iso.world_to_grid(node.global_position))
	_resync_ground_visuals()


func _try_use() -> void:
	var carrier := GameState.inventory_focus_index
	var node := party.get_member(carrier)
	var leader := party.get_leader()
	if carrier != GameState.selected_index:
		if leader == null or node == null or not GameState.can_hail(leader.global_position, node.global_position):
			GameState.notify("Out of hailing distance.")
			return
	var inv: Array = GameState.party[carrier]["inventory"]
	if inv.is_empty():
		GameState.notify("Nothing to use.")
		return
	var slot := mini(_inv_slot, inv.size() - 1)
	GameState.use_inventory_slot(carrier, slot)


func _cycle_pack_focus() -> void:
	var leader := party.get_leader()
	if leader == null:
		return
	var living := GameState.living_indices()
	if living.is_empty():
		return
	var pos := living.find(GameState.inventory_focus_index)
	for step in living.size():
		pos = (pos + 1) % living.size()
		var idx := living[pos]
		var node := party.get_member(idx)
		if node and (idx == GameState.selected_index or GameState.can_hail(leader.global_position, node.global_position)):
			GameState.set_inventory_focus(idx)
			GameState.notify("Viewing %s's pack." % GameState.party[idx]["display_name"])
			return
	GameState.notify("No other packs in hailing distance.")


func _spawn_world_items() -> void:
	var scene := preload("res://scenes/world_item.tscn")
	for spec in world.item_cells:
		var cell: Vector2i = spec["cell"]
		var kind := String(spec["kind"])
		var extra := {}
		if spec.has("charges"):
			extra["charges"] = spec["charges"]
		var id := GameState.register_ground_item(kind, cell, "", extra)
		var node: WorldItem = scene.instantiate()
		pickups.add_child(node)
		node.setup(id, cell, kind)


func _resync_ground_visuals() -> void:
	## Spawn visuals for newly dropped items that have no node yet.
	var scene := preload("res://scenes/world_item.tscn")
	var existing: Dictionary = {}
	for child in pickups.get_children():
		if child is WorldItem:
			existing[(child as WorldItem).item_id] = true
	for g in GameState.ground_items:
		if bool(g["taken"]):
			continue
		var id := int(g["id"])
		if existing.has(id):
			continue
		var node: WorldItem = scene.instantiate()
		pickups.add_child(node)
		node.setup(id, g["cell"], String(g["kind"]))


func _spawn_hazard() -> void:
	var hazard_scene := preload("res://scenes/hazard_dino.tscn")
	var dino: HazardDino = hazard_scene.instantiate()
	hazards.add_child(dino)
	var cells: Array[Vector2i] = world.hazard_cells.duplicate()
	if cells.is_empty():
		cells = [Vector2i(12, 6), Vector2i(13, 6), Vector2i(14, 6)]
	else:
		var base := cells[0]
		cells = [base + Vector2i(-1, 0), base, base + Vector2i(1, 0), base + Vector2i(2, 0)]
	dino.setup(cells)


func _on_leader_moved(leader: PartyMember) -> void:
	var cell := Iso.world_to_grid(leader.global_position)
	world.on_leader_cell(cell)


func _on_water_edge(_cell: Vector2i) -> void:
	## Auto-hint only; refill happens when using interact near water with canteen via F after opening pack,
	## or press inv_use with canteen — also allow quick refill if inventory closed and pressing use.
	pass


func _unhandled_input(event: InputEvent) -> void:
	## Quick refill when standing by water: hold Shift+E or press R.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			var leader := party.get_leader()
			if leader and world.is_water_adjacent(Iso.world_to_grid(leader.global_position)):
				if not GameState.refill_canteens_at_water(GameState.selected_index):
					GameState.notify("No canteen to fill — pick one up first.")
