extends Area2D
class_name HazardDino
## Patrols the direct canyon lane. Touching costs health; the rocky detour is safer.

var patrol_cells: Array[Vector2i] = []
var patrol_index := 0
var forward := true
var cooldown := 0.0
var warned := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var warning: Label = $Warning


func setup(cells: Array[Vector2i]) -> void:
	patrol_cells = cells.duplicate()
	if patrol_cells.is_empty():
		patrol_cells = [Vector2i(8, 5)]
	global_position = Iso.grid_to_world(patrol_cells[0]) + Vector2(0, -18)
	if warning:
		warning.visible = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if sprite and sprite.texture == null:
		sprite.texture = preload("res://assets/sprites/hazard_dino.png")


func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	_patrol(delta)
	if cooldown > 0.0:
		return
	for body in get_tree().get_nodes_in_group("party_members"):
		if body is PartyMember and global_position.distance_to(body.global_position) <= 28.0:
			_hit()
			return


func _patrol(delta: float) -> void:
	if patrol_cells.size() < 2:
		return
	var target := Iso.grid_to_world(patrol_cells[patrol_index]) + Vector2(0, -18)
	global_position = global_position.move_toward(target, 55.0 * delta)
	z_index = int(global_position.y)
	if global_position.distance_to(target) < 2.0:
		if forward:
			patrol_index += 1
			if patrol_index >= patrol_cells.size():
				patrol_index = patrol_cells.size() - 2
				forward = false
		else:
			patrol_index -= 1
			if patrol_index < 0:
				patrol_index = 1
				forward = true


func _on_body_entered(body: Node2D) -> void:
	if body is PartyMember:
		_hit()


func _hit() -> void:
	if cooldown > 0.0:
		return
	cooldown = 2.2
	GameState.hazard_encountered = true
	GameState.damage_party(18.0, "The ridge beast snaps close — take the rocky detour or pay in blood.")
	if warning:
		warning.visible = true
		warning.text = "DETOUR!"
		get_tree().create_timer(1.6).timeout.connect(func() -> void: warning.visible = false)
