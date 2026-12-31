extends SceneTree
## Headless test for where things grow: a new game has four in the meadow and the rest a walk apart, all on
## ground that's free; an old save keeps what it had; and the finder shows the nearest there's room on.
## Run: godot --headless --path . -s res://tests/test_patches.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var factory: Node = root.get_node("Factory")
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var wild: Script = load("res://scripts/world/wild_patches.gd")
	var island: Script = load("res://scripts/world/island.gd")
	var biomes: Script = load("res://scripts/world/biomes.gd")
	var field: Node3D = main.patches
	_check(factory.source_nodes.get(Vector2i(14, -4)) == "quartz", "before anything is begun the old meadow is there")
	field.settle({"old": false})
	_check(not factory.source_nodes.has(Vector2i(14, -4)) and factory.source_nodes.get(Vector2i(-6, -4)) == "moonpetal", "a new game has four things in the meadow")
	var middles: Array[Vector2] = []
	var lands := {}
	for item: String in wild.SPREAD:
		var near := INF
		for cell: Vector2i in wild.SPREAD[item]:
			var w: Vector3 = factory.cell_to_world(cell)
			var here := Vector2(w.x, w.z)
			for other in middles:
				_check(other.distance_to(here) > 40.0, "%s at %s has another beside it" % [item, cell])
			middles.append(here)
			near = minf(near, here.length())
			lands.get_or_add(biomes.dominant(w.x, w.z), {})[item] = true
			_check(island.height(w.x, w.z) > island.SEA_LEVEL + 0.8, "%s at %s is on dry land" % [item, cell])
			_check(factory.source_nodes.get(cell) == item, "%s grows at %s" % [item, cell])
			_check(wild.keeps(here) and not wild.keeps(here + Vector2(9, 0)), "nothing else grows at %s" % here)
			var steep := 0.0
			for k in 8:
				var p := here + Vector2.from_angle(k * TAU / 8.0) * 4.0
				steep = maxf(steep, absf(island.height(p.x, p.y) - island.height(w.x, w.z)))
			_check(steep < 1.7, "%s at %s lies fairly level (%.1f)" % [item, cell, steep])
			var room := PhysicsShapeQueryParameters3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 3.0
			shape.height = 6.0
			room.shape = shape
			room.transform.origin = Vector3(w.x, island.height(w.x, w.z) + 4.6, w.z)
			for hit: Dictionary in root.world_3d.direct_space_state.intersect_shape(room, 8):
				_check(hit.collider is Terrain3D, "%s at %s has %s standing on it" % [item, cell, hit.collider.name])
		if not item in wild.MEADOW.values():
			_check(near > 70.0 and near < 125.0, "the nearest %s is a walk away, and no more (%.0f m)" % [item, near])
	for land: String in biomes.LIST:
		if land != "reef":
			_check(lands.get(land, {}).size() >= 2, "%s has plain things too: %s" % [land, lands.get(land, {}).keys()])

	var at := Vector3(0, 0, 6)
	var found: Array = wild.find("quartz", at)
	_check(found.size() == 4 and found[0][1].distance_to(at) < found[1][1].distance_to(at), "the nearest comes first")
	var finder: CanvasLayer = main.get_node("FinderWheel")
	finder.look_for("quartz")
	_check(finder.found.size() == 3 and quests.looking_for == "quartz" and field.seen.size() == 3, "three are shown, and she's led to the first")
	_check(finder.outer().is_empty(), "at first only the plain things are on the wheel")
	story.set_flag("chapter_2")
	_check(finder.outer().has("frost_crystal") and not finder.outer().has("copperbloom"), "then what the lands have, but not what isn't there yet")
	for id: String in finder.INNER + finder.OUTER:
		_check(factory.ITEMS.has(id), "%s is real" % id)
	for id: String in factory.source_nodes.values():
		_check(id in finder.INNER + finder.OUTER, "%s can be looked for" % id)
	factory.creative = true
	for cell: Vector2i in field._cells[wild.SPREAD.quartz[0]]:
		_check(factory.place("crystal_chipper", cell, 0), "a chipper goes on the nearest")
	finder.look_for("quartz")
	_check(finder.found[0][1].distance_to(found[1][1]) < 1.0, "a patch that's in use is passed over")

	var kept: Dictionary = JSON.parse_string(JSON.stringify(field.to_save()))
	field.settle({})
	_check(factory.source_nodes.has(Vector2i(14, -4)) and field.old and field.seen.is_empty(), "a save from before has its meadow")
	field.give_way()
	_check(not factory.source_nodes.has(wild.SPREAD.quartz[0]) and factory.source_nodes.has(wild.SPREAD.quartz[1]), "and nothing comes up where something stands")
	var again: Dictionary = JSON.parse_string(JSON.stringify(field.to_save()))
	field.settle(kept)
	_check(not field.old and field.seen.size() >= 3 and factory.source_nodes.has(wild.SPREAD.quartz[0]), "the new game comes back as it was")
	field.settle(again)
	_check(field.old and not factory.source_nodes.has(wild.SPREAD.quartz[0]), "and so does the old one")
	var many := {}
	for id: String in factory.source_nodes.values():
		many[id] = many.get(id, 0) + 1
	field.settle({"old": false, "lone": true})
	_check(factory.source_nodes.has(Vector2i(-6, -4)) and factory.source_nodes.has(Vector2i(-6, -3)) and not factory.source_nodes.has(Vector2i(-7, -4)), "by the workshop there are two squares of Moonpetals")
	for id: String in many:
		if id in wild.WHOLE + wild.MORE.keys():
			continue
		var places: Array = wild.find(id, at)
		_check(places.size() == 10, "%s has ten places (%d)" % [id, places.size()])
		for one: Array in places:
			_check(one[3].size() == (2 if wild.MEADOW.has(one[0]) and id != "sugar_crystal" or wild.MEADOW.has(one[0] - Vector2i.DOWN) and id != "sugar_crystal" else 1), "%s at %s is one square (%d)" % [id, one[0], one[3].size()])
	var known: Array[Vector2] = []
	for id: String in wild.LONE:
		for cell: Vector2i in wild.LONE[id]:
			var w: Vector3 = factory.cell_to_world(cell)
			var here := Vector2(w.x, w.z)
			_check(middles.all(func(q: Vector2) -> bool: return q.distance_to(here) > 34.0) and known.all(func(q: Vector2) -> bool: return q.distance_to(here) > 34.0), "%s at %s has another beside it" % [id, cell])
			known.append(here)
			_check(factory.ITEMS[id].get("biome", biomes.dominant(w.x, w.z)) == biomes.dominant(w.x, w.z), "%s at %s is in its own land" % [id, cell])
			_check(wild.hidden(cell) and wild.keeps(here), "%s at %s is for her to find, and nothing grows on it" % [id, cell])
			var clear := PhysicsShapeQueryParameters3D.new()
			var round_ := CylinderShape3D.new()
			round_.radius = 1.6
			round_.height = 5.0
			clear.shape = round_
			clear.transform.origin = Vector3(w.x, island.height(w.x, w.z) + 3.6, w.z)
			for hit: Dictionary in root.world_3d.direct_space_state.intersect_shape(clear, 8):
				_check(hit.collider is Terrain3D, "%s at %s has %s standing on it" % [id, cell, hit.collider.name])
	kept = JSON.parse_string(JSON.stringify(field.to_save()))
	field.settle({"old": false})
	_check(factory.source_nodes.has(Vector2i(-7, -4)) and not factory.source_nodes.has(wild.LONE.wood[0]), "a game from before keeps nine squares to a place")
	var now := {}
	for id: String in factory.source_nodes.values():
		now[id] = now.get(id, 0) + 1
	field.settle(kept)
	_check(field.lone and factory.source_nodes.has(wild.LONE.wood[0]) and not factory.source_nodes.has(Vector2i(-7, -4)), "and a game with one square comes back with one")
	quests.looking_for = ""
	main.free()
	await process_frame
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "%d failures" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
