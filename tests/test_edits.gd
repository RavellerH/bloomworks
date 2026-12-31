extends SceneTree
## Headless test for copying, pasting and undoing what has been built.
## Run: godot --headless --path . -s res://tests/test_edits.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var f: Node = root.get_node("Factory")
	var st: Node = root.get_node("Structures")
	var d: Node = root.get_node("Decor")
	var blueprint: Script = load("res://scripts/build/blueprint.gd")
	var edits: RefCounted = load("res://scripts/build/edits.gd").new()
	f.creative = true

	f.build("cauldron", Vector2i(0, 0), 1)
	f.build("ribbon", Vector2i(1, 0), 1)
	st.restore("tile|0|0|0", {"type": "foundation", "dir": 0})
	st.restore("edge|0|0|0|0", {"type": "wall", "dir": 0, "paint": "f4b6cf", "paint_b": "9ccfee"})
	st.restore("block|1|0|2", {"type": "brick", "dir": 0})
	var table: int = d.place("table", Vector3(1, 0, 3), 0.0)
	d.place("bread", Vector3(1, 0.78, 3), 0.0, table)
	var copy: RefCounted = blueprint.copied(Vector2i(0, 0), Vector2i(1, 1))
	_check(copy.size() == 7, "seven things copied, not %d" % copy.size())

	var same: Dictionary = copy.laid(copy.anchor, 0, 0)
	_check(same.machines == copy.machines and same.pieces == copy.pieces, "put back in place it is the same")
	var round_trip: Dictionary = copy.laid(copy.anchor, 4, 0)
	_check(round_trip.pieces == copy.pieces and round_trip.machines == copy.machines, "four turns come back to the start")

	var turned: Dictionary = copy.laid(copy.anchor, 1, 1)
	var cauldron: Array = turned.machines.filter(func(m: Array): return m[1].type == "cauldron")[0]
	var ribbon: Array = turned.machines.filter(func(m: Array): return m[1].type == "ribbon")[0]
	_check(ribbon[0] - cauldron[0] == Vector2i(0, 1) and ribbon[1].dir == 2, "an eastward ribbon turns to run south")
	_check(turned.pieces.any(func(p: Array): return p[0] == "edge|1|1|0|1"), "a north wall becomes an east wall, a storey up")
	var wall: Dictionary = turned.pieces.filter(func(p: Array): return p[1].type == "wall")[0][1]
	_check(wall.paint == "9ccfee" and wall.paint_b == "f4b6cf", "its two colours keep facing the same rooms")
	_check(st.pieces["edge|0|0|0|0"].paint == "f4b6cf", "turning a copy leaves the first alone")

	st.restore("diag|0|0|0|0", {"type": "wall_window_box", "dir": 2, "paint": "f4b6cf", "paint_b": "9ccfee"})
	var slanted: RefCounted = blueprint.copied(Vector2i(0, 0), Vector2i(1, 1))
	for k in 5:
		var one: Array = slanted.laid(slanted.anchor, k, 0).pieces.filter(func(p: Array) -> bool: return p[0].begins_with("diag"))[0]
		var out: Vector3 = st.piece_transform(one[0], 0).basis.z * (1.0 if one[1].dir < 2 else -1.0)
		var was: Vector3 = Basis(Vector3.UP, -k * PI / 2.0) * -st.piece_transform("diag|0|0|0|0", 0).basis.z
		_check(out.is_equal_approx(was), "a slanted wall turned %d times still looks out" % k)
		_check((one[1].paint == "9ccfee") == (one[1].dir < 2), "with the same colour outside")
	st.remove("diag|0|0|0|0")

	var before: Dictionary = f.machines.duplicate()
	edits.change([["machine", Vector2i(8, 8)]], func(): f.build("chest", Vector2i(8, 8), 2))
	edits.change([["machine", Vector2i(8, 8)]], func(): f.paint(Vector2i(8, 8), "b8a3e3"))
	edits.change([["piece", "tile|0|0|0"]], func(): st.remove("tile|0|0|0"))
	_check(not edits.change([["piece", "tile|0|0|0"]], func(): pass), "nothing done is nothing to undo")
	edits.undo()
	_check(st.pieces.has("tile|0|0|0"), "a removed floor comes back")
	edits.undo()
	_check(f.machines[Vector2i(8, 8)].get("paint", "") == "", "paint comes off")
	edits.undo()
	_check(f.machines.size() == before.size(), "the chest is gone")
	_check(edits.undo() == "Nothing to undo", "that was all")
	edits.redo()
	edits.redo()
	_check(f.machines[Vector2i(8, 8)].paint == "b8a3e3" and f.machines[Vector2i(8, 8)].dir == 2, "both done again")

	f.creative = false
	f.totals.clear()
	edits.undo()
	edits.undo()
	_check(f.totals.is_empty(), "what was built for nothing gives nothing back")
	edits.redo()
	_check(f.machines.has(Vector2i(8, 8)) and f.totals.is_empty(), "and is there again for nothing")
	edits.undo()
	f.totals = f.MACHINES.chest.cost.duplicate()
	edits.change([["machine", Vector2i(8, 8)]], func(): f.build("chest", Vector2i(8, 8), 2))
	_check(f.machines.has(Vector2i(8, 8)) and f.totals.values().all(func(n: int) -> bool: return n == 0), "a chest that was paid for")
	f.totals.clear()
	f.creative = true
	edits.undo()
	_check(f.totals == f.MACHINES.chest.cost, "gives its makings back at her ease as well")
	f.creative = false
	edits.redo()
	f.totals.clear()
	edits.undo()
	var refund: Dictionary = f.totals.duplicate()
	_check(refund == f.MACHINES.chest.cost, "undoing a chest gives back what it cost")
	f.totals.clear()
	edits.redo()
	_check(not f.machines.has(Vector2i(8, 8)), "no chest without the makings")

	# A copy laid over something of hers leaves it as it is, and so does taking the copy back.
	f.creative = true
	f.place("cauldron", Vector2i(20, 0), 1)
	f.select_recipe(Vector2i(20, 0), "moon_potion")
	f.place("chest", Vector2i(20, 3), 0)
	f.paint(Vector2i(20, 3), "b8a3e3")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var stood: Dictionary = edits.state_of("machine", Vector2i(20, 3))
	var kept := 0
	for cell: Vector2i in [Vector2i(20, 0), Vector2i(20, 3)]:
		kept += int(f.machines.has(cell))
	_check(kept == 2, "both stand")
	main.build.blueprint = blueprint.copied(blueprint.tile_of(f.cell_to_world(Vector2i(20, 0))), blueprint.tile_of(f.cell_to_world(Vector2i(20, 0))))
	_check(main.build.blueprint.machines.size() > 0, "a cauldron copied")
	main.build.has_aim = true
	main.build.aim_point = f.cell_to_world(Vector2i(20, 3)) + Vector3(0, f.machines[Vector2i(20, 3)].h, 0)
	main.build._paste()
	main.build.edits.undo()
	_check(f.machines.has(Vector2i(20, 3)) and edits.state_of("machine", Vector2i(20, 3)) == stood, "what stood there still does, as it was")

	# A gatherer turns to the side a ribbon is drawn out of it, and back again.
	var grower := Vector2i(-20, 20)
	f.source_nodes[grower] = "moonpetal"
	var lies: Vector3 = f.cell_to_world(grower)
	f.build("gatherer", grower, 0, load("res://scripts/world/island.gd").height(lies.x, lies.z))
	var ways: Script = load("res://scripts/factory/ribbon_path.gd")
	var level := func(_cell: Vector2i, _near: float) -> Dictionary: return {"h": 0.0, "ground": true}
	for k in 4:
		var row: Array = ways.between(grower, grower + f.DIRS[k] * 4, 0.0, 0, level)
		_check(row.size() == 4 and row[0].slice(0, 2) == [grower + f.DIRS[k], k], "a ribbon leaves a gatherer to side %d" % k)
	main.build._lay_from = grower
	main.build._lay_of = []
	var side: Array = ways.between(grower, grower + Vector2i(3, 0), 0.0, 0, level)
	_check(main.build._turned_to(grower, side[0]) == [[grower, 1]], "it has to turn for that")
	edits.change([["machine", grower]], func(): f.face(grower, 1))
	_check(f.machines[grower].dir == 1 and f.beside(grower, 1) == grower + Vector2i(1, 0), "it has turned")
	edits.undo()
	_check(f.machines[grower].dir == 0, "and turned back")

	# R turns what already stands, with all that's in it, and Z turns it back.
	var chest := Vector2i(-20, 24)
	f.build("chest", chest, 0, 0.0)
	f.put(chest, "moonpetal", 5)
	main.build._turn_round(chest)
	_check(f.machines[chest].dir == 1 and f.held(chest) == 5, "a chest turns, and keeps what is in it")
	main.build.edits.undo()
	_check(f.machines[chest].dir == 0 and f.held(chest) == 5, "undone the same way")

	# Large machines: copied whole, turned, taken away and brought back; and a ribbon finds the doors behind them.
	f.machines.clear()
	f._column.clear()
	f._sides.clear()
	var big := Vector2i(20, 20)
	_check(f.build("alchemy_table", big, 0, 0.0, true, false, true), "a large table is built")
	_check(edits.state_of("machine", big).get("wide", false), "its size is remembered")
	var whole: RefCounted = blueprint.copied(blueprint.tile_of(f.cell_to_world(big)) - Vector2i(3, 3), blueprint.tile_of(f.cell_to_world(big)) + Vector2i(3, 3))
	_check(whole.machines.size() == 1, "it is copied")
	for k in 4:
		var put: Array = whole.laid(whole.anchor + Vector2i(12, 0), k, 0).machines[0]
		_check(edits.put_machine(put[0], put[1]) and f.squares_of(put[0]).size() == 4 and f.machines[put[0]].dir == k, "a copy turned %d times is as large" % k)
		f.dismantle(put[0])
	edits.change([["machine", big]], func(): f.dismantle(big))
	_check(f.column(big + Vector2i(1, 1)).is_empty(), "it's gone")
	edits.undo()
	_check(f.column(big + Vector2i(1, 1)) == [big], "and back, on all its ground")
	var stands: Array = f.squares_of(big)
	stands.sort()
	var at := big
	for k in 4:
		main.build._turn_round(at)
		_check(f.machines.size() == 1, "one table still, after %d turns" % (k + 1))
		at = f.machines.keys()[0]
		var now: Array = f.squares_of(at)
		now.sort()
		_check(f.machines[at].dir == (k + 1) % 4 and now == stands, "a large table turns on its own ground")
	_check(at == big, "and comes right round")
	main.build.edits.undo()
	main.build.edits.redo()
	_check(f.machines.keys() == [big] and f.machines[big].dir == 0, "undone and done again")
	var path: Script = load("res://scripts/factory/ribbon_path.gd")
	var under := func(_cell: Vector2i, _near: float) -> Dictionary: return {"h": 0.0, "ground": true}
	for k in 2:
		var row: Array = path.between(big + Vector2i(-3 + 7 * k, 5), big, 0.0, 0, under)
		_check(not row.is_empty() and row[-1][0] in f.doors_of("alchemy_table", big, 0) and row[-1][1] == 0, "ribbon %d is led into a door behind" % k)
		_check(row.size() == 7, "by the nearest one, not %d ribbons long" % row.size())
		for r: Array in row:
			f.build("ribbon", r[0], r[1], r[2], r[3])
	_check(f.feeders(big).size() == 2, "and both feed it")
	var out: Array = path.between(big, big + Vector2i(0, -5), 0.0, 0, under)
	_check(not out.is_empty() and out[0][0] == big + Vector2i(0, -1), "what it makes leaves in front")

	if _failures.is_empty():
		print("PASS test_edits")
	else:
		for failure in _failures:
			print("FAIL ", failure)
	quit()
