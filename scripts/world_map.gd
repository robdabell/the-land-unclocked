extends Node2D
class_name WorldMap
## Builds a tiny original canyon layout (not the Ocean map).

enum Tile { VOID = 0, GRASS = 1, PATH = 2, ROCK = 3, BRIDGE = 4, SAND = 5 }

signal bridge_stepped
signal exit_reached

const MAP_W := 16
const MAP_H := 20

## Compact original layout. Legend:
## . grass  p path  s sand  R rock  ~ void  B bridge
## Crash at south; exit at north; bridge mid; dino corridor + rocky detour.
const LAYOUT: PackedStringArray = [
	"RRRR~~pp~~RRRRRR", # 0 exit approach
	"RRR~~pppp~~RRRRR",
	"RR~~ppEEpp~~RRRR", # exit cells marked in code via 'E' treated as path
	"R~~pppppppp~~RRR",
	"~~ppRRRRpppp~~RR", # rock choke — detour around hazard lane
	"~pppR~~RHppp~~RR", # H = hazard patrol lane (path)
	"~pppR~~Rppp~~~RR",
	"~~ppRRRRppp~~~RR",
	"~~~ppppBBpp~~~RR", # bridge over chasm
	"~~~~pp~~pp~~~~RR",
	"~~~pp~~~~pp~~~RR",
	"~~ppp~~~~ppp~~RR",
	"~ppppF~~~pppp~RR", # food near canyon mouth
	"~pppp~~~~pppp~RR",
	"~~ppp~~~~ppp~~RR",
	"~~~pp~~~~pp~~~RR",
	"~~pppp~~pppp~~RR",
	"~ppsssssssspp~RR", # crash sand
	"~pssWWWWWssp~~RR", # wreck
	"~~sssssssss~~~RR",
]

var tiles: Array = [] # Array of Array[int]
var tile_nodes: Dictionary = {} # Vector2i -> Sprite2D
var spawn_cells: Array[Vector2i] = []
var food_cells: Array[Vector2i] = []
var hazard_cells: Array[Vector2i] = []
var exit_cells: Array[Vector2i] = []
var wreck_cell := Vector2i(7, 18)
var bridge_cells: Array[Vector2i] = []

@onready var ground: Node2D = $Ground
@onready var props: Node2D = $Props


func _ready() -> void:
	_parse_layout()
	_build_visuals()


func _parse_layout() -> void:
	tiles.clear()
	spawn_cells.clear()
	food_cells.clear()
	hazard_cells.clear()
	exit_cells.clear()
	bridge_cells.clear()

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
				"p", "E", "F", "H", "W":
					t = Tile.PATH
				"B":
					t = Tile.BRIDGE
					bridge_cells.append(Vector2i(x, y))
				"s":
					t = Tile.SAND
				".":
					t = Tile.GRASS
				_:
					t = Tile.GRASS
			row.append(t)
			var cell := Vector2i(x, y)
			if ch == "F":
				food_cells.append(cell)
			elif ch == "H":
				hazard_cells.append(cell)
			elif ch == "E":
				exit_cells.append(cell)
			elif ch == "W":
				wreck_cell = cell
		tiles.append(row)

	# Spawns around crash sand.
	spawn_cells = [
		Vector2i(6, 17),
		Vector2i(7, 17),
		Vector2i(8, 17),
		Vector2i(9, 17),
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
	wreck.z_index = 200
	props.add_child(wreck)

	var exit_spr := Sprite2D.new()
	exit_spr.texture = preload("res://assets/sprites/exit.png")
	exit_spr.centered = true
	if not exit_cells.is_empty():
		exit_spr.position = Iso.grid_to_world(exit_cells[0]) + Vector2(0, -12)
	exit_spr.z_index = 210
	props.add_child(exit_spr)


func is_walkable(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= MAP_W or cell.y >= MAP_H:
		return false
	var t: int = tiles[cell.y][cell.x]
	return t == Tile.GRASS or t == Tile.PATH or t == Tile.BRIDGE or t == Tile.SAND


func clamp_movement(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	var cell := Iso.world_to_grid(to_pos)
	if is_walkable(cell):
		return to_pos
	# Try axis slides.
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
	if cell in exit_cells and GameState.bridge_crossed:
		exit_reached.emit()
		GameState.complete_slice()
