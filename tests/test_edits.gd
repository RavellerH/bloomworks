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

	if _failures.is_empty():
		print("PASS test_edits")
	else:
		for failure in _failures:
			print("FAIL ", failure)
	quit()
