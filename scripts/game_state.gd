extends Node
## Shared run state for Stage 2 — needs loop, inventory, party drama, day/night.

signal party_changed
signal status_message(text: String)
signal slice_completed
signal stats_changed
signal speech(member_index: int, text: String)
signal inventory_changed
signal member_abandoned(member_index: int)
signal member_died(member_index: int)
signal day_changed(day: int, is_night: bool)

const SLOT_BASE := 4
const SLOT_BAG_BONUS := 4
const HAILING_DISTANCE := 90.0
const DAY_LENGTH_SEC := 180.0 ## ~3 minutes per in-game day
const NIGHT_START_HOUR := 20.0
const DAY_START_HOUR := 6.0
const NEEDS_TICK_SEC := 2.0

var day := 1
var time_of_day := 8.0 ## hours 0–24; start mid-morning after crash
var day_timer := 0.0
var selected_index := 0
var food_collected := 0
var water_collected := 0
var bridge_crossed := false
var hazard_encountered := false
var fork_taken := "" ## "swamp" | "ridge" | ""
var slice_complete := false
var last_message := "Crash site. Gather the party — the plateau splits beyond the bridge."
var inventory_open := false
var inventory_focus_index := 0 ## whose pack is shown (must be in hailing range)
var ground_items: Array[Dictionary] = [] ## { id, kind, cell, world_pos?, taken }

## Party entries carry asymmetric temperament + full needs + inventory.
var party: Array[Dictionary] = []


func _ready() -> void:
	_reset_party()


func reset_run() -> void:
	day = 1
	time_of_day = 8.0
	day_timer = 0.0
	food_collected = 0
	water_collected = 0
	bridge_crossed = false
	hazard_encountered = false
	fork_taken = ""
	slice_complete = false
	inventory_open = false
	inventory_focus_index = 0
	ground_items.clear()
	last_message = "Crash site. Gather the party — the plateau splits beyond the bridge."
	_reset_party()


func _reset_party() -> void:
	## Complaint order when needs equal: Calder → Wren → Joss → Mira (Clive→Gloria→Dirk→Jarret).
	## patience_limit: higher = complains sooner (Calder ~160, Mira ~96).
	party = [
		_make_member("mira", "Mira", "Pilot", {
			"hunger": 72.0, "thirst": 70.0, "energy": 85.0, "patience": 90.0,
			"patience_limit": 96.0, "complaint_priority": 3,
			"follow_lag": 0.85, "greed": 0.1, "couple_id": "",
			"start_items": [{"kind": "food", "name": "Ration tin"}],
		}),
		_make_member("calder", "Calder", "Navigator", {
			"hunger": 58.0, "thirst": 55.0, "energy": 70.0, "patience": 75.0,
			"patience_limit": 160.0, "complaint_priority": 0,
			"follow_lag": 1.35, "greed": 0.85, "couple_id": "",
			"start_items": [],
		}),
		_make_member("wren", "Wren", "Medic", {
			"hunger": 68.0, "thirst": 72.0, "energy": 80.0, "patience": 88.0,
			"patience_limit": 120.0, "complaint_priority": 1,
			"follow_lag": 1.0, "greed": 0.15, "couple_id": "joss",
			"start_items": [{"kind": "firstaid", "name": "Field kit"}],
		}),
		_make_member("joss", "Joss", "Scout", {
			"hunger": 65.0, "thirst": 68.0, "energy": 90.0, "patience": 85.0,
			"patience_limit": 110.0, "complaint_priority": 2,
			"follow_lag": 0.75, "greed": 0.2, "couple_id": "wren",
			"start_items": [{"kind": "canteen", "name": "Canteen", "charges": 2}],
		}),
	]
	selected_index = 0
	party_changed.emit()
	stats_changed.emit()
	inventory_changed.emit()


