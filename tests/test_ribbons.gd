extends SceneTree
## Headless test for drawing out rows of ribbons: straight, round corners, round things, machine to machine;
## and that what comes in at one end goes out at the other.
## Run: godot --headless --path . -s res://tests/test_ribbons.gd

var _failures: Array[String] = []
var _f: Node


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _flat(_cell: Vector2i, _h: float) -> Dictionary:
	return {"h": 0.0, "ground": true}


func _walks(row: Array) -> bool:
	for i in row.size() - 1:
		if row[i][0] + _f.DIRS[row[i][1]] != row[i + 1][0]:
			return false
	return true


func _init() -> void:
	await process_frame
	_f = root.get_node("Factory")
	var paths: Script = load("res://scripts/factory/ribbon_path.gd")
	_f.set_physics_process(false)
	_f.source_nodes = {}
	_f.creative = true
	var a := Vector2i(10, 10)
	var row: Array = paths.between(a, a + Vector2i(6, 0), 0.0, 0, _flat)
	_check(row.size() == 7 and _walks(row) and row[6][1] == 1, "straight, and the last goes on the same way")
	row = paths.between(a, a, 0.0, 2, _flat)
	_check(row.size() == 1 and row[0][1] == 2, "one by itself faces the way it was turned")
	row = paths.between(a, a + Vector2i(4, 5), 0.0, 0, _flat)
	var turns := range(row.size() - 1).filter(func(i: int) -> bool: return row[i][1] != row[i + 1][1]).size()
	_check(row.size() == 10 and _walks(row) and turns == 1, "one corner is enough")
	for y in range(6, 15):
		_f.place("chest", Vector2i(13, y), 0)
	row = paths.between(a, a + Vector2i(6, 0), 0.0, 0, _flat)
	_check(row.size() > 7 and _walks(row) and row.all(func(r: Array) -> bool: return not _f.machines.has(r[0])), "round what is in the way")
	_f.machines.clear()
	_f.place("cauldron", a, 1)
	_f.place("chest", a + Vector2i(6, 4), 0)
	row = paths.between(a, a + Vector2i(6, 4), 0.0, 0, _flat)
	_check(not row.is_empty() and row[0][0] == a + Vector2i(1, 0) and _walks(row) and row[-1][0] + _f.DIRS[row[-1][1]] == a + Vector2i(6, 4), "out of the front of one machine and into another")
	for r: Array in row:
		_f.place("ribbon", r[0], r[1])
	_f.machines[a].output = "moon_potion"
	_f.machines[a].output_n = 1
	for i in 60 * 30:
		_f._physics_process(1.0 / 60.0)
	_check(_f.stored("moon_potion") + int(_f.machines[a + Vector2i(6, 4)].contents.get("moon_potion", 0)) >= 1, "a potion goes the whole way")
	_check(paths.between(a, a + Vector2i(40, 40), 0.0, 0, _flat).is_empty(), "not for ever")
	_check(paths.between(Vector2i(50, 50), Vector2i(54, 50), 0.0, 0, func(c: Vector2i, _h: float) -> Dictionary: return {} if c.x == 52 else {"h": 0.0, "ground": true}).is_empty(), "not over a gap")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
