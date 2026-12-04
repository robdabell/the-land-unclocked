extends Node2D
class_name WorldMap
## Stage 2 plateau: crash → bridge → swamp/ridge fork → flats → pass.
## Original layout (not Ocean). Walkable area ≥2× Stage 1 canyon.

enum Tile { VOID = 0, GRASS = 1, PATH = 2, ROCK = 3, BRIDGE = 4, SAND = 5, SWAMP = 6, WATER = 7 }

signal bridge_stepped
signal exit_reached
signal fork_entered(which: String)
signal water_edge(cell: Vector2i)

## Stage 1 was 16×20. Stage 2: 24×36 ≈ 2.7× cells; walkable routes roughly double+.
const MAP_W := 24
const MAP_H := 36

## Legend:
## . grass  p path  s sand  R rock  ~ void  B bridge  m swamp  w water
## F food  C canteen/water skin on ground  G bag  A first-aid (also via party)
## H hazard patrol  E exit/pass  W wreck  K fork-swamp marker  D fork-ridge marker
const LAYOUT: PackedStringArray = [
	"RRRRRR~~pppp~~RRRRRRRRRR", # 0  mountain pass approach
	"RRRRR~~ppEEpp~~RRRRRRRRR", # 1  exit
	"RRRR~~pppppppp~~RRRRRRRR",
	"RRR~~pppRRRRppp~~RRRRRRR",
	"RR~~ppppR~~Rpppp~~RRRRRR", # 4  choke before pass
	"R~~pppmmR~~Rpppp~~RRRRRR",
	"~~pppmmmm~~HHppp~~~RRRRR", # 6  hazard lane on ridge approach
	"~pppmmmmm~~~pppp~~~~RRRR",
	"~ppmmmwmmm~~pppppp~~~RRR", # 8  swamp water pocket (refill)
	"~~pmmmwmmm~~ppRRppp~~RRR",
	"~~ppmmmmm~~~ppRRpppp~RRR",
	"~~~ppmmm~~~~pppRpppp~RRR",
	"~~~ppppp~~~~pppppppp~RRR", # 12 plateau flats (routes meet)
	"~~ppppFppp~~pppCpppp~RRR", # food + canteen on flats
	"~ppppppppp~~pppppppp~RRR",
	"~ppp~~~~ppp~~ppp~~~~ppRR",
	"~ppK~~~~Dppp~ppp~~~~ppRR", # 16 K=swamp fork entry, D=ridge fork
	"~pmmm~~~~ppp~pppR~~~ppRR",
	"~pmmmm~~~BBpppRR~~~pppRR", # 18 bridge (shared approach)
	"~~pmmm~~~~~pppRR~~~pppRR",
	"~~ppmm~~~~~~pp~~~~~~ppRR",
	"~~~ppp~~~~~~ppp~~~~pppRR",
	"~~~pppp~~~~~pppp~~ppppRR",
	"~~pppppp~~~~~pppppppp~RR", # 23 approach from south
	"~ppppFppp~~~~ppppGppp~RR", # food + bag near canyon mouth
	"~pppppppp~~~~pppppppp~RR",
	"~~ppp~~~~pp~~ppp~~~~ppRR",
	"~~pppp~~pppp~pppp~~pppRR",
	"~ppsssssssspppssssspp~RR", # crash sand belt
	"~pssWWWWWsssppssssssp~RR", # wreck
	"~pssssssssssppssssssp~RR",
	"~~sssssssss~~~ssssss~~RR",
	"~~~sssssss~~~~~ssss~~~RR",
	"~~~~sssss~~~~~~~ss~~~~RR",
	"RRR~~~~~~~~~~~~~~RRRRRRR",
	"RRRRRRRRRRRRRRRRRRRRRRRR",
]

var tiles: Array = [] # Array of Array[int]
var tile_nodes: Dictionary = {} # Vector2i -> Sprite2D
var spawn_cells: Array[Vector2i] = []
var food_cells: Array[Vector2i] = []
var item_cells: Array[Dictionary] = [] ## {cell, kind}
var hazard_cells: Array[Vector2i] = []
var exit_cells: Array[Vector2i] = []
var wreck_cell := Vector2i(7, 29)
var bridge_cells: Array[Vector2i] = []
var swamp_cells: Array[Vector2i] = []
var water_cells: Array[Vector2i] = []
var fork_swamp_cells: Array[Vector2i] = []
var fork_ridge_cells: Array[Vector2i] = []
var night_modulate := Color(0.55, 0.62, 0.85, 1.0)
var day_modulate := Color(1, 1, 1, 1)

@onready var ground: Node2D = $Ground
@onready var props: Node2D = $Props


func _ready() -> void:
	_parse_layout()
	_build_visuals()
	if not GameState.day_changed.is_connected(_on_day_changed):
		GameState.day_changed.connect(_on_day_changed)
	_apply_lighting(GameState.is_night())