func _make_member(id: String, display_name: String, role: String, stats: Dictionary) -> Dictionary:
	var inv: Array = []
	for item in stats.get("start_items", []):
		inv.append(item.duplicate(true))
	return {
		"id": id,
		"display_name": display_name,
		"role": role,
		"health": 100.0,
		"max_health": 100.0,
		"hunger": float(stats["hunger"]),
		"max_hunger": 100.0,
		"thirst": float(stats["thirst"]),
		"max_thirst": 100.0,
		"energy": float(stats["energy"]),
		"max_energy": 100.0,
		"patience": float(stats["patience"]),
		"max_patience": 100.0,
		"patience_limit": float(stats["patience_limit"]),
		"complaint_priority": int(stats["complaint_priority"]),
		"follow_lag": float(stats["follow_lag"]),
		"greed": float(stats["greed"]),
		"couple_id": String(stats["couple_id"]),
		"alive": true,
		"abandoned": false,
		"resting": false,
		"mourning": false,
		"despondent": false,
		"has_bag": false,
		"inventory": inv,
		"last_speech": "",
		"speech_cooldown": 0.0,
	}


func selected() -> Dictionary:
	return party[selected_index]


func living_indices() -> Array[int]:
	var out: Array[int] = []
	for i in party.size():
		if bool(party[i]["alive"]) and not bool(party[i]["abandoned"]):
			out.append(i)
	return out


func is_controllable(index: int) -> bool:
	if index < 0 or index >= party.size():
		return false
	return bool(party[index]["alive"]) and not bool(party[index]["abandoned"]) and not bool(party[index]["mourning"])


func set_selected(index: int) -> void:
	index = clampi(index, 0, party.size() - 1)
	if not is_controllable(index):
		var living := living_indices()
		if living.is_empty():
			return
		## Prefer nearest living index to the requested slot.
		var best := living[0]
		var best_d := absi(best - index)
		for i in living:
			var d := absi(i - index)
			if d < best_d:
				best = i
				best_d = d
		index = best
	selected_index = index
	inventory_focus_index = index
	party_changed.emit()
	notify("Leading: %s (%s)" % [selected()["display_name"], selected()["role"]])


func cycle_selected(delta: int = 1) -> void:
	var living := living_indices()
	if living.is_empty():
		return
	var pos := living.find(selected_index)
	if pos < 0:
		pos = 0
	var next := living[(pos + delta) % living.size()]
	set_selected(next)


func notify(text: String) -> void:
	last_message = text
	status_message.emit(text)


func slot_capacity(index: int) -> int:
	var cap := SLOT_BASE
	if bool(party[index]["has_bag"]):
		cap += SLOT_BAG_BONUS
	return cap


func inventory_free_slots(index: int) -> int:
	return slot_capacity(index) - (party[index]["inventory"] as Array).size()


## Continuous needs tick — call from main every NEEDS_TICK_SEC.
func tick_needs(resting_leader: bool, leader_moving: bool) -> void:
	for i in party.size():
		if not bool(party[i]["alive"]) or bool(party[i]["abandoned"]):
			continue
		var m: Dictionary = party[i]
		m["speech_cooldown"] = maxf(0.0, float(m["speech_cooldown"]) - NEEDS_TICK_SEC)

		## Hunger + thirst always drain; night drains thirst a bit faster (cold air / dry mouth).
		var thirst_rate := 1.1 if is_night() else 0.9
		var hunger_rate := 0.85
		m["hunger"] = clampf(float(m["hunger"]) - hunger_rate, 0.0, float(m["max_hunger"]))
		m["thirst"] = clampf(float(m["thirst"]) - thirst_rate, 0.0, float(m["max_thirst"]))

		## Energy: walk drains, idle recovers, rest recovers 2×.
		var is_resting := bool(m["resting"]) or (i == selected_index and resting_leader and not leader_moving)
		if i == selected_index and leader_moving:
			m["energy"] = clampf(float(m["energy"]) - 1.6, 0.0, float(m["max_energy"]))
			m["resting"] = false
		elif is_resting:
			m["energy"] = clampf(float(m["energy"]) + 3.2, 0.0, float(m["max_energy"]))
			m["resting"] = true
		else:
			m["energy"] = clampf(float(m["energy"]) + 1.4, 0.0, float(m["max_energy"]))
			if float(m["energy"]) > 35.0:
				m["resting"] = false

		## Patience: falls while party rests (unless starving), rises when making progress.
		var hungry := float(m["hunger"]) < 25.0 or float(m["thirst"]) < 25.0
		if resting_leader and not leader_moving and not hungry:
			m["patience"] = clampf(float(m["patience"]) - 2.4, 0.0, float(m["max_patience"]))
		elif leader_moving:
			m["patience"] = clampf(float(m["patience"]) + 1.2, 0.0, float(m["max_patience"]))
		else:
			m["patience"] = clampf(float(m["patience"]) + 0.4, 0.0, float(m["max_patience"]))

		## Starvation / dehydration → strength drain.
		if float(m["hunger"]) <= 0.0 or float(m["thirst"]) <= 0.0:
			m["health"] = clampf(float(m["health"]) - 1.5, 0.0, float(m["max_health"]))

		## Exhaustion → forced sit.
		if float(m["energy"]) < 18.0:
			m["resting"] = true

		party[i] = m
		_maybe_abandon(i)
		if float(party[i]["health"]) <= 0.0:
			_kill_member(i, "collapsed")

	## Complaints in temperament order (Calder first when needs are equal).
	var order: Array[int] = []
	for i in party.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return int(party[a]["complaint_priority"]) < int(party[b]["complaint_priority"])
	)
	for i in order:
		if bool(party[i]["alive"]) and not bool(party[i]["abandoned"]):
			_maybe_complain(i)

	stats_changed.emit()


