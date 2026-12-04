extends CanvasLayer
## Brief branded title card using the locked plateau emblem.

signal finished

var _dismissed := false
var _fade_tween: Tween

@onready var root: Control = $Root
@onready var emblem: TextureRect = $Root/Center/Emblem


func _ready() -> void:
	layer = 100
	if emblem and emblem.texture == null:
		emblem.texture = load("res://assets/brand/logo-plateau-emblem.jpg")
	root.modulate.a = 1.0
	var timer := Timer.new()
	timer.name = "AutoFade"
	timer.one_shot = true
	timer.wait_time = 1.8
	add_child(timer)
	timer.timeout.connect(_on_auto_fade)
	timer.start()


func _on_auto_fade() -> void:
	if _dismissed or not is_instance_valid(self):
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(root, "modulate:a", 0.0, 0.7)
	_fade_tween.finished.connect(_on_fade_finished)


func _on_fade_finished() -> void:
	if _dismissed or not is_instance_valid(self):
		return
	_finish()


## Early dismiss (key/click/tests). Safe to call more than once.
func dismiss() -> void:
	if _dismissed:
		return
	var timer := get_node_or_null("AutoFade") as Timer
	if timer:
		timer.stop()
	if _fade_tween and is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_finish()


func _finish() -> void:
	if _dismissed:
		return
	_dismissed = true
	finished.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed():
		dismiss()
