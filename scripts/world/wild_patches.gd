class_name WildPatches
extends Node3D
## Everything that grows or lies about to be gathered. Four things in the starter meadow; the rest of the plain
## ones each a walk away in a direction of its own, and more of them in every land. Games begun before they were
## spread out keep the seven that lay in the meadow as well.

const PATCH := preload("res://scripts/world/resource_patch.gd")
const ORE_SEED := 7            # fixed, so source nodes sit in the same cells every run and saves line up
const MEADOW := {Vector2i(-6, -4): "moonpetal", Vector2i(6, -6): "sugar_crystal", Vector2i(-8, 6): "wood", Vector2i(9, 5): "stone"}
const OLD_MEADOW := {
	Vector2i(14, -4): "quartz", Vector2i(10, 10): "glowcap", Vector2i(-13, -10): "spring_water", Vector2i(-16, 2): "clay",
	Vector2i(2, 14): "honey", Vector2i(-3, 16): "cloudcotton", Vector2i(14, 12): "aether_mote",
}
## The first of each is the one nearest the workshop.
const SPREAD := {
	"quartz": [Vector2i(-44, -20), Vector2i(30, -204), Vector2i(-76, -95), Vector2i(-92, 40)],
	"glowcap": [Vector2i(48, 2), Vector2i(-127, -31), Vector2i(179, -19), Vector2i(47, 146)],
	"spring_water": [Vector2i(45, 29), Vector2i(138, -143), Vector2i(-48, 43), Vector2i(-59, 152), Vector2i(104, 169)],
	"clay": [Vector2i(18, 45), Vector2i(-195, 8), Vector2i(-26, 25), Vector2i(-104, 75), Vector2i(46, 94)],
	"honey": [Vector2i(-7, 58), Vector2i(51, -89), Vector2i(178, 87), Vector2i(77, 154)],
	"cloudcotton": [Vector2i(-38, -45), Vector2i(-84, -170), Vector2i(79, 55), Vector2i(-78, 111)],
	"aether_mote": [Vector2i(38, -35), Vector2i(-80, -141), Vector2i(-101, -20)],
	"stone": [Vector2i(65, -175), Vector2i(-171, -104), Vector2i(-188, 50)],
	"sugar_crystal": [Vector2i(49, -195), Vector2i(-133, -71), Vector2i(-171, 109)],
	"moonpetal": [Vector2i(-80, -73), Vector2i(-85, 9), Vector2i(196, 35)],
	"wood": [Vector2i(88, -40), Vector2i(-44, 85), Vector2i(158, 123)],
}
const ROOM := 3.6              # metres round the middle of a patch where no bush or tree stands
const NOTICED := 24.0

static var all: WildPatches
static var _near := {}         # a square of 16 m -> the middles in and round it

var old := true                # the seven in the meadow are there
var seen := {}                 # middle -> true: those she has come across, or had shown to her
var player: Node3D
var _cells := {}               # middle -> its cells
var _shows := {}               # middle -> what's drawn of it
var _meadow := Node3D.new()
var _look := 0.0


static func keeps(p: Vector2, margin := 0.0) -> bool:
	if _near.is_empty():
		for list: Array in SPREAD.values():
			for middle: Vector2i in list:
				var w := Factory.cell_to_world(middle)
				for x in range(-1, 2):
					for z in range(-1, 2):
						_near.get_or_add(Vector2i(floori(w.x / 16.0) + x, floori(w.z / 16.0) + z), []).append(Vector2(w.x, w.z))
	for q: Vector2 in _near.get(Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)), []):
		if q.distance_to(p) < ROOM + margin:
			return true
	return false


