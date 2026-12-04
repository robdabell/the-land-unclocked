extends GutTest
## Product intent: needs loop forces rest vs progress; Calder complains; abandonment.


func before_each() -> void:
	GameState.reset_run()


func test_calder_complains_before_mira_when_thirsty() -> void:
	## Equalize needs low; Calder has higher patience_limit / priority 0.
	for i in GameState.party.size():
		GameState.party[i]["thirst"] = 20.0
		GameState.party[i]["hunger"] = 50.0
		GameState.party[i]["energy"] = 60.0
		GameState.party[i]["patience"] = 50.0
		GameState.party[i]["speech_cooldown"] = 0.0
		GameState.party[i]["last_speech"] = ""

	var heard: Array[int] = []
	var cb := func(idx: int, _text: String) -> void:
		heard.append(idx)
	GameState.speech.connect(cb)
	GameState.tick_needs(false, true)
	GameState.speech.disconnect(cb)

	assert_gt(heard.size(), 0)
	## First speaker should be Calder (index 1) when all equally needy.
	assert_eq(heard[0], 1)


func test_resting_recovers_energy_faster_than_idle_standing() -> void:
	GameState.party[0]["energy"] = 40.0
	GameState.tick_needs(true, false) ## rest
	var after_rest := float(GameState.party[0]["energy"])
	GameState.reset_run()
	GameState.party[0]["energy"] = 40.0
	GameState.tick_needs(false, false) ## idle stand (followers recover slower path for leader)
	var after_idle := float(GameState.party[0]["energy"])
	assert_gt(after_rest, after_idle)


func test_ignoring_patience_causes_abandonment() -> void:
	GameState.party[1]["patience"] = 4.0
	GameState.party[1]["speech_cooldown"] = 0.0
	## Resting without hunger drains patience further then abandons at ≤8.
	GameState.tick_needs(true, false)
	assert_true(bool(GameState.party[1]["abandoned"]))


func test_day_counter_advances_under_clock() -> void:
	var start_day := GameState.day
	## Advance a full in-game day worth of seconds.
	GameState.advance_clock(GameState.DAY_LENGTH_SEC + 1.0)
	assert_eq(GameState.day, start_day + 1)
