extends SceneTree
## Headless test for furnishing a room at once: what fits where, clear of doors and of what stands there, one
## step to undo, and rooms of her own. Run: godot --headless --path . -s res://tests/test_rooms.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _wall(key: String, type := "wall") -> void:
	root.get_node("Structures").restore(key, {"type": type, "material": "cottage", "dir": 0, "open": false})


func _init() -> void:
	await process_frame
	var st: Node = root.get_node("Structures")
	var d: Node = root.get_node("Decor")
	var sets: GDScript = load("res://scripts/build/room_sets.gd")
	sets.mine = []
	# three squares by two: windows behind, a door in front
	for x in 3:
		for z in 2:
			st.restore("tile|%d|0|%d" % [x, z], {"type": "foundation", "material": "cottage", "dir": 0, "open": false})
		_wall("edge|%d|0|0|0" % x, ["wall_window", "wall_window_wide", "wall"][x])
		_wall("edge|%d|0|2|0" % x, "wall_door" if x == 1 else "wall")
	for z in 2:
		_wall("edge|0|0|%d|1" % z)
		_wall("edge|3|0|%d|1" % z)

	for id: String in sets.READY:
		var room: Dictionary = sets.READY[id]
		for t: Array in room.things:
			for type: String in t[0].split("/"):
				_check(type == "curtain" or d.ITEMS.has(type), "%s: %s is furniture" % [id, type])
			if t.size() > 5 and t[5] >= 0:
				_check(d.ITEMS[room.things[t[5]][0].get_slice("/", 1) if "/" in room.things[t[5]][0] else room.things[t[5]][0]].get("top", false), "%s: something may stand on %s" % [id, room.things[t[5]][0]])
		for x in 3:
			for z in 2:
				var best: Dictionary = sets.best(room, Vector2i(x, z), 0, 0.03, -1, Vector3(x * 4 + 2, 0, z * 4 + 2))
				var what := "%s at %d, %d" % [id, x, z]
				_check(not best.is_empty() and best.things.size() >= room.things.size() * 0.4, "%s: most of it stands (%d of %d)" % [what, best.get("things", []).size(), room.things.size()])
				_apart(sets, d, best.get("things", []), what)
				for t: Array in best.get("things", []):
					_check(t[2].x > 0.09 and t[2].z > 0.09 and t[2].x < 11.91 and t[2].z < 7.91, "%s: %s stays indoors" % [what, t[1]])
					_check(d.ITEMS[t[1]].has("floorlike") or d.ITEMS[t[1]].mount == "wall" or absf(t[2].x - 6.0) > 0.7 or t[2].z < 6.7, "%s: %s is clear of the door" % [what, t[1]])
		var corner: Dictionary = sets.best(room, Vector2i(0, 0), 0, 0.03, -1, Vector3(2, 0, 2))
		_check(corner.turn == 0 and corner.left <= (3 if id == "sitting" else 1), "%s: in the corner it's made for all of it stands, %d left out" % [id, corner.left])
		_check(corner.things.any(func(t: Array) -> bool: return t[1].begins_with("curtain")), "%s: with curtains at the window" % id)
	var far: Dictionary = sets.best(sets.READY.kitchen, Vector2i(2, 0), 0, 0.03, -1, Vector3(10, 0, 2))
	_check(far.turn == 1, "in the other corner it turns to have both walls (%d)" % far.turn)
	_check(sets.best(sets.READY.kitchen, Vector2i(5, 5), 0, 0.03, -1, Vector3(22, 0, 22)).is_empty(), "nothing without a floor")
	_check(sets.best(sets.READY.sitting, Vector2i(0, 0), 0, 0.03, 1, Vector3(2, 0, 2)).is_empty() == false, "two squares go the other way too")
	_wall("edge|1|0|0|1")
	_wall("edge|0|0|1|0")
	_check(sets.best(sets.READY.sitting, Vector2i(0, 0), 0, 0.03, -1, Vector3(2, 0, 2)).is_empty(), "two squares don't go through a wall")
	st.remove("edge|1|0|0|1")
	st.remove("edge|0|0|1|0")

	# by hand, with the charm
	var b: Node3D = load("res://scripts/build/build_system.gd").new()
	var charm: Node3D = load("res://scripts/build/room_charm.gd").new()
	b._ghost_ok = StandardMaterial3D.new()
	charm.build = b
	root.add_child(charm)
	b.tool = "room"
	b.has_aim = true
	b.aim_point = Vector3(2, 0.03, 2)
	charm.furnish()
	var n: int = d.items.size()
	_check(n >= sets.READY.kitchen.things.size() - 1, "a kitchen: %d things" % n)
	var bread: Array = d.items.values().filter(func(it: Dictionary) -> bool: return it.type == "bread")
	_check(bread.size() == 1 and d.items[bread[0].parent].type == "table", "the bread is on the table")
	charm.furnish()
	_check(d.items.size() == n, "the same again in the same place does nothing")

	var kept: Dictionary = sets.taken(Vector2i(0, 0), Vector2i(0, 0), 0, 0.03)
	_check(kept.things.size() == n and kept.size == [1, 1], "all of it is kept: %d of %d" % [kept.things.size(), n])
	charm._named("The Warm Kitchen", kept)
	_check(charm._room().name == "The Warm Kitchen" and not charm.keeping(), "and it's the one in hand")
	var saved: Array = JSON.parse_string(JSON.stringify(sets.to_save()))
	sets.from_save(saved)
	b.edits.undo()
	_check(d.items.is_empty(), "one step undoes the room")
	charm.let_go()
	charm.furnish()
	_check(d.items.size() == n, "her own goes back as it was: %d of %d" % [d.items.size(), n])
	_check(d.items.values().any(func(it: Dictionary) -> bool: return it.type == "bread" and d.items.get(it.parent, {}).get("type", "") == "table"), "bread and all")
	b.aim_point = Vector3(10, 0.03, 2)
	charm.let_go()
	charm._look()
	_check(charm._plan.things.size() >= n * 0.6, "and into another corner, as far as the walls are alike: %d" % charm._plan.things.size())

	if _failures.is_empty():
		print("PASS")
	for f in _failures:
		print("FAIL ", f)
	sets.mine = []
	charm.free()
	b.free()
	quit(1 if not _failures.is_empty() else 0)


func _apart(sets: GDScript, d: Node, things: Array, what: String) -> void:
	for i in things.size():
		for k in i:
			var a: Array = things[i]
			var b: Array = things[k]
			if a[6] >= 0 or b[6] >= 0 or d.ITEMS[a[1]].has("floorlike") or d.ITEMS[b[1]].has("floorlike"):
				continue
			_check(not sets._meets(sets._ground(a[1], a[2], a[3], a[4]), sets._ground(b[1], b[2], b[3], b[4])), "%s: %s and %s are apart" % [what, a[1], b[1]])