func _ready() -> void:
	all = self
	name = "ResourcePatches"
	add_child(_meadow)
	var rng := RandomNumberGenerator.new()
	rng.seed = ORE_SEED
	var batches := {}
	var aside := {}            # what lies in the old meadow
	var patches := MEADOW.merged(OLD_MEADOW)
	var wild := _biome_patches()
	patches.merge(wild)
	for middle: Vector2i in patches:
		_lay(middle, patches[middle], rng, aside if OLD_MEADOW.has(middle) else batches, wild.has(middle))
	PATCH.add_batches(self, batches)
	PATCH.add_batches(_meadow, aside)
	for item: String in SPREAD:
		for middle: Vector2i in SPREAD[item]:
			var own := RandomNumberGenerator.new()
			own.seed = hash(middle)
			var meshes := {}
			_lay(middle, item, own, meshes, true)
			_shows[middle] = Node3D.new()
			add_child(_shows[middle])
			PATCH.add_batches(_shows[middle], meshes)


func _exit_tree() -> void:
	if all == self:
		all = null


## Nine squares, or fewer at the corners.
func _lay(middle: Vector2i, item: String, rng: RandomNumberGenerator, batches: Dictionary, wild: bool) -> void:
	_cells[middle] = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			if absi(x) + absi(y) == 2 and rng.randf() < 0.5:
				continue
			var cell := middle + Vector2i(x, y)
			var world := Factory.cell_to_world(cell)
			if not wild and Island.flat_distance(world.x, world.z) > 0.0:
				continue
			Factory.source_nodes[cell] = item
			_cells[middle].append(cell)
			# Preserve the seed's draw order so old saves keep the same source cells.
			var yaw := rng.randf() * TAU
			var offsets: Array[Vector2] = []
			for k in 3:
				offsets.append(Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)))
			var patch := PATCH.make(item, offsets, yaw)
			patch.position = world + Vector3.UP * (SkyIslands.ground(world.x, world.z) if wild else 0.0)
			PATCH.collect_meshes(patch, batches)
			patch.free()


## Three patches of each biome's own resource, on the gentlest ground found spiralling out from the biome's
## centre (crater rims, river beds and the sea are skipped).
func _biome_patches() -> Dictionary:
	var out := {}
	for id: String in Factory.ITEMS:
		var biome: String = Factory.ITEMS[id].get("biome", "")
		if biome == "":
			continue
		var centre: Vector2 = Biomes.LIST[biome].center
		var spots := []
		for i in 900:
			var a := i * 2.39996
			var p := centre + Vector2(cos(a), sin(a)) * (12.0 + i * 0.25)
			var y := Island.height(p.x, p.y)
			if p.distance_to(Island.PEAK_SITES.forge[0]) < 18.0 or p.distance_to(Island.PEAK_SITES.elder[0]) < 29.0 or p.distance_to(Island.PEAK_SITES.beacon[0]) < 21.0 or p.distance_to(Island.PEAK_SITES.bamboo[0]) < 15.4 or Countryside.taken(p, 5.0):
				continue
			if y < Island.SEA_LEVEL + 1.0 or Biomes.dominant(p.x, p.y) != biome or Biomes.river_distance(p.x, p.y) < 10.0:
				continue
			var bump := 0.0
			for d: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
				bump = maxf(bump, absf(Island.height(p.x + d.x, p.y + d.y) - y))
			spots.append([bump + i * 0.0004, p])
		spots.sort_custom(func(a: Array, b: Array): return a[0] < b[0])
		var chosen: Array[Vector2] = []
		for spot: Array in spots:
			if chosen.size() == 3:
				break
			if chosen.all(func(q: Vector2): return q.distance_to(spot[1]) > 40.0):
				chosen.append(spot[1])
				out[Factory.world_to_cell(Vector3(spot[1].x, 0, spot[1].y))] = id
	for sky: String in SkyIslands.LIST:
		var c: Vector2 = SkyIslands.LIST[sky].center
		out[Factory.world_to_cell(Vector3(c.x + 4.0, 0, c.y + 2.0))] = SkyIslands.LIST[sky].resource
	return out


