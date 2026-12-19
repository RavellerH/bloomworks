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
	"wood": {"name": "Timber", "color": Color("c98b5a")},
	"stone": {"name": "Stone", "color": Color("b9b4c9")},
}

## Machines run on magic: no power grid, ever.
const RECIPES := {
	"cauldron": {"moonpetal": "moon_potion", "sugar_crystal": "sweet_elixir"},
}

## Build menu order. Every machine names one of these as its category.
const CATEGORIES := ["gathering", "logistics", "processing", "storage"]

const MACHINES := {
	"gatherer": {"name": "Sprout Gatherer", "category": "gathering", "cost": {"moonpetal": 5}, "interval": 2.0, "color": Color("b9e4a0")},
	"ribbon": {"name": "Floating Ribbon", "category": "logistics", "cost": {"moonpetal": 1}, "speed": 1.5, "color": Color("fff0f6")},
	"cauldron": {"name": "Bubbling Cauldron", "category": "processing", "cost": {"moonpetal": 10, "sugar_crystal": 4}, "time": 3.0, "color": Color("5b4b8a")},
	"chest": {"name": "Witch's Chest", "category": "storage", "cost": {"moonpetal": 8}, "color": Color("c98b5a")},
}

## A new game starts with enough for a gatherer, a few ribbons and a first little room.
const STARTING_ITEMS := {"moonpetal": 12, "wood": 24, "stone": 16}
const SAVE_VERSION := 1

var machines: Dictionary = {}   # Vector2i -> Dictionary
var source_nodes: Dictionary = {}  # Vector2i -> item id (herb patches, crystal beds)
var totals: Dictionary = {}     # item id -> count in the witch's stash (chests + hand-gathered)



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


## Item id -> how many more the stash needs to cover `cost`.
func missing(cost: Dictionary) -> Dictionary:
	var short := {}
	for id in cost:
		var n: int = cost[id] - totals.get(id, 0)
		if n > 0:
			short[id] = n
	return short


func can_pay(cost: Dictionary) -> bool:
	return missing(cost).is_empty()


func pay(cost: Dictionary) -> void:
	for id in cost:
		totals[id] -= cost[id]
	storage_changed.emit(totals)


func refund(cost: Dictionary) -> void:
	for id in cost:
		totals[id] = totals.get(id, 0) + cost[id]
	storage_changed.emit(totals)


func can_afford(type: String) -> bool:
	return can_pay(MACHINES[type].cost)


func missing_for(type: String) -> Dictionary:
	return missing(MACHINES[type].cost)


## Places a machine and takes its cost from the stash.
func build(type: String, cell: Vector2i, dir: int) -> bool:
	if not MACHINES.has(type) or not can_afford(type) or not place(type, cell, dir):
		return false
	pay(MACHINES[type].cost)
	return true


## Removes a machine, refunding its full cost plus any items it was holding.
func dismantle(cell: Vector2i) -> bool:
	if not machines.has(cell):
		return false
	var m: Dictionary = machines[cell]
	var back: Dictionary = MACHINES[m.type].cost.duplicate()
	for held in [m.item, m.input, m.output]:
		if held != "":
			back[held] = back.get(held, 0) + 1
	remove(cell)
	refund(back)
	return true


## Hand-gathering: pick one item from an unbuilt source node.
func gather(cell: Vector2i) -> String:
	if not source_nodes.has(cell) or machines.has(cell):
		return ""
	var id: String = source_nodes[cell]
	add_items(id, 1)
	return id


func add_items(id: String, count: int) -> void:
	totals[id] = totals.get(id, 0) + count
	storage_changed.emit(totals)


func to_save() -> Dictionary:
	var list := []
	for cell in machines:
		var m: Dictionary = machines[cell].duplicate()
		m.x = cell.x
		m.y = cell.y
		list.append(m)
	return {"version": SAVE_VERSION, "machines": list, "totals": totals.duplicate()}


## Replaces the whole factory with a saved one. JSON turns ints into floats, so cast back.
func from_save(data: Dictionary) -> void:
	for cell in machines.keys():
		remove(cell)
	totals = {}
	for id in data.totals:
		totals[id] = int(data.totals[id])
	for saved in data.machines:
		var m: Dictionary = saved.duplicate()
		var cell := Vector2i(int(m.x), int(m.y))
		m.erase("x")
		m.erase("y")
		m.dir = int(m.dir)
		machines[cell] = m
		machine_added.emit(cell)
	storage_changed.emit(totals)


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
