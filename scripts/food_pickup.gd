extends Area2D
class_name FoodPickup

var cell := Vector2i.ZERO
var taken := false


func setup(at_cell: Vector2i) -> void:
	cell = at_cell
	global_position = Iso.grid_to_world(at_cell) + Vector2(0, -10)
	monitoring = true
	monitorable = true


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	if taken:
		return
	# Distance fallback so pickups work even if physics sync lags.
	for body in get_tree().get_nodes_in_group("party_members"):
		if body is PartyMember and (body as PartyMember).is_selected:
			if global_position.distance_to(body.global_position) <= 22.0:
				_collect()
				return


func _on_body_entered(body: Node2D) -> void:
	if body is PartyMember and (body as PartyMember).is_selected:
		_collect()


func _collect() -> void:
	if taken:
		return
	taken = true
	GameState.heal_from_food(28.0)
	queue_free()
