extends SceneTree
## Building in the wild: machines, foundations and walls on a slope in every land, ribbons up onto a deck, and
## one great workshop that takes in something from every land on the island.
## Run: godot --headless --path . -s res://tests/test_hillsides.gd

const LANDS := ["frost", "ember", "grove", "elder", "desert", "lake", "fields", "coast", "marsh", "bamboo"]
var _failures: Array[String] = []
var factory: Node
var build: Node
var structures: Node


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.8).timeout
	factory = root.get_node("Factory")
	structures = root.get_node("Structures")
	build = main.build
	factory.creative = true
	var biomes: Script = load("res://scripts/world/biomes.gd")
	var island: Script = load("res://scripts/world/island.gd")
	for land: String in biomes.LIST:
		if land not in LANDS:
			continue
		_hillside(land, biomes.LIST[land], island)
	await _great_workshop()
	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


## The steepest place near the middle where a machine still stands, with a deck a few steps from it.
func _hillside(land: String, about: Dictionary, island: Script) -> void:
	var middle: Vector2i = factory.world_to_cell(Vector3(about.center.x, 0, about.center.y))
	var best := Vector2i.MAX
	var most := -1.0
	for x in range(-30, 31, 2):
		for z in range(-30, 31, 2):
			var cell := middle + Vector2i(x, z)
			var w: Vector3 = factory.cell_to_world(cell)
			var lie: Vector2 = island.lie(w)
			var ok := true
			for k in 8:
				var c: Vector3 = factory.cell_to_world(cell + Vector2i(k, 0))
				var at: Dictionary = build._support(cell + Vector2i(k, 0), island.height(c.x, c.z), "ribbon")
				ok = ok and not at.is_empty() and factory.can_place("ribbon", cell + Vector2i(k, 0), at.ground)
			if ok and lie.x - lie.y > most and lie.x - lie.y < 1.4:
				most = lie.x - lie.y
				best = cell
	if best == Vector2i.MAX:
		_check(false, "%s: nowhere to build" % land)
		return
	var h: float = build._support(best, island.height(factory.cell_to_world(best).x, factory.cell_to_world(best).z), "chest").h
	_check(factory.build("chest", best, 1, h, true), "%s: a chest stands on the hill" % land)
	# A foundation where the row will end, a storey above whatever is there, and a wall on it.
	var end := best + Vector2i(7, 0)
	var e: Vector3 = factory.cell_to_world(end)
	var key: String = structures.target("foundation", Vector3(e.x, island.lie(e).x, e.z))
	_check(structures.place("foundation", "timber", key, 0), "%s: a foundation stands on the hill" % land)
	var top: float = key.get_slice("|", 2).to_int() * structures.STOREY + 0.03
	_check(structures.place("wall", "timber", "edge|%s|%s|%s|0" % [key.get_slice("|", 1), key.get_slice("|", 2), key.get_slice("|", 3)], 0), "%s: and a wall on it" % land)
	var up: Dictionary = build._support(end, top, "chest")
	_check(absf(up.get("h", -99.0) - top) < 0.05, "%s: machines go on the deck" % land)
	_check(factory.build("chest", end, 1, up.h, up.ground), "%s: a chest stands on the deck" % land)
	var path: Script = load("res://scripts/build/ribbon_path.gd") if ResourceLoader.exists("res://scripts/build/ribbon_path.gd") else load("res://scripts/factory/ribbon_path.gd")
	var row: Array = path.between(best, end, h, 1, func(cell: Vector2i, near: float) -> Dictionary: return build._support(cell, near))
	_check(not row.is_empty(), "%s: a ribbon finds its way up to the deck (%.1f m)" % [land, top - h])
	if row.is_empty():
		return
	var lifts := 0
	for r: Array in row:
		lifts += int(r[4])
		_check(factory.build("ribbon_lift" if r[4] else "ribbon", r[0], r[1], r[2], r[3]), "%s: each piece goes down" % land)
	factory.put(best, "wood", 0)
	factory.machines[best].contents = {"wood": 5}
	for i in 60 * 40:
		factory.step(1.0 / 30.0)
	_check(int(factory.machines[end].contents.get("wood", 0)) == 5, "%s: everything put in at the bottom comes out on the deck (%d of 5)" % [land, int(factory.machines[end].contents.get("wood", 0))])
	print("%s: slope %.1f m a cell, deck %.1f m up, %d ribbons, %d lifts" % [land, most, top - h, row.size() - lifts, lifts])