## Puts them back as a game has them: a new one, or one that was saved.
func settle(saved: Dictionary) -> void:
	old = saved.get("old", true)
	_meadow.visible = old
	for middle: Vector2i in OLD_MEADOW:
		_there(middle, OLD_MEADOW[middle], old)
	var gone: Array = saved.get("gone", []).map(func(c: Array) -> Vector2i: return Vector2i(c[0], c[1]))
	for item: String in SPREAD:
		for middle: Vector2i in SPREAD[item]:
			_there(middle, item, not middle in gone)
	seen.clear()
	for c: Array in saved.get("seen", []):
		seen[Vector2i(c[0], c[1])] = true


func to_save() -> Dictionary:
	var plain := func(c: Vector2i) -> Array: return [c.x, c.y]
	return {"old": old, "gone": _shows.keys().filter(func(c: Vector2i) -> bool: return not _shows[c].visible).map(plain), "seen": seen.keys().map(plain)}


## In a game from before they were spread out, she may have built where one is now. Then it isn't there.
func give_way() -> void:
	var stands: Array[Vector2] = []
	for cell: Vector2i in Factory.machines:
		var w := Factory.cell_to_world(cell)
		stands.append(Vector2(w.x, w.z))
	for key: String in Structures.pieces:
		var w := Structures.piece_transform(key, 0).origin
		stands.append(Vector2(w.x, w.z))
	for thing: Dictionary in Decor.items.values():
		stands.append(Vector2(thing.pos.x, thing.pos.z))
	for at: Vector2i in Shaping.heights:
		stands.append(Vector2(at))
	for line: Dictionary in Drawn.lines.values():
		var drawn := Drawn.points(line)
		var far := Drawn.length(drawn)
		for k in ceili(far / 2.0) + 1:
			stands.append(Drawn.along(drawn, minf(k * 2.0, far))[0])
	for item: String in SPREAD:
		for middle: Vector2i in SPREAD[item]:
			var w := Factory.cell_to_world(middle)
			var here := Vector2(w.x, w.z)
			if stands.any(func(p: Vector2) -> bool: return p.distance_squared_to(here) < 30.0):
				_there(middle, item, false)


func _there(middle: Vector2i, item: String, on: bool) -> void:
	if _shows.has(middle):
		_shows[middle].visible = on
	for cell: Vector2i in _cells[middle]:
		if on:
			Factory.source_nodes[cell] = item
		else:
			Factory.source_nodes.erase(cell)


## The patches of one thing, the nearest first: [its middle, where it is, whether there's still room on it].
static func find(item: String, from: Vector3) -> Array:
	var out := []
	for cell: Vector2i in Factory.source_nodes:
		if Factory.source_nodes[cell] != item:
			continue
		var w := Factory.cell_to_world(cell)
		var into: Array = []
		for one: Array in out:
			if absi(one[0].x - cell.x) <= 4 and absi(one[0].y - cell.y) <= 4:
				into = one
		if into.is_empty():
			into = [cell, Vector3.ZERO, false, []]
			out.append(into)
		into[3].append(w)
		into[2] = into[2] or not Factory.taken_at(cell)
	for one: Array in out:
		var sum := Vector3.ZERO
		for w: Vector3 in one[3]:
			sum += w
		sum /= one[3].size()
		one[0] = Factory.world_to_cell(sum)
		one[1] = Vector3(sum.x, SkyIslands.ground(sum.x, sum.z), sum.z)
	var flat := Vector2(from.x, from.z)
	out.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[1].x, a[1].z).distance_squared_to(flat) < Vector2(b[1].x, b[1].z).distance_squared_to(flat))
	return out


## Those of the spread ones that she knows about: [item, where].
func known() -> Array:
	var out := []
	for item: String in SPREAD:
		for middle: Vector2i in SPREAD[item]:
			if seen.has(middle) and _shows[middle].visible:
				out.append([item, Factory.cell_to_world(middle)])
	return out


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or player == null:
		return
	_look = 0.8
	for middle: Vector2i in _shows:
		if not seen.has(middle) and Factory.cell_to_world(middle).distance_to(Vector3(player.global_position.x, 0, player.global_position.z)) < NOTICED:
			seen[middle] = true
