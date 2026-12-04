extends Node
## Shared run state for the Stage 1 vertical slice.

signal party_changed
signal status_message(text: String)
signal slice_completed
signal stats_changed

var day := 1
var selected_index := 0
var food_collected := 0
var bridge_crossed := false
var hazard_encountered := false
var slice_complete := false
var last_message := "Crash site. Gather the party and head up-canyon."

## Party dictionary entries: { id, display_name, role, health, hunger, max_health, max_hunger }
var party: Array[Dictionary] = []


func _ready() -> void:
	_reset_party()


## Full run reset (tests / future restart). Restores party and objective flags.
func reset_run() -> void:
	day = 1
	food_collected = 0
	bridge_crossed = false
	hazard_encountered = false
	slice_complete = false
	last_message = "Crash site. Gather the party and head up-canyon."
	_reset_party()


func _reset_party() -> void:
	party = [
		{"id": "mira", "display_name": "Mira", "role": "Pilot", "health": 100.0, "hunger": 70.0, "max_health": 100.0, "max_hunger": 100.0},
		{"id": "calder", "display_name": "Calder", "role": "Navigator", "health": 100.0, "hunger": 65.0, "max_health": 100.0, "max_hunger": 100.0},
		{"id": "wren", "display_name": "Wren", "role": "Medic", "health": 100.0, "hunger": 75.0, "max_health": 100.0, "max_hunger": 100.0},
		{"id": "joss", "display_name": "Joss", "role": "Scout", "health": 100.0, "hunger": 60.0, "max_health": 100.0, "max_hunger": 100.0},
	]
	selected_index = 0
	party_changed.emit()
	stats_changed.emit()


func selected() -> Dictionary:
	return party[selected_index]


func set_selected(index: int) -> void:
	selected_index = clampi(index, 0, party.size() - 1)
	party_changed.emit()
	notify("Leading: %s (%s)" % [selected()["display_name"], selected()["role"]])


func cycle_selected(delta: int = 1) -> void:
	set_selected((selected_index + delta) % party.size())


func notify(text: String) -> void:
	last_message = text
	status_message.emit(text)


func apply_hunger(amount: float, index: int = -1) -> void:
	var targets: Array[int] = []
	if index < 0:
		for i in party.size():
			targets.append(i)
	else:
		targets.append(index)
	for i in targets:
		party[i]["hunger"] = clampf(float(party[i]["hunger"]) - amount, 0.0, float(party[i]["max_hunger"]))
		if float(party[i]["hunger"]) <= 0.0:
			party[i]["health"] = clampf(float(party[i]["health"]) - amount * 0.5, 0.0, float(party[i]["max_health"]))
	stats_changed.emit()


func heal_from_food(amount: float = 25.0) -> void:
	food_collected += 1
	for i in party.size():
		party[i]["hunger"] = clampf(float(party[i]["hunger"]) + amount, 0.0, float(party[i]["max_hunger"]))
	stats_changed.emit()
	notify("Food shared. Spirits (and stomachs) lift. (+%d ration)" % food_collected)


func damage_party(amount: float, reason: String) -> void:
	for i in party.size():
		party[i]["health"] = clampf(float(party[i]["health"]) - amount, 0.0, float(party[i]["max_health"]))
	hazard_encountered = true
	stats_changed.emit()
	notify(reason)


func mark_bridge_crossed() -> void:
	if bridge_crossed:
		return
	bridge_crossed = true
	apply_hunger(4.0)
	notify("The bridge groans but holds. Keep moving.")


func complete_slice() -> void:
	if slice_complete:
		return
	slice_complete = true
	notify("Canyon mouth ahead — Stage 1 slice complete.")
	slice_completed.emit()
