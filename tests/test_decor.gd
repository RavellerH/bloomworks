extends SceneTree
## Headless test for furniture data: placing, stacking, removing with what sits on top, paint and
## save/load. Run: godot --headless --path . -s res://tests/test_decor.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Counters and sofas go up to the wall, corner pieces up to both, and curtains to the middle of the window.
func _against_walls(d: Node) -> void:
	var st: Node = root.get_node("Structures")
	var view: Node3D = load("res://scripts/build/structure_view.gd").new()
	root.add_child(view)
	var b: Node3D = load("res://scripts/build/build_system.gd").new()
	b.set_process(false)
	b.set_physics_process(false)
	b.set_process_unhandled_input(false)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(2, 1.6, 3)
	b.camera = cam
	st.restore("edge|0|0|0|0", {"type": "wall_window", "material": "cottage", "dir": 0, "open": false})
	st.restore("edge|0|0|0|1", {"type": "wall", "material": "cottage", "dir": 0, "open": false})
	var spot_of := func(tool: String, at: Vector3, yaw := 0.0) -> Vector3:
		b.tool = tool
		var spot := {"pos": at, "yaw": yaw, "parent": -1}
		b._to_the_wall(spot, d.ITEMS[tool])
		return spot.pos
	await physics_frame
	root.add_child(b)
	await physics_frame
	await physics_frame
	var corner: Vector3 = spot_of.call("counter_corner", Vector3(0.75, 0, 0.75))
	_check(corner.distance_to(Vector3(0.805, 0, 0.805)) < 0.02, "a corner counter stands against both walls: %s" % corner)
	var sink: Vector3 = spot_of.call("counter_sink", Vector3(2.0, 0, 0.5))
	_check(absf(sink.z - 0.425) < 0.02 and is_equal_approx(sink.x, 2.0), "a sink stands against the one behind it: %s" % sink)
	var side: Vector3 = spot_of.call("counter_drawers", Vector3(0.5, 0, 2.0), PI / 2.0)
	_check(absf(side.x - 0.425) < 0.02 and is_equal_approx(side.z, 2.0), "and a turned one against the other wall: %s" % side)
	var sofa: Vector3 = spot_of.call("sofa_corner", Vector3(0.5, 0, 0.5))
	var next: Vector3 = spot_of.call("sofa_middle", Vector3(1.5, 0, 0.5))
	_check(absf(sofa.z - next.z) < 0.01 and absf(sofa.x - 0.505) < 0.02, "a sofa's corner is in line with the next piece: %s, %s" % [sofa, next])
	_check(spot_of.call("counter_sink", Vector3(2.0, 0, 2.0)) == Vector3(2.0, 0, 2.0), "in the middle of a room it stays where it is put")
	var wall: StaticBody3D = view.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n.get_meta("piece_key", "") == "edge|0|0|0|0")[0]
	b.tool = "curtain_short"
	var hung: Dictionary = b._decor_spot({"position": Vector3(1.6, 1.4, 0.02), "normal": Vector3(1, 0, 0), "collider": wall})
	_check(hung.problem == "" and hung.pos.distance_to(Vector3(2.0, 1.72, 0.105)) < 0.01 and absf(hung.yaw) < 0.01, "curtains hang in the middle of the window: %s" % hung)
	b.loose = true
	_check(absf(b._decor_spot({"position": Vector3(1.6, 1.4, 0.1), "normal": Vector3(0, 0, 1), "collider": wall}).pos.x - 1.6) < 0.01, "and with Alt anywhere")
	st.remove("edge|0|0|0|0")
	st.remove("edge|0|0|0|1")
	b.queue_free()
	view.queue_free()
	cam.queue_free()


