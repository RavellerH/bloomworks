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
	var refund: Dictionary = f.totals.duplicate()
	_check(refund == f.MACHINES.chest.cost, "undoing a chest gives back what it cost")
	f.totals.clear()
	edits.redo()
	_check(not f.machines.has(Vector2i(8, 8)), "no chest without the makings")

	if _failures.is_empty():
		print("PASS test_edits")
	else:
		for failure in _failures:
			print("FAIL ", failure)
	quit()
