extends Node2D
## Stage 1 vertical slice bootstrap.

@onready var world: WorldMap = $World
@onready var party: PartyController = $Party
@onready var camera: Camera2D = $Camera2D
@onready var pickups: Node2D = $Pickups
@onready var hazards: Node2D = $Hazards

var _hunger_tick := 0.0


func _ready() -> void:
	var splash: CanvasLayer = preload("res://scenes/splash.tscn").instantiate()
	add_child(splash)
	await get_tree().process_frame
	party.build_party(world.spawn_cells, world)
	_spawn_food()
	_spawn_hazard()
	party.leader_moved.connect(_on_leader_moved)
	var leader := party.get_leader()
	if leader:
		camera.global_position = leader.global_position
	GameState.notify("Wreckage behind you. North through the canyon — food, bridge, then the mouth.")


func _process(delta: float) -> void:
	_hunger_tick += delta
	if _hunger_tick >= 3.0:
		_hunger_tick = 0.0
		GameState.apply_hunger(1.2)

	var leader := party.get_leader()
	if leader:
		camera.global_position = camera.global_position.lerp(leader.global_position, 0.12)


func _spawn_food() -> void:
	var food_scene := preload("res://scenes/food_pickup.tscn")
	for cell in world.food_cells:
		var food: FoodPickup = food_scene.instantiate()
		pickups.add_child(food)
		food.setup(cell)


func _spawn_hazard() -> void:
	var hazard_scene := preload("res://scenes/hazard_dino.tscn")
	var dino: HazardDino = hazard_scene.instantiate()
	hazards.add_child(dino)
	var cells: Array[Vector2i] = world.hazard_cells.duplicate()
	if cells.is_empty():
		cells = [Vector2i(8, 5), Vector2i(9, 5), Vector2i(10, 5)]
	else:
		var base := cells[0]
		cells = [base + Vector2i(-1, 0), base, base + Vector2i(1, 0), base + Vector2i(2, 0)]
	dino.setup(cells)


func _on_leader_moved(leader: PartyMember) -> void:
	var cell := Iso.world_to_grid(leader.global_position)
	world.on_leader_cell(cell)
