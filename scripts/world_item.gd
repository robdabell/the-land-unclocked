extends Area2D
class_name WorldItem
## Ground object: pick via inventory action (E menu / interact), not auto-walk-over.
## Stage 2 still allows interact-near pickup while the world keeps running.

var item_id := -1
var cell := Vector2i.ZERO
var kind := "food"

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label


func setup(id: int, at_cell: Vector2i, item_kind: String) -> void:
	item_id = id
	cell = at_cell
	kind = item_kind
	global_position = Iso.grid_to_world(at_cell) + Vector2(0, -10)
	monitoring = true
	monitorable = true
	_apply_visual()


func _ready() -> void:
	if sprite and sprite.texture == null:
		_apply_visual()
	if not GameState.inventory_changed.is_connected(_on_inventory_changed):
		GameState.inventory_changed.connect(_on_inventory_changed)


func _apply_visual() -> void:
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)
	var path := "res://assets/sprites/food.png"
	match kind:
		"food":
			path = "res://assets/sprites/food.png"
		"canteen", "water":
			path = "res://assets/sprites/item_canteen.png"
		"bag":
			path = "res://assets/sprites/item_bag.png"
		"firstaid":
			path = "res://assets/sprites/item_firstaid.png"
	sprite.texture = load(path)
	sprite.centered = true
	if label == null:
		label = Label.new()
		label.name = "Label"
		label.position = Vector2(-28, -36)
		label.size = Vector2(56, 14)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 9)
		add_child(label)
	label.text = String(kind)


func try_pickup_by(member: PartyMember) -> bool:
	if item_id < 0:
		return false
	if global_position.distance_to(member.global_position) > 28.0:
		return false
	return GameState.pickup_ground_item(item_id, member.party_index)


func _on_inventory_changed() -> void:
	if item_id >= 0 and item_id < GameState.ground_items.size():
		if bool(GameState.ground_items[item_id]["taken"]):
			queue_free()
