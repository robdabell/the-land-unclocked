extends CanvasLayer
class_name GameHUD

@onready var title_label: Label = $Root/TopBar/TitleLabel
@onready var brand_mark: TextureRect = $Root/TopBar/BrandMark
@onready var selected_label: Label = $Root/TopBar/SelectedLabel
@onready var day_label: Label = $Root/TopBar/DayLabel
@onready var health_bar: ProgressBar = $Root/Bars/HealthBar
@onready var hunger_bar: ProgressBar = $Root/Bars/HungerBar
@onready var message_label: Label = $Root/Message
@onready var objective_label: Label = $Root/Objective
@onready var complete_panel: PanelContainer = $Root/CompletePanel
@onready var help_label: Label = $Root/Help

var thirst_bar: ProgressBar
var energy_bar: ProgressBar
var patience_bar: ProgressBar
var clock_label: Label
var inventory_panel: PanelContainer
var inventory_list: Label


func _ready() -> void:
	complete_panel.visible = false
	if title_label:
		title_label.text = "The Land Unclocked"
	if brand_mark and brand_mark.texture == null:
		brand_mark.texture = load("res://assets/brand/logo-plateau-emblem-128.png")
	_ensure_extra_bars()
	_ensure_inventory_panel()
	GameState.party_changed.connect(refresh)
	GameState.stats_changed.connect(refresh)
	GameState.status_message.connect(_on_message)
	GameState.slice_completed.connect(_on_complete)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.day_changed.connect(func(_d, _n): refresh())
	help_label.text = "WASD move · Tab/1-4 lead · E pack (P pick · Q drop · F use · C hail) · R refill at water · reach the pass"
	refresh()
	_on_message(GameState.last_message)


func _ensure_extra_bars() -> void:
	var bars: VBoxContainer = $Root/Bars
	bars.offset_top = -200.0

	thirst_bar = _add_bar(bars, "ThirstCaption", "Thirst", "ThirstBar")
	energy_bar = _add_bar(bars, "EnergyCaption", "Energy", "EnergyBar")
	patience_bar = _add_bar(bars, "PatienceCaption", "Patience", "PatienceBar")

	clock_label = Label.new()
	clock_label.name = "ClockLabel"
	clock_label.add_theme_font_size_override("font_size", 12)
	clock_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.55))
	day_label.get_parent().add_child(clock_label)


func _add_bar(bars: VBoxContainer, cap_name: String, cap_text: String, bar_name: String) -> ProgressBar:
	var cap := Label.new()
	cap.name = cap_name
	cap.text = cap_text
	cap.add_theme_font_size_override("font_size", 12)
	bars.add_child(cap)
	var bar := ProgressBar.new()
	bar.name = bar_name
	bar.custom_minimum_size = Vector2(0, 16)
	bar.max_value = 100
	bar.show_percentage = false
	bars.add_child(bar)
	return bar


func _ensure_inventory_panel() -> void:
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.visible = false
	inventory_panel.position = Vector2(980, 80)
	inventory_panel.size = Vector2(280, 220)
	var root: Control = $Root
	root.add_child(inventory_panel)
	inventory_list = Label.new()
	inventory_list.name = "InventoryList"
	inventory_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_list.add_theme_font_size_override("font_size", 13)
	inventory_panel.add_child(inventory_list)


func refresh() -> void:
	var sel := GameState.selected()
	selected_label.text = "%s — %s" % [sel["display_name"], sel["role"]]
	var tod := GameState.time_of_day
	var hh := int(tod)
	var mm := int((tod - float(hh)) * 60.0)
	var phase := "Night" if GameState.is_night() else "Day"
	day_label.text = "Day %d" % GameState.day
	if clock_label:
		clock_label.text = "%s %02d:%02d" % [phase, hh, mm]
	health_bar.max_value = float(sel["max_health"])
	health_bar.value = float(sel["health"])
	hunger_bar.max_value = float(sel["max_hunger"])
	hunger_bar.value = float(sel["hunger"])
	if thirst_bar:
		thirst_bar.max_value = float(sel["max_thirst"])
		thirst_bar.value = float(sel["thirst"])
	if energy_bar:
		energy_bar.max_value = float(sel["max_energy"])
		energy_bar.value = float(sel["energy"])
	if patience_bar:
		patience_bar.max_value = float(sel["max_patience"])
		patience_bar.value = float(sel["patience"])
	objective_label.text = _objective_text()
	_refresh_inventory()


func _refresh_inventory() -> void:
	if inventory_panel == null:
		return
	inventory_panel.visible = GameState.inventory_open
	if not GameState.inventory_open:
		return
	var idx := GameState.inventory_focus_index
	var m: Dictionary = GameState.party[idx]
	var lines: PackedStringArray = []
	lines.append("%s's pack (%d/%d)%s" % [
		m["display_name"],
		(m["inventory"] as Array).size(),
		GameState.slot_capacity(idx),
		" +bag" if bool(m["has_bag"]) else "",
	])
	var inv: Array = m["inventory"]
	if inv.is_empty():
		lines.append("  (empty)")
	else:
		for i in inv.size():
			var it: Dictionary = inv[i]
			var extra := ""
			if it.has("charges"):
				extra = " ×%d" % int(it["charges"])
			lines.append("  %d. %s%s" % [i + 1, it.get("name", it["kind"]), extra])
	lines.append("")
	lines.append("Nearby ground:")
	var any_ground := false
	for g in GameState.ground_items:
		if bool(g["taken"]):
			continue
		any_ground = true
		lines.append("  · %s @ %s" % [g.get("name", g["kind"]), str(g["cell"])])
	if not any_ground:
		lines.append("  (none)")
	inventory_list.text = "\n".join(lines)


func _objective_text() -> String:
	if GameState.slice_complete:
		return "Objective: complete — mountain pass reached"
	if not GameState.bridge_crossed:
		return "Objective: loot wreck approach, cross the rickety bridge"
	if GameState.fork_taken == "":
		return "Objective: choose a route — swamp (west) or ridge (east)"
	if not GameState.hazard_encountered and GameState.fork_taken == "ridge":
		return "Objective: slip past the ridge beast or cut through the marsh"
	return "Objective: push north to the mountain pass (blue marker)"


func _on_message(text: String) -> void:
	message_label.text = text


func _on_complete() -> void:
	complete_panel.visible = true
	var survivors := GameState.living_indices().size()
	var complete_label: Label = complete_panel.get_node_or_null("CompleteLabel")
	if complete_label:
		complete_label.text = "The Land Unclocked\nPass reached — Stage 2 ordeal complete.\n%d survivor(s). Rest vs progress mattered." % survivors
	refresh()
