extends GutTest
## Product intent: splash can be dismissed without script errors.


func before_each() -> void:
	GameState.reset_run()


func test_splash_dismiss_emits_finished_once() -> void:
	var splash: CanvasLayer = preload("res://scenes/splash.tscn").instantiate()
	add_child_autofree(splash)
	await get_tree().process_frame

	var finished_count := [0]
	splash.finished.connect(func() -> void: finished_count[0] += 1)

	assert_true(splash.has_method("dismiss"))
	splash.dismiss()
	await get_tree().process_frame

	assert_eq(finished_count[0], 1)
	assert_false(is_instance_valid(splash))