func _maybe_complain(index: int) -> void:
	var m: Dictionary = party[index]
	if float(m["speech_cooldown"]) > 0.0:
		return
	var deficit := float(m["patience_limit"]) - float(m["patience"])
	## Complain when patience is below character limit (higher limit → complains sooner).
	if float(m["patience"]) >= float(m["patience_limit"]) * 0.55 and float(m["hunger"]) > 30.0 and float(m["thirst"]) > 30.0 and float(m["energy"]) > 25.0:
		return

	var line := ""
	if float(m["thirst"]) < 28.0:
		line = _speech_line(index, "thirst")
	elif float(m["hunger"]) < 28.0:
		line = _speech_line(index, "hunger")
	elif float(m["energy"]) < 25.0:
		line = _speech_line(index, "tired")
	elif float(m["patience"]) < float(m["patience_limit"]) * 0.45:
		line = _speech_line(index, "impatient")
	else:
		return

	## Calder (priority 0) always gets first word when multiple would speak — handled by cooldown stagger.
	m["last_speech"] = line
	m["speech_cooldown"] = 8.0 + float(m["complaint_priority"]) * 1.5
	party[index] = m
	speech.emit(index, line)
	if index != selected_index:
		notify("%s: \"%s\"" % [m["display_name"], line])


func _speech_line(index: int, kind: String) -> String:
	var id := String(party[index]["id"])
	match kind:
		"thirst":
			match id:
				"calder":
					return "I'm parched, damn it!"
				"wren":
					return "We need water soon."
				"joss":
					return "Throat's dust. Any stream?"
				_:
					return "Ration the canteen — keep moving."
		"hunger":
			match id:
				"calder":
					return "Where's the food? I carried nothing!"
				"wren":
					return "A bite would help everyone."
				"joss":
					return "Stomach's empty. Hunt later?"
				_:
					return "Eat when we can. Not yet."
		"tired":
			match id:
				"calder":
					return "I need to sit. Now."
				"wren":
					return "Just… a moment to rest."
				"joss":
					return "Legs burning. Short break?"
				_:
					return "Hold formation. Rest at the next safe ground."
		_:
			match id:
				"calder":
					return "This is taking forever!"
				"wren":
					return "Are we making progress?"
				"joss":
					return "Path's longer than it looked."
				_:
					return "Steady. The pass is still ahead."


func _maybe_abandon(index: int) -> void:
	if index == selected_index:
		return
	var m: Dictionary = party[index]
	if bool(m["abandoned"]) or not bool(m["alive"]):
		return
	if float(m["patience"]) > 8.0:
		return
	## Patience broken — leave the party.
	m["abandoned"] = true
	m["resting"] = false
	m["last_speech"] = "I've had enough — I'm going alone."
	party[index] = m
	speech.emit(index, String(m["last_speech"]))
	notify("%s abandons the party!" % m["display_name"])
	member_abandoned.emit(index)
	_couple_reaction_on_loss(index, "abandoned")


func _kill_member(index: int, reason: String) -> void:
	var m: Dictionary = party[index]
	if not bool(m["alive"]):
		return
	m["alive"] = false
	m["health"] = 0.0
	m["resting"] = false
	party[index] = m
	notify("%s is down (%s)." % [m["display_name"], reason])
	member_died.emit(index)
	_couple_reaction_on_loss(index, "died")
	if index == selected_index:
		_transfer_leadership()


