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


func _ready() -> void:
	complete_panel.visible = false
	if title_label:
		title_label.text = "The Land Unclocked"
	if brand_mark and brand_mark.texture == null:
		brand_mark.texture = load("res://assets/brand/logo-plateau-emblem-128.png")
	GameState.party_changed.connect(refresh)
	GameState.stats_changed.connect(refresh)
	GameState.status_message.connect(_on_message)
	GameState.slice_completed.connect(_on_complete)
	help_label.text = "WASD/Arrows move · Tab or 1-4 switch · touch food · cross bridge · avoid or tank the beast · reach the blue exit"
	refresh()
	_on_message(GameState.last_message)


func refresh() -> void:
	var sel := GameState.selected()
	selected_label.text = "%s — %s" % [sel["display_name"], sel["role"]]
	day_label.text = "Day %d" % GameState.day
	health_bar.max_value = float(sel["max_health"])
	health_bar.value = float(sel["health"])
	hunger_bar.max_value = float(sel["max_hunger"])
	hunger_bar.value = float(sel["hunger"])
	objective_label.text = _objective_text()


func _objective_text() -> String:
	if GameState.slice_complete:
		return "Objective: complete"
	if not GameState.bridge_crossed:
		return "Objective: pick up food, cross the rickety bridge"
	if not GameState.hazard_encountered:
		return "Objective: slip past the ridge beast (detour around rocks)"
	return "Objective: reach the canyon mouth (blue marker)"


func _on_message(text: String) -> void:
	message_label.text = text


func _on_complete() -> void:
	complete_panel.visible = true
	refresh()
