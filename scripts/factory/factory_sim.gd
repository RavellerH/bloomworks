extends Node
## Factory simulation — pure data, no visuals.
## Grid cells are Vector2i, each CELL meters wide. Direction 0..3 = N, E, S, W (north = -Z).

signal machine_added(cell: Vector2i)
signal machine_removed(cell: Vector2i)
signal storage_changed(totals: Dictionary)

const CELL := 2.0
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

const ITEMS := {
	"moonpetal": {"name": "Moonpetal", "color": Color("c9b6ff")},
	"moon_potion": {"name": "Moon Potion", "color": Color("7b5cff")},
	"sugar_crystal": {"name": "Sugar Crystal", "color": Color("ffd1e6")},
	"sweet_elixir": {"name": "Sweet Elixir", "color": Color("ff4f97")},
}

## Machines run on magic: no power grid, ever.
const RECIPES := {
	"cauldron": {"moonpetal": "moon_potion", "sugar_crystal": "sweet_elixir"},
}

const MACHINES := {
	"ribbon": {"name": "Floating Ribbon", "speed": 1.5, "color": Color("fff0f6")},
	"gatherer": {"name": "Sprout Gatherer", "interval": 2.0, "color": Color("b9e4a0")},
	"cauldron": {"name": "Bubbling Cauldron", "time": 3.0, "color": Color("5b4b8a")},
	"chest": {"name": "Witch's Chest", "color": Color("c98b5a")},
}

var machines: Dictionary = {}   # Vector2i -> Dictionary
var source_nodes: Dictionary = {}  # Vector2i -> item id (herb patches, crystal beds)
var totals: Dictionary = {}     # item id -> count stored



func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (c.y + 0.5) * CELL)


func can_place(type: String, cell: Vector2i) -> bool:
	if machines.has(cell):
		return false
	if type == "gatherer":
		return source_nodes.has(cell)
	return not source_nodes.has(cell)


func place(type: String, cell: Vector2i, dir: int) -> bool:
	if not MACHINES.has(type) or not can_place(type, cell):
		return false
	machines[cell] = {
		"type": type, "dir": dir % 4,
		"item": "", "progress": 0.0,   # belts
		"input": "", "output": "",     # processors
		"timer": 0.0,
	}
	machine_added.emit(cell)
	return true


func remove(cell: Vector2i) -> bool:
	if not machines.erase(cell):
		return false
	machine_removed.emit(cell)
	return true


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the simulation. Public so tests can drive it without a scene tree.
func step(delta: float) -> void:
	for cell in machines.keys():
		var m: Dictionary = machines[cell]
		match m.type:
			"ribbon":
				if m.item != "":
					m.progress = minf(m.progress + MACHINES.ribbon.speed * delta, 1.0)
					if m.progress >= 1.0 and _push(cell, m.item):
						m.item = ""
						m.progress = 0.0
			"gatherer":
				if m.output == "":
					m.timer += delta
					if m.timer >= MACHINES.gatherer.interval:
						m.timer = 0.0
						m.output = source_nodes[cell]
				_flush_output(cell, m)
			"cauldron":
				if m.input != "" and m.output == "":
					m.timer += delta
					if m.timer >= MACHINES.cauldron.time:
						m.timer = 0.0
						m.output = RECIPES.cauldron[m.input]
						m.input = ""
				_flush_output(cell, m)


func _flush_output(cell: Vector2i, m: Dictionary) -> void:
	if m.output != "" and _push(cell, m.output):
		m.output = ""


## Tries to hand an item from `from` to the cell it faces.
func _push(from: Vector2i, item: String) -> bool:
	var target: Vector2i = from + DIRS[machines[from].dir]
	return accept(target, item, from)


func accept(cell: Vector2i, item: String, from: Vector2i) -> bool:
	if not machines.has(cell):
		return false
	var m: Dictionary = machines[cell]
	match m.type:
		"ribbon":
			# Don't accept items from the cell this belt feeds into (no head-on belts).
			if m.item == "" and cell + DIRS[m.dir] != from:
				m.item = item
				m.progress = 0.0
				return true
		"cauldron":
			if m.input == "" and RECIPES.cauldron.has(item):
				m.input = item
				return true
		"chest":
			totals[item] = totals.get(item, 0) + 1
			storage_changed.emit(totals)
			return true
	return false
