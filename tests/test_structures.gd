extends SceneTree
## Headless test for house pieces: slot targeting, placement rules, drag rows, free build,
## doors and save/load. Run: godot --headless --path . -s res://tests/test_structures.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame  # let the Factory and Structures autoloads register
	var factory: Node = root.get_node("Factory")
	var s: Node = root.get_node("Structures")
	factory.totals = {"wood": 100, "stone": 100}

	# Targeting: points on the ground and on top of a wall.
	_check(s.target("foundation", Vector3(5.0, 0.1, 1.0)) == "tile|1|0|0", "foundation targets level 0")
	_check(s.target("floor", Vector3(5.0, 3.1, 1.0)) == "tile|1|1|0", "floor on wall tops targets level 1")
	_check(s.target("wall", Vector3(5.0, 0.1, 0.3)) == "edge|1|0|0|0", "wall near a tile's north side")
	_check(s.target("wall", Vector3(5.0, 0.1, 3.8)) == "edge|1|0|1|0", "south side is the next tile's north edge")
	_check(s.target("wall", Vector3(4.2, 0.1, 2.0)) == "edge|1|0|0|1", "wall near a tile's west side")
	_check(s.target("wall", Vector3(7.9, 3.5, 2.0)) == "edge|2|1|0|1", "east side on the second storey")

	_check(s.target("wall", Vector3(5.0, 0.1, 0.8), true) == "diag|1|0|0|0" and s.target("wall", Vector3(7.0, 0.1, 0.8), true) == "diag|1|0|0|1", "slanted: across the way it is pointed at")
	_check(s.can_place("wall_door", "diag|1|0|0|0") and not s.can_place("railing", "diag|1|0|0|0"), "any wall goes slantwise, and nothing else")
	s.place("wall_door", "timber", "diag|1|0|0|0", 0)
	_check(not s.can_place("wall", "diag|1|0|0|1") and not s.can_place("stairs", "fill|1|0|0"), "one to a tile, and no stairs through it")
	for at: Array in [["diag|1|0|0|0", Vector3(4, 0, 0), Vector3(8, 0, 4)], ["diag|1|0|0|1", Vector3(8, 0, 0), Vector3(4, 0, 4)]]:
		var there: Transform3D = s.piece_transform(at[0], 0)
		var ends := [there * Vector3(-sqrt(8.0), 0, 0), there * Vector3(sqrt(8.0), 0, 0)]
		_check(ends.any(func(p: Vector3) -> bool: return p.is_equal_approx(at[1])) and ends.any(func(p: Vector3) -> bool: return p.is_equal_approx(at[2])), "from corner to corner")
	var leaf: Node3D = load("res://scripts/build/structure_view.gd").build_piece("wall_door", "timber", "diag|1|0|0|0", {})
	_check(leaf.get_node_or_null("Hinge") != null, "its door has a hinge")
	_check(leaf.find_children("*", "StaticBody3D", true, false).all(func(b: Node) -> bool: return b.get_meta("piece_key") == "diag|1|0|0|0"), "all of it is one wall")
	leaf.free()
	s.remove("diag|1|0|0|0")
	var way: RefCounted = load("res://scripts/build/wall_path.gd").new()
	way.slanted = true
	way.begin("edge|0|0|0|0", Vector2(0.2, 0.0))
	way.follow(Vector2(4, 0))
	way.follow(Vector2(12, 8))
	_check(way.keys() == ["edge|0|0|0|0", "diag|1|0|0|0", "diag|2|0|1|0"], "drawn straight on, then across: %s" % [way.keys()])
	way.begin("diag|1|0|0|1", Vector2(7.8, 0.2))
	way.follow(Vector2(4, 4))
	_check(way.keys() == ["diag|1|0|0|1"], "begun slantwise: %s" % [way.keys()])

	# Placement rules.
	_check(s.can_place("foundation", "tile|0|1|0"), "foundations stack above ground level")
	_check(s.target("foundation_thick", Vector3(5.0, 2.2, 1.0)) == "tile|1|1|0", "foundation on a hill tops out on the storey above the ground")
	_check(not s.can_place("floor", "tile|0|0|0"), "floors only above level 0")
	_check(not s.can_place("wall", "tile|0|0|0"), "walls only go on edges")

	# Drag a 3x2 foundation pad, then a row of walls. Build pieces are free by design.
	var pad: Array[String] = s.keys_between("tile|0|0|0", "tile|2|0|1")
	_check(pad.size() == 6, "drag rectangle covers 3x2 tiles")
	for key in pad:
		s.build("foundation", "stone", key, 0)
	_check(factory.totals.stone == 100, "foundations are free")
	var row: Array[String] = s.keys_between("edge|0|0|0|0", "edge|2|0|5|0")
	_check(row.size() == 3 and row[2] == "edge|2|0|0|0", "wall drag stays on the start's line")
	for key in row:
		s.build("wall", "timber", key, 0)
	_check(factory.totals.wood == 100, "walls are free")
	_check(not s.build("wall", "timber", row[0], 0), "edge already taken")

	# Walls drawn like a ribbon: on from the first piece, round corners, back again, and closed into a room.
	var path: RefCounted = load("res://scripts/build/wall_path.gd").new()
	path.begin("edge|0|0|0|0", Vector2(2, 0.2))
	path.follow(Vector2(2.4, 0.2))
	_check(path.keys() == ["edge|0|0|0|0"], "a click is one wall")
	path.follow(Vector2(8.1, 0.3))
	_check(path.keys() == ["edge|0|0|0|0", "edge|1|0|0|0"], "drawn along, with the first piece")
	path.follow(Vector2(8.2, 2.4))
	_check(path.keys().size() == 2, "a little to the side is no corner yet")
	path.follow(Vector2(8.1, 7.9))
	_check(path.keys().slice(2) == ["edge|2|0|0|1", "edge|2|0|1|1"], "round the corner")
	path.follow(Vector2(7.9, 4.1))
	_check(path.keys().size() == 3, "going back takes the last away")
	path.follow(Vector2(0.2, 4.1))
	path.follow(Vector2(0.1, 0.1))
	_check(path.closed() and path.keys().size() == 6 and path.keys()[5] == "edge|0|0|0|1", "home again: a room")
	path.follow(Vector2(-8, 0))
	_check(path.keys().size() == 6, "a closed room stays closed")
	path.follow(Vector2(0.1, 4.0))
	_check(not path.closed() and path.keys().size() == 5, "and opens when one goes back")

	# Doors open and close; dismantle is free without refund.
	_check(s.build("wall_door", "timber", "edge|0|0|2|0", 0), "build door")
	_check(s.toggle_door("edge|0|0|2|0") and s.pieces["edge|0|0|2|0"].open, "door opens")
	_check(not s.toggle_door(row[0]), "plain walls aren't doors")
	var wood_before: int = factory.totals.wood
	_check(s.dismantle(row[0]) and factory.totals.wood == wood_before, "dismantle is free, no refund")

	# Free build works even with an empty stash.
	factory.totals.wood = 0
	_check(s.build("roof", "timber", "tile|1|1|0", 1), "roof builds for free with no wood")
	factory.totals.wood = 10
	_check(s.build("roof", "timber", "tile|0|1|0", 1), "roof with wood")

	# Blocks: the face you aim at picks the cell next to it; drag fills a box.
	_check(s.target("block", Vector3(2.5, 0.1, -3.5)) == "block|2|0|-4", "block on the ground")
	_check(s.target("block", Vector3(2.5, 1.1, -3.5)) == "block|2|1|-4", "block stacked on top")
	var brick_wall: Array[String] = s.keys_between("block|0|0|-4", "block|3|2|-4")
	_check(brick_wall.size() == 12, "drag a 4x3 block wall")
	factory.totals.stone = 20
	for key in brick_wall:
		s.build("block", "brick", key, 0)
	_check(factory.totals.stone == 20 and s.pieces["block|3|2|-4"].material == "brick", "bricks are free")
	_check(not s.can_place("slab", "block|0|0|-4"), "block cell already taken")
	_check(s.build("glass_block", "timber", "block|1|1|-5", 0), "glass block")

	# Save/load through JSON.
	var count: int = s.pieces.size()
	var json := JSON.stringify(s.to_save())
	s.from_save({"pieces": {}})
	_check(s.pieces.is_empty(), "from_save clears")
	s.from_save(JSON.parse_string(json))
	_check(s.pieces.size() == count, "pieces survive save/load")
	_check(s.pieces["tile|0|1|0"].dir == 1 and s.pieces["tile|0|1|0"].dir is int, "dir survives as int")
	_check(s.pieces["edge|0|0|2|0"].open == true, "door state survives")

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
