extends SceneTree
## Headless test for what is drawn on the ground: smoothing, gates where a path goes through, rubbing out,
## one step to undo, and saving. Run: godot --headless --path . -s res://tests/test_drawn.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _line(kind: String, points: Array, closed := false) -> Dictionary:
	return {"kind": kind, "points": points, "round": closed}


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 30:
		await process_frame
	var drawn: Script = load("res://scripts/build/drawn.gd")
	var build: Node = main.build
	var charm: Node = build._line
	var home: Vector2 = load("res://scripts/world/island.gd").PEAK_SITES.home[0]
	build.set_tool("line")
	_check(build.tool == "line" and build.name_of("line") != "", "it's a tool")

	var wobble := PackedVector2Array()
	for i in 41:
		wobble.append(Vector2(i * 0.5, 0.2 * (i % 2)))
	var even: PackedVector2Array = drawn.smooth(wobble, false)
	_check(even[0] == wobble[0] and even[-1].is_equal_approx(wobble[-1]), "it begins and ends where she did")
	for i in range(3, even.size() - 3):
		_check(absf(even[i].y - 0.1) < 0.03, "without the wobbles")
		_check(absf(even[i].distance_to(even[i + 1]) - 0.5) < 0.06, "and evenly")

	var row := range(21).map(func(i: int) -> Array: return [home.x - 5.0 + i * 0.5, home.y])
	var down := range(21).map(func(i: int) -> Array: return [home.x + 0.2, home.y - 5.0 + i * 0.5])
	for kind: String in ["fence", "wall", "hedge"]:
		var id: int = charm.add_line(_line(kind, row))
		_check(drawn.gates(id).is_empty() and drawn.view._nodes.has(id), "a %s, all in one" % kind)
		var solid: int = drawn.view._nodes[id].find_children("*", "CollisionShape3D", true, false).size()
		_check(solid > 3, "that one can't walk through")
		var path: int = charm.add_line(_line("path", down))
		await process_frame
		await process_frame
		_check(drawn.gates(id).size() == 1 and absf(drawn.gates(id)[0] - 5.2) < 0.05, "with a gate where a path goes through")
		var here := Vector3(home.x + 0.2, 0, home.y)
		here.y = load("res://scripts/world/island.gd").height(here.x, here.z) + 0.9
		var ray := PhysicsRayQueryParameters3D.create(here - Vector3(0, 0.3, 2), here + Vector3(0, -0.3, 2), 1)
		await physics_frame
		await physics_frame
		_check(main.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "that's open (%s)" % kind)
		build.edits.undo()
		await process_frame
		await process_frame
		_check(drawn.gates(id).is_empty() and drawn.lines.size() == 1, "and none without it")
		charm.rub(home + Vector2(1, 0))
		_check(drawn.lines.size() == 2, "rubbed out in the middle, it's two")
		charm._rubs = true
		charm.let_go()
		build.edits.undo()
		_check(drawn.lines.size() == 1 and drawn.lines[id].points.size() == 21, "one step makes it whole")
		build.edits.redo()
		_check(drawn.lines.size() == 2, "and again")
		build.edits.undo()
		build.edits.undo()
		_check(drawn.lines.is_empty() and drawn.view._nodes.is_empty(), "nothing's left")

	var ring := range(24).map(func(i: int) -> Array: return [home.x + cos(TAU * i / 24.0) * 5.0, home.y + sin(TAU * i / 24.0) * 5.0])
	var id: int = charm.add_line(_line("fence", ring, true))
	charm.rub(home + Vector2(-5, 0))
	_check(drawn.lines.size() == 1 and not drawn.lines[id].round, "a ring that's opened is still one fence")
	charm._before.clear()
	var saved: Array = JSON.parse_string(JSON.stringify(drawn.to_save()))
	drawn.put(id, {})
	drawn.from_save(saved)
	_check(drawn.lines.size() == 1 and drawn.lines[id].kind == "fence", "it's saved")
	_check(drawn.new_id() > id, "and the next one doesn't take its place")
	_check(drawn.why_not(Vector2(0, -100)) != "", "not in the town")
	drawn.from_save([])

	var garden: Node = build._garden
	var island: Script = load("res://scripts/world/island.gd")
	await physics_frame
	await physics_frame
	var dry: float = island.height(home.x, home.y)
	var round_it := range(24).map(func(i: int) -> Array: return [home.x + cos(TAU * i / 24.0) * 4.0, home.y + sin(TAU * i / 24.0) * 4.0])
	_check(garden._kinds() == ["flowers", "pond", "earth", "ivy"] and charm._kinds() == ["path", "fence", "wall", "hedge"], "each charm has its own")
	var pond: int = garden.add_line(_line("pond", round_it, true))
	_check(pond > 0 and drawn.lines[pond].level < dry and island.height(home.x, home.y) < drawn.lines[pond].level - 0.5, "a pond is a hollow with water in it")
	saved = JSON.parse_string(JSON.stringify(drawn.to_save()))
	drawn.from_save(saved)
	_check(drawn.lines.has(pond) and drawn.lines[pond].level < dry and drawn.lines[pond].was.size() > 30, "it's saved with its water")
	build.edits.undo()
	_check(drawn.lines.is_empty() and absf(island.height(home.x, home.y) - dry) < 0.02, "undone, the ground's as it was")
	build.edits.redo()
	_check(drawn.lines.has(pond) and island.height(home.x, home.y) < dry - 0.5, "and done again")
	garden.rub(home)
	garden._rubs = true
	garden.let_go()
	_check(drawn.lines.is_empty() and absf(island.height(home.x, home.y) - dry) < 0.02, "rubbed out anywhere, it's gone, and filled in")
	build.edits.undo()
	_check(drawn.lines.has(pond) and island.height(home.x, home.y) < dry - 0.5, "one step brings it back")
	build.edits.undo()
	for drawn_so: Array in [[Vector2(0, 0)], [Vector2(-1, 0), Vector2(1, 0.2)], [Vector2(-1.2, -1), Vector2(1.2, -1), Vector2(1.2, 1), Vector2(-1.2, 1)], [Vector2(-3, -3), Vector2(3, 3), Vector2(3, -3), Vector2(-3, 3)]]:
		garden.way = garden._kinds().find("pond")
		garden._drawing = true
		garden._stroke = PackedVector2Array(drawn_so.map(func(q: Vector2) -> Vector2: return q + home))
		garden.let_go()
		var wet := 0
		var all := 0
		if drawn.lines.size() == 1:
			var one: Dictionary = drawn.lines.values()[0]
			var shore: PackedVector2Array = drawn.points(one)
			for i in 400:
				var at := home + Vector2(i % 20 - 9.5, i / 20 - 9.5) * 0.4
				if Geometry2D.is_point_in_polygon(at, shore):
					all += 1
					wet += int(island.height(at.x, at.y) < one.level)
		_check(all > 40 and wet > all * 0.85, "however it's drawn, there's water to be seen in it (%d of %d)" % [wet, all])
		build.edits.undo()
	var paint: int = island.data.get_control(Vector3(roundf(home.x), 0, roundf(home.y)))
	var bare: int = garden.add_line(_line("earth", row))
	garden.add_line(_line("flowers", down))
	await process_frame
	await process_frame
	_check(island.data.get_control(Vector3(roundf(home.x), 0, roundf(home.y))) != paint, "the ground's trodden bare")
	drawn.put(bare, {})
	await process_frame
	await process_frame
	_check(island.data.get_control(Vector3(roundf(home.x), 0, roundf(home.y))) == paint, "and green again")
	drawn.from_save([])

	var plan: Script = load("res://scripts/build/house_plan.gd")
	var structures: Node = root.get_node("Structures")
	var plot := Rect2i(Vector2i((home / 4.0).floor()) - Vector2i(1, 1), Vector2i(2, 2))
	structures.restore_all(plan.pieces(plot, plan.level(plot), 2, home + Vector2(0, 60)))
	for i in 4:
		await physics_frame
	var at_wall := range(9).map(func(i: int) -> Array: return [plot.position.x * 4.0 + 1.0 + i * 0.5, plot.end.y * 4.0])
	drawn.put(90, {"kind": "ivy", "points": at_wall, "round": false, "tall": 2.4, "from": [home.x, plot.end.y * 4.0 + 6.0]})
	for i in 20:
		await create_timer(0.02).timeout
	var leaves: MeshInstance3D = drawn.view._nodes[90].find_children("*", "MeshInstance3D", true, false)[0]
	_check(leaves.get_aabb().end.y > dry + 1.9, "ivy climbs as high as it was drawn")
	_check(leaves.get_aabb().position.z > plot.end.y * 4.0 - 0.25, "on the side it was drawn from")
	drawn.from_save(JSON.parse_string(JSON.stringify(drawn.to_save())))
	_check(drawn.lines[90].tall == 2.4 and drawn.rubbed(drawn.lines[90], Vector2(at_wall[4][0], at_wall[4][1]), 0.3)[0].tall == 2.4, "it's saved, and what's left of it is as tall")
	for key: String in structures.pieces.keys():
		structures.remove(key)
	for i in 60:
		await create_timer(0.02).timeout
	leaves = drawn.view._nodes[90].find_children("*", "MeshInstance3D", true, false)[0]
	_check(leaves.get_aabb().end.y < dry + 0.6, "without the wall it's on the ground")
	drawn.from_save([])

	await physics_frame
	await physics_frame
	var charm_t: Node = build._tower
	build.camera.global_position = Vector3(home.x, dry + 3.0, home.y + 15.0)
	var tower: int = charm_t.raise(home, 4.0)
	_check(tower > 0 and drawn.tower_at(home + Vector2(3, 0)) == tower and drawn.tower_at(home + Vector2(6, 0)) == -1, "a round tower stands")
	await physics_frame
	await physics_frame
	_check(charm_t.raise(home + Vector2(3, 0), 4.0) == -1, "and nothing else in the same place")
	await create_timer(1.8).timeout                 # it comes up out of the ground
	await physics_frame
	await physics_frame
	_check(drawn.view._nodes[tower].position == Vector3.ZERO, "all the way up")
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var in_by := PhysicsRayQueryParameters3D.create(Vector3(home.x, dry + 1.2, home.y + 8.0), Vector3(home.x, dry + 1.2, home.y), 1)
	_check(space.intersect_ray(in_by).is_empty(), "its door is toward her, and open")
	var shape: RefCounted = load("res://scripts/build/tower_charm.gd").shape(drawn.lines[tower])
	_check(shape.flights.size() == 1 and shape.floors.size() == 2, "with one stair to two floors")
	var taller: Dictionary = drawn.lines[tower].duplicate(true)
	taller.floors = 4
	charm_t._change(tower, taller)
	drawn.from_save(JSON.parse_string(JSON.stringify(drawn.to_save())))
	_check(drawn.lines[tower].floors == 4 and absf(drawn.lines[tower].r - 4.0) < 0.01, "it's saved")
	build.edits.undo()
	_check(int(drawn.lines[tower].floors) == 2, "undone, it's as tall as it was")
	charm_t._take_down(tower)
	_check(drawn.lines.is_empty() and absf(island.height(home.x, home.y) - dry) < 0.02, "taken down")
	build.edits.undo()
	_check(drawn.lines.has(tower), "and put back")
	drawn.from_save([])

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
