extends CanvasLayer
## Brief branded title card using the locked plateau emblem.

signal finished

@onready var root: Control = $Root
@onready var emblem: TextureRect = $Root/Center/Emblem


func _ready() -> void:
	layer = 100
	if emblem and emblem.texture == null:
		emblem.texture = load("res://assets/brand/logo-plateau-emblem.jpg")
	root.modulate.a = 1.0
	await get_tree().create_timer(1.8).timeout
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 0.0, 0.7)
	await tween.finished
	finished.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed():
		finished.emit()
		queue_free()
