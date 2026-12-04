extends CharacterBody2D
class_name PartyMember

const SPEED := 115.0
const FOLLOW_DISTANCE := 36.0
const ABANDON_WANDER_SPEED := 70.0

@export var member_id: String = "mira"
@export var sprite_path: String = "res://assets/sprites/char_mira.png"

var is_selected := false
var follow_target: Node2D
var party_index := 0
var world: WorldMap
var idle_time := 0.0
var abandon_dir := Vector2(1, -1).normalized()
var was_moving := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var select_ring: Polygon2D = $SelectRing
@onready var name_label: Label = $NameLabel
var speech_label: Label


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
	_ensure_speech_label()


func _ready() -> void:
	add_to_group("party_members")
	if sprite and sprite_path != "":
		sprite.texture = load(sprite_path)
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 0
	select_ring.visible = is_selected
	_ensure_speech_label()
	if not GameState.speech.is_connected(_on_speech):
		GameState.speech.connect(_on_speech)


func _ensure_speech_label() -> void:
	if speech_label:
		return
	speech_label = Label.new()
	speech_label.name = "SpeechLabel"
	speech_label.visible = false
	speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech_label.add_theme_font_size_override("font_size", 11)
	speech_label.add_theme_color_override("font_color", Color(0.98, 0.95, 0.8))
	speech_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	speech_label.add_theme_constant_override("outline_size", 4)
	speech_label.position = Vector2(-60, -70)
	speech_label.size = Vector2(120, 28)
	add_child(speech_label)


func set_selected(value: bool) -> void:
	is_selected = value
	if select_ring:
		select_ring.visible = value


func set_follow_target(target: Node2D) -> void:
	follow_target = target


func is_alive_active() -> bool:
	var m: Dictionary = GameState.party[party_index]
	return bool(m["alive"]) and not bool(m["abandoned"])


func _physics_process(delta: float) -> void:
	var m: Dictionary = GameState.party[party_index]
	if not bool(m["alive"]):
		velocity = Vector2.ZERO
		visible = true
		modulate = Color(0.45, 0.45, 0.5, 0.7)
		return

	if bool(m["abandoned"]):
		_wander_abandoned(delta)
		return

	if bool(m["mourning"]):
		velocity = Vector2.ZERO
		idle_time += delta
		if idle_time > 14.0:
			GameState.clear_mourning(party_index)
		move_and_slide()
		return

	var desired := Vector2.ZERO
	var lag := float(m["follow_lag"])
	## Fatigue slows everyone; despondent Joss is worse.
	var energy_factor := clampf(float(m["energy"]) / 100.0, 0.35, 1.0)
	if bool(m["despondent"]):
		energy_factor *= 0.55
	var speed := SPEED * energy_factor / maxf(lag * 0.85, 0.55)

	if bool(m["resting"]) and not is_selected:
		## Sit / rest in place until energy recovers via GameState tick.
		desired = Vector2.ZERO
		idle_time += delta
	elif is_selected:
		if bool(m["mourning"]):
			desired = Vector2.ZERO
		else:
			var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
			if dir != Vector2.ZERO:
				desired = dir.normalized() * speed
				idle_time = 0.0
				## Light energy tax while steering (bulk drain is in tick_needs).
				GameState.party[party_index]["energy"] = clampf(float(m["energy"]) - 0.012, 0.0, 100.0)
			else:
				idle_time += delta
				## Leader idle long enough → rest (WTSS-like).
				if idle_time > 2.8:
					GameState.party[party_index]["resting"] = true
	elif follow_target != null:
		## Couple glue: Joss sticks closer to Wren when she leads / is nearby.
		var follow_dist := FOLLOW_DISTANCE
		if String(m["couple_id"]) != "" and follow_target is PartyMember:
			var other := follow_target as PartyMember
			if other.member_id == String(m["couple_id"]):
				follow_dist = 22.0
		var offset := global_position.distance_to(follow_target.global_position)
		## Lag: tired followers wait longer before closing the gap.
		var start_follow := follow_dist + 10.0 * lag
		if offset > start_follow and float(m["energy"]) > 16.0:
			var dir := (follow_target.global_position - global_position).normalized()
			var side := Vector2(-dir.y, dir.x) * float((party_index % 2) * 2 - 1) * 10.0
			desired = dir * speed * 0.9 + side * 0.15
			GameState.party[party_index]["resting"] = false
			idle_time = 0.0
		else:
			idle_time += delta
			if float(m["energy"]) < 22.0:
				GameState.party[party_index]["resting"] = true

	was_moving = desired.length() > 1.0
	var before := global_position
	var intended := before + desired * delta
	if world:
		var clamped := world.clamp_movement(before, intended)
		## Swamp tax: moving through marsh costs extra energy.
		var cell := Iso.world_to_grid(clamped)
		if world.is_walkable(cell) and cell in world.swamp_cells and was_moving:
			GameState.party[party_index]["energy"] = clampf(
				float(GameState.party[party_index]["energy"]) - 0.02, 0.0, 100.0
			)
		velocity = (clamped - before) / maxf(delta, 0.0001)
	else:
		velocity = desired

	move_and_slide()
	z_index = int(global_position.y) + (20 if is_selected else 0)
	_update_rest_pose()


func _wander_abandoned(delta: float) -> void:
	## Walk a plateau route alone — poorly.
	modulate = Color(0.85, 0.75, 0.7, 1)
	var before := global_position
	var intended := before + abandon_dir * ABANDON_WANDER_SPEED * delta
	if world:
		var clamped := world.clamp_movement(before, intended)
		if clamped == before:
			abandon_dir = Vector2(abandon_dir.y, -abandon_dir.x)
			clamped = world.clamp_movement(before, before + abandon_dir * ABANDON_WANDER_SPEED * delta)
		velocity = (clamped - before) / maxf(delta, 0.0001)
	else:
		velocity = abandon_dir * ABANDON_WANDER_SPEED
	move_and_slide()
	z_index = int(global_position.y)


func _update_rest_pose() -> void:
	if sprite == null:
		return
	if bool(GameState.party[party_index]["resting"]):
		sprite.rotation_degrees = 12.0 if not is_selected else 6.0
	else:
		sprite.rotation_degrees = 0.0


func _on_speech(index: int, text: String) -> void:
	if index != party_index:
		return
	_ensure_speech_label()
	speech_label.text = text
	speech_label.visible = true
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		if is_instance_valid(speech_label):
			speech_label.visible = false
	)