func _couple_reaction_on_loss(lost_index: int, kind: String) -> void:
	var lost_id := String(party[lost_index]["id"])
	for i in party.size():
		if i == lost_index:
			continue
		if not bool(party[i]["alive"]) or bool(party[i]["abandoned"]):
			continue
		if String(party[i]["couple_id"]) != lost_id:
			continue
		var partner: Dictionary = party[i]
		if kind == "died":
			## Wren mourns at body (briefly uncontrollable); Joss goes despondent.
			if String(partner["id"]) == "wren":
				partner["mourning"] = true
				partner["last_speech"] = "Joss… no—"
				partner["speech_cooldown"] = 12.0
				notify("Wren kneels in grief. Lead someone else for now.")
			elif String(partner["id"]) == "joss":
				partner["despondent"] = true
				partner["patience"] = minf(float(partner["patience"]), 20.0)
				partner["energy"] = minf(float(partner["energy"]), 30.0)
				partner["last_speech"] = "…without Wren, what's the point."
				partner["follow_lag"] = float(partner["follow_lag"]) * 1.8
				notify("Joss goes hollow. He'll barely keep up.")
			speech.emit(i, String(partner["last_speech"]))
		party[i] = partner
		if bool(partner.get("mourning", false)) and i == selected_index:
			_transfer_leadership()
	party_changed.emit()
	stats_changed.emit()


func clear_mourning(index: int) -> void:
	if index < 0 or index >= party.size():
		return
	party[index]["mourning"] = false
	party_changed.emit()


func _transfer_leadership() -> void:
	var living := living_indices()
	## Prefer non-mourning.
	for i in living:
		if not bool(party[i]["mourning"]):
			selected_index = i
			inventory_focus_index = i
			party_changed.emit()
			notify("You take control of %s." % party[i]["display_name"])
			return
	if not living.is_empty():
		selected_index = living[0]
		inventory_focus_index = living[0]
		party_changed.emit()
		notify("Only %s remains." % party[living[0]]["display_name"])
	else:
		notify("The expedition is lost. No one left to lead.")
		## Soft fail — still allow complete_slice false; player stuck.


## Legacy helpers kept for Stage 1 tests / gradual migration.
func apply_hunger(amount: float, index: int = -1) -> void:
	var targets: Array[int] = []
	if index < 0:
		for i in party.size():
			targets.append(i)
	else:
		targets.append(index)
	for i in targets:
		if not bool(party[i]["alive"]):
			continue
		party[i]["hunger"] = clampf(float(party[i]["hunger"]) - amount, 0.0, float(party[i]["max_hunger"]))
		if float(party[i]["hunger"]) <= 0.0:
			party[i]["health"] = clampf(float(party[i]["health"]) - amount * 0.5, 0.0, float(party[i]["max_health"]))
	stats_changed.emit()


## Stage 1 API: shared ration. Stage 2 prefers use_item on a single character.
func heal_from_food(amount: float = 25.0) -> void:
	food_collected += 1
	for i in party.size():
		if not bool(party[i]["alive"]):
			continue
		party[i]["hunger"] = clampf(float(party[i]["hunger"]) + amount, 0.0, float(party[i]["max_hunger"]))
	stats_changed.emit()
	notify("Food shared. Spirits (and stomachs) lift. (+%d ration)" % food_collected)


func restore_hunger(index: int, amount: float) -> void:
	if index < 0 or index >= party.size():
		return
	party[index]["hunger"] = clampf(float(party[index]["hunger"]) + amount, 0.0, float(party[index]["max_hunger"]))
	food_collected += 1
	stats_changed.emit()


func restore_thirst(index: int, amount: float) -> void:
	if index < 0 or index >= party.size():
		return
	party[index]["thirst"] = clampf(float(party[index]["thirst"]) + amount, 0.0, float(party[index]["max_thirst"]))
	water_collected += 1
	stats_changed.emit()


func restore_health(index: int, amount: float) -> void:
	if index < 0 or index >= party.size():
		return
	party[index]["health"] = clampf(float(party[index]["health"]) + amount, 0.0, float(party[index]["max_health"]))
	stats_changed.emit()