func _init() -> void:
	await process_frame
	var d: Node = root.get_node("Decor")
	var table: int = d.place("table", Vector3(1, 0, 1), 0.0)
	var bread: int = d.place("bread", Vector3(1, 0.78, 1), 0.0, table)
	var lamp: int = d.place("pendant", Vector3(1, 3, 1), 0.0)
	_check(table > 0 and bread > table and lamp > bread, "ids count up")
	_check(d.place("sofa_that_does_not_exist", Vector3.ZERO, 0.0) == -1, "unknown types refused")
	_check(d.children_of(table) == [bread], "bread sits on the table")
	_check(d.paint(table, "b8a3e3") and d.items[table].paint == "b8a3e3", "paint a table")

	var saved: Dictionary = JSON.parse_string(JSON.stringify(d.to_save()))
	d.remove(table)
	_check(not d.items.has(table) and not d.items.has(bread), "removing the table takes the bread too")
	_check(d.items.has(lamp), "the lamp stays")

	d.from_save(saved)
	_check(d.items.size() == 3, "save/load keeps three items")
	_check(d.items[bread].parent == table and d.items[table].paint == "b8a3e3", "load keeps stacking and paint")
	_check(is_equal_approx(d.items[bread].pos.y, 0.78), "load keeps positions")
	_check(d.place("candle", Vector3.ZERO, 0.0) > lamp, "new ids continue after loaded ones")

	var small: int = d.place("chair", Vector3(4, 0, 4), PI / 4.0, -1, "b8a3e3", 0.9)
	_check(is_equal_approx(d.box(d.items[small]).y, d.ITEMS.chair.size.y) and d.box(d.items[small]).x < d.ITEMS.chair.size.x, "a smaller chair is as high as before")
	_check(d.seat(d.items[small]).y == d.ITEMS.chair.seat.y, "and so is its seat")
	var big: int = d.place("plant", Vector3(5, 0, 4), 0.0, -1, "", 1.3)
	_check(is_equal_approx(d.box(d.items[big]).y, d.ITEMS.plant.size.y * 1.3), "a larger plant is larger every way")
	saved = JSON.parse_string(JSON.stringify(d.to_save()))
	d.from_save(saved)
	_check(is_equal_approx(d.items[big].size, 1.3) and is_equal_approx(d.items[small].yaw, PI / 4.0) and not d.items[table].has("size"), "sizes are kept, and only where there is one")
	var node: Node3D = load("res://scripts/build/decor_view.gd").build_item("plant", big, 1.3)
	var solid: CollisionShape3D = node.find_children("*", "CollisionShape3D", true, false)[0]
	_check(is_equal_approx(solid.shape.size.y, d.ITEMS.plant.size.y * 1.3) and solid.get_parent().scale == Vector3.ONE, "what is aimed at is as large, and not stretched")
	node.free()
	_check(d.sizes("vanity") == Vector2.ONE, "the dressing table stays as it is")

	var listed := []
	for room: Array in load("res://scripts/ui/build_ui.gd").ROOMS:
		listed.append_array(room[1])
	for id: String in listed:
		_check(d.ITEMS.has(id) and listed.count(id) == 1, "%s stands in one room of the catalog" % id)
	for id: String in ["counter_drawers", "counter_sink", "counter_corner", "wall_cupboard", "wall_cupboard_glass", "pan_rack", "bookcase_low", "shelf_open", "shelf_corner", "rug_square", "rug_runner", "rug_half",
			"sofa_left", "sofa_middle", "sofa_right", "sofa_corner", "nightstand", "blanket_chest", "curtain_short", "curtain_short_wide", "curtain_long", "curtain_wide", "half_wall"]:
		_check(id in listed and ResourceLoader.exists("res://assets/furniture/%s.glb" % id), "%s is there, and in the catalog" % id)
		var looks: Node3D = load("res://assets/furniture/%s.glb" % id).instantiate()
		var whole := AABB()
		for mi: MeshInstance3D in looks.find_children("*", "MeshInstance3D", true, false):
			var at := mi.transform * mi.get_aabb()
			whole = at if whole.size == Vector3.ZERO else whole.merge(at)
		var room: Vector3 = d.ITEMS[id].size
		_check(whole.size.x < room.x + 0.2 and whole.size.y < room.y + 0.35 and whole.size.z < room.z + 0.2, "%s fits its box: %s in %s" % [id, whole.size, room])
		looks.free()
		if d.ITEMS[id].has("like"):
			_check(d.ITEMS.has(d.kind(id)), "%s is like something" % id)
	await _against_walls(d)

	var b: Node = load("res://scripts/build/build_system.gd").new()
	b.aimed_object = "decor|%d" % small
	b.tool = "plant"
	for k in 20:
		b._size(1)
	_check(is_equal_approx(b.decor_size, 1.3), "no larger than that")
	b._another()
	_check(b.tool == "chair" and is_equal_approx(b.decor_size, 0.9) and b._carry_paint == "b8a3e3" and is_equal_approx(b.decor_yaw, PI / 4.0), "one more like it")
	b._decor = {"pos": Vector3(6.13, 0, 4.07), "yaw": b.decor_yaw, "parent": -1, "problem": ""}
	b._place_decor()
	b._place_decor()
	var last: Dictionary = d.items.values()[-1]
	_check(last.type == "chair" and last.paint == "b8a3e3" and is_equal_approx(last.size, 0.9), "and the one after that as well")
	b.edits.undo()
	b.edits.undo()
	_check(d.items.values()[-1].type != "chair" or d.items.size() == 6, "both undone")
	b.free()

	if _failures.is_empty():
		print("PASS test_decor")
	else:
		for f in _failures:
			print("FAIL ", f)
	quit()