## Every land's own thing, picked by a gatherer there, flown home by broom, and made into something.
func _great_workshop() -> void:
	var from := {}
	for cell: Vector2i in factory.source_nodes:
		var id: String = factory.source_nodes[cell]
		if factory.ITEMS[id].has("biome") and not from.has(id) and not factory.machines.has(cell) and not factory.source_nodes.has(cell + Vector2i.RIGHT) and not factory.machines.has(cell + Vector2i.RIGHT):
			var w: Vector3 = factory.cell_to_world(cell + Vector2i.RIGHT)
			var island: Script = load("res://scripts/world/island.gd")
			var at: Dictionary = build._support(cell + Vector2i.RIGHT, island.height(w.x, w.z), "broom_post")
			if not at.is_empty() and factory.can_place("broom_post", cell + Vector2i.RIGHT, at.ground):
				from[id] = [cell, at]
	print("something from: ", from.keys())
	_check(from.size() >= 9, "nearly every land's own thing can be gathered with a post beside it (%d)" % from.size())
	var island_script: Script = load("res://scripts/world/island.gd")
	var made := {}
	var x := -34
	for id: String in from:
		var cell: Vector2i = from[id][0]
		var gatherer := "gatherer"
		for m: String in factory.MACHINES:
			if id in factory.MACHINES[m].get("gathers", []):
				gatherer = m
		var w: Vector3 = factory.cell_to_world(cell)
		_check(factory.build(gatherer, cell, 1, island_script.height(w.x, w.z), true), "a %s on %s" % [gatherer, id])
		_check(factory.build("broom_post", cell + Vector2i.RIGHT, 1, from[id][1].h, from[id][1].ground), "a post by the %s" % id)
		# At home: the post it flies to, the machine that wants it, what else goes in from either side, a chest for what comes out.
		var recipe := ""
		for r: String in factory.RECIPES:
			if factory.RECIPES[r]["in"].has(id) and factory.RECIPES[r]["in"].size() <= 3 and recipe == "":
				recipe = r
		var others: Array = factory.RECIPES[recipe]["in"].keys().filter(func(i: String) -> bool: return i != id)
		var at := Vector2i(x, 24)
		while not [Vector2i.ZERO, Vector2i(0, 1), Vector2i(0, 2), Vector2i(-1, 1), Vector2i(1, 1)].all(func(o: Vector2i) -> bool: return factory.can_place("chest", at + o, true)):
			at.y += 1
		factory.build("broom_post", at, 2, 0.0, true)
		_check(factory.build(factory.RECIPES[recipe].machine, at + Vector2i(0, 1), 2, 0.0, true), "%s at home" % factory.RECIPES[recipe].machine)
		factory.select_recipe(at + Vector2i(0, 1), recipe)
		factory.build("chest", at + Vector2i(0, 2), 2, 0.0, true)
		for k in others.size():
			var side := at + Vector2i(-1 if k == 0 else 1, 1)
			factory.build("chest", side, 1 if k == 0 else 3, 0.0, true)
			factory.machines[side].contents = {others[k]: 400}
		_check(factory.set_link(cell + Vector2i.RIGHT, at), "a broom flies %s home" % id)
		made[id] = [recipe, at + Vector2i(0, 2)]
		x += 5
	for frame in 400:
		await process_frame
		for i in 20:
			factory.step(0.15)
	for id: String in made:
		var recipe: Dictionary = factory.RECIPES[made[id][0]]
		var out: String = recipe["out"].keys()[0]
		var got := int(factory.machines[made[id][1]].contents.get(out, 0))
		_check(got > 0, "%s becomes %s at home" % [id, out])
		print("%s -> %s: %d in twenty minutes" % [id, out, got])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