func damage_member(index: int, amount: float, reason: String) -> void:
	if index < 0 or index >= party.size() or not bool(party[index]["alive"]):
		return
	party[index]["health"] = clampf(float(party[index]["health"]) - amount, 0.0, float(party[index]["max_health"]))
	hazard_encountered = true
	stats_changed.emit()
	notify(reason)
	if float(party[index]["health"]) <= 0.0:
		_kill_member(index, "wounds")


func damage_party(amount: float, reason: String) -> void:
	for i in party.size():
		if bool(party[i]["alive"]) and not bool(party[i]["abandoned"]):
			party[i]["health"] = clampf(float(party[i]["health"]) - amount, 0.0, float(party[i]["max_health"]))
			if float(party[i]["health"]) <= 0.0:
				_kill_member(i, "wounds")
	hazard_encountered = true
	stats_changed.emit()
	notify(reason)


func mark_bridge_crossed() -> void:
	if bridge_crossed:
		return
	bridge_crossed = true
	apply_hunger(2.0)
	for i in party.size():
		party[i]["energy"] = clampf(float(party[i]["energy"]) - 3.0, 0.0, 100.0)
	stats_changed.emit()
	notify("The bridge groans but holds. Beyond: swamp west, ridge east.")


func mark_fork(which: String) -> void:
	if fork_taken == which:
		return
	if fork_taken == "":
		fork_taken = which
		if which == "swamp":
			notify("You take the marsh path — soft ground, water nearby.")
		else:
			notify("You take the dry ridge — faster, but the beast hunts here.")


func complete_slice() -> void:
	if slice_complete:
		return
	slice_complete = true
	var survivors := living_indices().size()
	var pct := int(round((float(survivors) / float(party.size())) * 70.0 + (20.0 if bridge_crossed else 0.0)))
	notify("Mountain pass ahead — Stage 2 ordeal complete. %d survivor(s), ~%d%%." % [survivors, pct])
	slice_completed.emit()


## --- Day / night -----------------------------------------------------------

func is_night() -> bool:
	return time_of_day >= NIGHT_START_HOUR or time_of_day < DAY_START_HOUR


func advance_clock(delta: float) -> void:
	day_timer += delta
	## Map real seconds onto a day length.
	var hours_per_sec := 24.0 / DAY_LENGTH_SEC
	var prev_day := day
	var was_night := is_night()
	time_of_day += delta * hours_per_sec
	while time_of_day >= 24.0:
		time_of_day -= 24.0
		day += 1
	if day != prev_day or was_night != is_night():
		day_changed.emit(day, is_night())
		if day != prev_day:
			notify("Dawn of day %d. The plateau does not forgive delay." % day)
		elif is_night():
			notify("Night falls. Rest if you can — pushing on costs more.")
		stats_changed.emit()


## --- Inventory -------------------------------------------------------------

func toggle_inventory() -> void:
	inventory_open = not inventory_open
	if inventory_open:
		inventory_focus_index = selected_index
		notify("Pack open — world still turns. [P] pick · [Q] drop · [F] use · [C] hail · [E] close")
	else:
		notify("Pack closed.")
	inventory_changed.emit()


func set_inventory_focus(index: int) -> void:
	if is_controllable(index) or (bool(party[index]["alive"]) and not bool(party[index]["abandoned"])):
		inventory_focus_index = index
		inventory_changed.emit()


func can_hail(leader_pos: Vector2, member_pos: Vector2) -> bool:
	return leader_pos.distance_to(member_pos) <= HAILING_DISTANCE


func register_ground_item(kind: String, cell: Vector2i, item_name: String = "", extra: Dictionary = {}) -> int:
	var item := {
		"id": ground_items.size(),
		"kind": kind,
		"name": item_name if item_name != "" else _default_item_name(kind),
		"cell": cell,
		"taken": false,
	}
	for k in extra:
		item[k] = extra[k]
	ground_items.append(item)
	inventory_changed.emit()
	return int(item["id"])


func _default_item_name(kind: String) -> String:
	match kind:
		"food":
			return "Ration tin"
		"canteen":
			return "Canteen"
		"water":
			return "Water skin"
		"bag":
			return "Travel bag"
		"firstaid":
			return "Field kit"
		_:
			return kind.capitalize()


