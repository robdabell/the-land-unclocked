class_name WorldFixture
extends RefCounted
## Builds a layout-parsed WorldMap without spawning tile sprites (fast headless).


static func parsed_map() -> WorldMap:
	var world := WorldMap.new()
	world._parse_layout()
	return world
