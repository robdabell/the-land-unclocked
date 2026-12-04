extends CharacterBody2D
class_name PartyMember

const SPEED := 115.0
const FOLLOW_DISTANCE := 30.0

@export var member_id: String = "mira"
@export var sprite_path: String = "res://assets/sprites/char_mira.png"

var is_selected := false
var follow_target: Node2D
var party_index := 0
var world: WorldMap

@onready var sprite: Sprite2D = $Sprite2D
@onready var select_ring: Polygon2D = $SelectRing
@onready var name_label: Label = $NameLabel


func setup(index: int, data: Dictionary, selected: bool, world_ref: WorldMap) -> void:
	party_index = index
	world = world_ref
	member_id = String(data["id"])
	sprite_path = "res://assets/sprites/char_%s.png" % member_id
	if sprite:
		sprite.texture = load(sprite_path)
	if name_label:
		name_label.text = String(data["display_name"])
	set_selected(selected)


func _ready() -> void:
	add_to_group("party_members")
	if sprite and sprite_path != "":
		sprite.texture = load(sprite_path)
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 0
	select_ring.visible = is_selected


func set_selected(value: bool) -> void:
	is_selected = value
	if select_ring:
		select_ring.visible = value


func set_follow_target(target: Node2D) -> void:
	follow_target = target


func _physics_process(delta: float) -> void:
	var desired := Vector2.ZERO
	if is_selected:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir != Vector2.ZERO:
			desired = dir.normalized() * SPEED
			GameState.apply_hunger(0.01, party_index)
	elif follow_target != null:
		var offset := global_position.distance_to(follow_target.global_position)
		if offset > FOLLOW_DISTANCE:
			var dir := (follow_target.global_position - global_position).normalized()
			var side := Vector2(-dir.y, dir.x) * float((party_index % 2) * 2 - 1) * 10.0
			desired = dir * SPEED * 0.9 + side * 0.15

	var before := global_position
	var intended := before + desired * delta
	if world:
		var clamped := world.clamp_movement(before, intended)
		velocity = (clamped - before) / maxf(delta, 0.0001)
	else:
		velocity = desired

	move_and_slide()
	z_index = int(global_position.y) + (20 if is_selected else 0)