func _parse_layout() -> void:
	tiles.clear()
	spawn_cells.clear()
	food_cells.clear()
	item_cells.clear()
	hazard_cells.clear()
	exit_cells.clear()
	bridge_cells.clear()
	swamp_cells.clear()
	water_cells.clear()
	fork_swamp_cells.clear()
	fork_ridge_cells.clear()

	for y in MAP_H:
		var row: Array = []
		var line := LAYOUT[y]
		for x in MAP_W:
			var ch := line[x]
			var t := Tile.GRASS
			match ch:
				"~":
					t = Tile.VOID
				"R":
					t = Tile.ROCK
				"p", "E", "F", "H", "W", "C", "G", "A", "K", "D":
					t = Tile.PATH
				"B":
					t = Tile.BRIDGE
					bridge_cells.append(Vector2i(x, y))
				"s":
					t = Tile.SAND
				"m":
					t = Tile.SWAMP
					swamp_cells.append(Vector2i(x, y))
				"w":
					t = Tile.WATER
					water_cells.append(Vector2i(x, y))
				".":
					t = Tile.GRASS
				_:
					t = Tile.GRASS
			## Markers that sit on swamp should keep swamp underfoot.
			if ch in ["K"] and t == Tile.PATH:
				t = Tile.SWAMP
				swamp_cells.append(Vector2i(x, y))
			row.append(t)
			var cell := Vector2i(x, y)
			match ch:
				"F":
					food_cells.append(cell)
					item_cells.append({"cell": cell, "kind": "food"})
				"C":
					item_cells.append({"cell": cell, "kind": "canteen", "charges": 2})
				"G":
					item_cells.append({"cell": cell, "kind": "bag"})
				"A":
					item_cells.append({"cell": cell, "kind": "firstaid"})
				"H":
					hazard_cells.append(cell)
				"E":
					exit_cells.append(cell)
				"W":
					wreck_cell = cell
				"K":
					fork_swamp_cells.append(cell)
				"D":
					fork_ridge_cells.append(cell)
		tiles.append(row)

	spawn_cells = [
		Vector2i(6, 28),
		Vector2i(7, 28),
		Vector2i(8, 28),
		Vector2i(9, 28),
	]


func _build_visuals() -> void:
	for child in ground.get_children():
		child.queue_free()
	for child in props.get_children():
		child.queue_free()
	tile_nodes.clear()

	var textures := {
		Tile.GRASS: preload("res://assets/sprites/tile_grass.png"),
		Tile.PATH: preload("res://assets/sprites/tile_path.png"),
		Tile.ROCK: preload("res://assets/sprites/tile_rock.png"),
		Tile.VOID: preload("res://assets/sprites/tile_void.png"),
		Tile.BRIDGE: preload("res://assets/sprites/bridge.png"),
		Tile.SAND: preload("res://assets/sprites/tile_sand.png"),
		Tile.SWAMP: preload("res://assets/sprites/tile_swamp.png"),
		Tile.WATER: preload("res://assets/sprites/tile_water.png"),
	}

	for y in MAP_H:
		for x in MAP_W:
			var t: int = tiles[y][x]
			var spr := Sprite2D.new()
			spr.texture = textures[t]
			spr.centered = true
			spr.position = Iso.grid_to_world(Vector2i(x, y))
			spr.z_index = y
			ground.add_child(spr)
			tile_nodes[Vector2i(x, y)] = spr

	var wreck := Sprite2D.new()
	wreck.texture = preload("res://assets/sprites/wreck.png")
	wreck.centered = true
	wreck.position = Iso.grid_to_world(wreck_cell) + Vector2(0, -10)
	wreck.z_index = 400
	props.add_child(wreck)

	var exit_spr := Sprite2D.new()
	exit_spr.texture = preload("res://assets/sprites/exit.png")
	exit_spr.centered = true
	if not exit_cells.is_empty():
		exit_spr.position = Iso.grid_to_world(exit_cells[0]) + Vector2(0, -12)
	exit_spr.z_index = 410
	props.add_child(exit_spr)


func walkable_count() -> int:
	var n := 0
	for y in MAP_H:
		for x in MAP_W:
			if is_walkable(Vector2i(x, y)):
				n += 1
	return n


func is_walkable(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= MAP_W or cell.y >= MAP_H:
		return false
	var t: int = tiles[cell.y][cell.x]
	return t == Tile.GRASS or t == Tile.PATH or t == Tile.BRIDGE or t == Tile.SAND or t == Tile.SWAMP


func is_water_adjacent(cell: Vector2i) -> bool:
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for d in dirs:
		var n: Vector2i = cell + d
		if n.x < 0 or n.y < 0 or n.x >= MAP_W or n.y >= MAP_H:
			continue
		if int(tiles[n.y][n.x]) == Tile.WATER:
			return true
	return false


func clamp_movement(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	var cell := Iso.world_to_grid(to_pos)
	if is_walkable(cell):
		return to_pos
	var x_only := Vector2(to_pos.x, from_pos.y)
	if is_walkable(Iso.world_to_grid(x_only)):
		return x_only
	var y_only := Vector2(from_pos.x, to_pos.y)
	if is_walkable(Iso.world_to_grid(y_only)):
		return y_only
	return from_pos


func on_leader_cell(cell: Vector2i) -> void:
	if cell in bridge_cells:
		bridge_stepped.emit()
		GameState.mark_bridge_crossed()
	if cell in fork_swamp_cells or cell in swamp_cells:
		fork_entered.emit("swamp")
		GameState.mark_fork("swamp")
	if cell in fork_ridge_cells:
		fork_entered.emit("ridge")
		GameState.mark_fork("ridge")
	if is_water_adjacent(cell):
		water_edge.emit(cell)
	if cell in exit_cells and GameState.bridge_crossed:
		exit_reached.emit()
		GameState.complete_slice()


func _on_day_changed(_day: int, is_night: bool) -> void:
	_apply_lighting(is_night)


func _apply_lighting(is_night: bool) -> void:
	var mod := night_modulate if is_night else day_modulate
	if ground:
		ground.modulate = mod
	if props:
		props.modulate = mod
