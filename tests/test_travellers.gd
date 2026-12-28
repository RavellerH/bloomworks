extends SceneTree
## Headless test for whoever brings things to Moonwell on foot: dry, gentle ways with nothing growing in them, a clock
## that never makes them jump, room for the witch on the cart, and nobody on the road when she has built across it.
## Run: godot --headless --path . -s res://tests/test_travellers.gd (with a window it looks at the planting as well)

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok and not what in _failures:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(4.0).timeout
	main.playing = true
	var town: Node = root.get_node("Town")
	var state: Node = root.get_node("StoryState")
	var view: Node = main.build.travellers
	var kit: Script = load("res://scripts/world/travellers.gd")
	var island: Script = load("res://scripts/world/island.gd")
	var over: Script = load("res://scripts/world/river_bridge.gd")
	var gathering: Script = load("res://scripts/world/gathering.gd")
	var lines: Dictionary = load("res://scripts/world/road_lines.gd").ALL
	town.debug_clock_frozen = true
	root.get_node("Weather").debug_kind = "clear"

	var solid := {}
	var soft := {}
	for stand: Node in get_nodes_in_group("growing") + get_nodes_in_group("trunks"):
		var kind: String = stand.get_meta("kind", "")
		if not stand is MultiMeshInstance3D or stand.multimesh.mesh == null or kind in ["", "reeds"]:
			continue
		var tall: bool = kind in load("res://scripts/world/trunks.gd").KINDS
		var size: Vector3 = stand.multimesh.mesh.get_aabb().size
		for k in stand.multimesh.instance_count:
			var it: Transform3D = stand.global_transform * stand.multimesh.get_instance_transform(k)
			var big: Vector3 = it.basis.get_scale() * size
			if big.y > 0.75:
				var r := 0.4 if tall and kind != "rock" else maxf(big.x, big.z) * 0.36
				(solid if tall else soft).get_or_add(Vector2i(roundi(it.origin.x / 4.0), roundi(it.origin.z / 4.0)), []).append([Vector2(it.origin.x, it.origin.z), r])
	if DisplayServer.get_name() == "headless":       # nobody can say where the plants are, without a window
		solid.clear()
		soft.clear()
	for key: String in lines:
		var way: Curve2D = kit.line(key)
		var long := way.get_baked_length()
		var bumps := 0
		var brushes := 0
		var was: float = over.height(way.sample_baked(0.0))
		var s := 4.0
		while s < long:
			var p := way.sample_baked(s)
			var h: float = over.height(p)
			_check(h > -0.6, "%s: dry feet (%.1f at %s)" % [key, h, p])
			_check(not over.on(p, 6.0) or absf(p.y - over.WEST.z) < 0.35 or p.x < over.WEST.x + 1.0 or p.x > over.EAST.x - 1.0, "%s: over the middle of the bridge (%s)" % [key, p])
			_check(absf(h - was) < 0.9 or s < 6.0, "%s: no cliff (%.1f at %s)" % [key, h - was, p])
			was = h
			for where: Array in [[solid, 0], [soft, 1]]:
				var hit := false
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						for one: Array in where[0].get(Vector2i(roundi(p.x / 4.0) + dx, roundi(p.y / 4.0) + dy), []):
							hit = hit or p.distance_to(one[0]) < one[1] + 1.35
				if hit and where[1] == 0:
					bumps += 1
				elif hit:
					brushes += 1
			s += 1.0
		if OS.get_environment("TELL") != "":
			print("%s: %d m, %d m by a trunk or a rock, %d m through leaves" % [key, long, bumps, brushes])
		_check(bumps <= 4 and brushes <= long * 0.04, "%s: a way with nothing in it (%d, %d)" % [key, bumps, brushes])

	for id: String in gathering.ALL:
		var way: Curve2D = kit.line(id + ":0")
		if way == null:
			continue
		var long := way.get_baked_length()
		var both := {}
		for day in [4, 5]:
			var last := []
			for step in 1440:
				var now: Array = kit.due(id, long, day, step / 60.0)
				if not now.is_empty():
					both[now[1]] = true
					_check(now[0] >= 0.0 and now[0] <= long, "%s: on the road" % id)
					if not last.is_empty():
						_check(absf(now[0] - last[0]) < 2.5, "%s: at a walk" % id)
				last = now
		_check(both.size() == 3, "%s: there, a rest, and home" % id)

	for k in range(1, 4):
		state.set_flag("place:tea:%d" % k)
	var tea: Curve2D = kit.line("tea:0")
	var day := 2
	while root.get_node("Festival").is_day(day) or kit.due("tea", tea.get_baked_length(), day, 9.5).is_empty() or kit.due("tea", tea.get_baked_length(), day, 9.5)[1] != 1.0:
		day += 1
	town.minutes = (day - 1) * 1440.0 + 9.5 * 60.0
	var p := tea.sample_baked(kit.due("tea", tea.get_baked_length(), day, 9.5)[0])
	main.player.global_position = Vector3(p.x + 6.0, island.height(p.x + 6.0, p.y) + 0.2, p.y)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = Vector3(p.x + 9.0, over.height(p) + 3.0, p.y)
	cam.make_current()
	var till := Time.get_ticks_msec() + 12000
	while not view.trips.has("tea") and Time.get_ticks_msec() < till:       # with a window the title is still setting the clock for itself
		town.minutes = (day - 1) * 1440.0 + 9.5 * 60.0
		await physics_frame
	_check(view.trips.has("tea"), "somebody's on the way with tea")
	if view.trips.has("tea"):
		var trip: Node = view.trips.tea
		_check(view.hint("tea").begins_with("E  Sit"), "there's a seat")
		_check(trip.walker.global_position.distance_to(trip.cart.global_position) > 1.6, "the cart keeps its distance")
		view.use("tea")
		town.debug_clock_frozen = false
		var from: Vector3 = main.player.global_position
		await create_timer(3.0).timeout
		_check(trip.aboard and main.player.global_position.distance_to(from) > 1.5, "she rides along (%.1f m)" % main.player.global_position.distance_to(from))
		main.player.stand_up()
		await create_timer(0.4).timeout
		_check(not trip.aboard and not trip._firm.disabled, "and gets down when she likes")
		town.debug_clock_frozen = true
	main.player.global_position = Vector3(0, 2, 200)
	cam.global_position = Vector3(0, 6, 210)
	await create_timer(1.6).timeout
	_check(view.trips.is_empty(), "nobody's drawn where nobody looks")
	var half := tea.sample_baked(tea.get_baked_length() * 0.5)
	var factory: Node = root.get_node("Factory")
	factory.machines[factory.world_to_cell(Vector3(half.x, 0, half.y))] = {"type": "chest"}
	view._survey()
	_check(not view._clear("tea:0", tea), "nobody walks through what she has built")
	factory.machines.erase(factory.world_to_cell(Vector3(half.x, 0, half.y)))
	print("test_travellers: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	for f in _failures:
		print("  - ", f)
	quit(0 if _failures.is_empty() else 1)