func pickup_ground_item(item_id: int, carrier_index: int = -1) -> bool:
	if carrier_index < 0:
		carrier_index = selected_index
	if item_id < 0 or item_id >= ground_items.size():
		return false
	var g: Dictionary = ground_items[item_id]
	if bool(g["taken"]):
		return false
	if inventory_free_slots(carrier_index) <= 0 and String(g["kind"]) != "bag":
		notify("%s's pack is full." % party[carrier_index]["display_name"])
		return false

	if String(g["kind"]) == "bag":
		party[carrier_index]["has_bag"] = true
		g["taken"] = true
		ground_items[item_id] = g
		notify("%s shoulders the travel bag (+%d slots)." % [party[carrier_index]["display_name"], SLOT_BAG_BONUS])
		inventory_changed.emit()
		stats_changed.emit()
		return true

	var carried := {"kind": String(g["kind"]), "name": String(g["name"])}
	if g.has("charges"):
		carried["charges"] = g["charges"]
	(party[carrier_index]["inventory"] as Array).append(carried)
	g["taken"] = true
	ground_items[item_id] = g
	notify("%s picks up %s." % [party[carrier_index]["display_name"], carried["name"]])
	inventory_changed.emit()
	return true


func drop_inventory_slot(carrier_index: int, slot: int, at_cell: Vector2i) -> bool:
	var inv: Array = party[carrier_index]["inventory"]
	if slot < 0 or slot >= inv.size():
		return false
	var item: Dictionary = inv[slot]
	inv.remove_at(slot)
	party[carrier_index]["inventory"] = inv
	register_ground_item(String(item["kind"]), at_cell, String(item.get("name", "")), item)
	## register adds a fresh entry; mark the last one's extras already merged.
	notify("%s drops %s." % [party[carrier_index]["display_name"], item.get("name", item["kind"])])
	inventory_changed.emit()
	return true


func use_inventory_slot(carrier_index: int, slot: int) -> bool:
	var inv: Array = party[carrier_index]["inventory"]
	if slot < 0 or slot >= inv.size():
		return false
	var item: Dictionary = inv[slot]
	var kind := String(item["kind"])
	var used := false
	match kind:
		"food":
			restore_hunger(carrier_index, 32.0)
			notify("%s eats %s. Hunger eases — thirst unchanged." % [party[carrier_index]["display_name"], item.get("name", "food")])
			used = true
		"water", "canteen":
			var charges := int(item.get("charges", 1))
			restore_thirst(carrier_index, 36.0)
			charges -= 1
			if charges <= 0:
				used = true
				notify("%s drinks. Canteen empty." % party[carrier_index]["display_name"])
			else:
				item["charges"] = charges
				inv[slot] = item
				party[carrier_index]["inventory"] = inv
				notify("%s drinks. %d sip(s) left." % [party[carrier_index]["display_name"], charges])
				inventory_changed.emit()
				return true
		"firstaid":
			restore_health(carrier_index, 40.0)
			notify("%s binds wounds with the field kit." % party[carrier_index]["display_name"])
			used = true
		_:
			notify("Cannot use %s here." % item.get("name", kind))
			return false
	if used:
		inv.remove_at(slot)
		party[carrier_index]["inventory"] = inv
		inventory_changed.emit()
	return used


func refill_canteens_at_water(carrier_index: int) -> bool:
	var inv: Array = party[carrier_index]["inventory"]
	var any := false
	for i in inv.size():
		var item: Dictionary = inv[i]
		if String(item["kind"]) in ["canteen", "water"]:
			item["charges"] = 3
			inv[i] = item
			any = true
	if any:
		party[carrier_index]["inventory"] = inv
		restore_thirst(carrier_index, 15.0)
		notify("%s refills at the water's edge." % party[carrier_index]["display_name"])
		inventory_changed.emit()
	return any


func nearest_ground_item(cell: Vector2i, max_chebyshev: int = 1) -> int:
	var best := -1
	var best_d := 999
	for g in ground_items:
		if bool(g["taken"]):
			continue
		var c: Vector2i = g["cell"]
		var d := maxi(absi(c.x - cell.x), absi(c.y - cell.y))
		if d <= max_chebyshev and d < best_d:
			best_d = d
			best = int(g["id"])
	return best
