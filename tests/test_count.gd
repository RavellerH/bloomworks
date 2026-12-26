extends SceneTree
## Headless test for Counting Day: twice a year and never on a festival, everybody has a place and something to say,
## nobody walks through the table or stands on it, and nothing is ever taken from the witch.
## Run: godot --headless --path . -s res://tests/test_count.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	var C: Node = main.build.count
	var Count: GDScript = load("res://scripts/town/count_day.gd")
	var paths: GDScript = load("res://scripts/town/footpaths.gd")
	var story: Node = root.get_node("StoryState")
	var town: Node = root.get_node("Town")
	var factory: Node = root.get_node("Factory")
	var festival: Node = root.get_node("Festival")
	town.debug_clock_frozen = true

	var days := []
	for d in range(1, 81):
		if Count.which(d) != "":
			days.append(d)
			_check(not (d >= festival.FIRST and (d - festival.FIRST) % festival.EVERY == 0), "day %d isn't a festival too" % d)
	_check(days == [14, 20, 34, 40, 54, 60, 74, 80], "twice a year: %s" % [days])
	_check(Count.number(14) == 0 and Count.number(20) == 1 and Count.number(34) == 2, "they're numbered in turn")

	var places := {}
	for id: String in town.NPCS:
		_check(Count.SAYS.has(id) or id == "celandine" or not town.here(id), "%s has something to say" % id)
	for id: String in Count.SAYS:
		var at: Vector3 = Count.stand(id)[0]
		for other: String in places:
			_check(at.distance_to(places[other]) > 0.5, "%s isn't standing in %s" % [id, other])
		var off: Vector3 = at - (town.PLAZA + Count.AT)
		_check(absf(off.x) > 3.7 or absf(off.z) > 0.8, "%s isn't in the table" % id)
		places[id] = at

	town.minutes = 1440.0 * 13 + 11 * 60
	_check(town.day() == 14, "it's day 14")
	story.set_flag("chapter_1", false)
	_check(not Count.out(), "not before she has been let in on anything")
	story.set_flag("chapter_1")
	for n in 5:
		story.set_flag("count:seen:%d" % n, false)
		story.set_flag("count:gave:%d" % n, false)
	_check(Count.is_open(), "and then it's Counting Day")
	var t := 0.0
	while not paths.felt_out() and t < 20.0:
		await create_timer(0.5).timeout
		t += 0.5
	await create_timer(0.8).timeout
	_check(C._table != null and C._table.visible and C._bodies[0].collision_layer == 1, "the table's out, and solid")
	var from: Vector3 = town.PLAZA + Vector3(0, 0, 13)
	var walk: Array[Vector3] = paths.round_things(from, [Count.stand("isolde")[0]] as Array[Vector3])
	var was := from
	var through := false
	for stop in walk:
		for k in 21:
			var p: Vector3 = was.lerp(stop, k / 20.0) - C.position
			if absf(p.x) < 3.5 and absf(p.z) < 0.55:
				through = true
		was = stop
	_check(walk.size() > 1 and not through, "they go round it")

	factory.totals["moon_potion"] = 2
	C.use("give")
	C.use("give")
	_check(int(factory.totals.moon_potion) == 1, "one potion, once")
	var bag: Dictionary = factory.totals.duplicate()
	C.use("book")
	_check(main._scene.playing() and story.has_flag("count:seen:0"), "they count")
	await create_timer(0.3).timeout
	for npc in get_nodes_in_group("npc"):
		if Count.SAYS.has(npc.id) and String(town.scheduled(npc.id)[0]).begins_with("count:"):
			_check(npc.global_position.distance_to(Count.stand(npc.id)[0]) < 0.3, "%s is at the table, on the ground" % npc.id)
	main._scene._stop()
	await create_timer(1.5).timeout
	for npc in get_nodes_in_group("npc"):
		if String(town.scheduled(npc.id)[0]).begins_with("count:"):
			_check(not npc._posed and npc.global_position.y < town.PLAZA.y + 0.4, "%s has both feet on the square afterwards" % npc.id)
	C.use("book")
	_check(main._page_panel._shade.visible, "the ledger can be read")
	main._page_panel._shade.visible = false
	_check(factory.totals == bag, "nothing has been taken from her")
	for page: Array in Count.LEDGER:
		_check("%s" in page[1] and "For whoever is cold." in page[1], "the line's at the foot of the page")

	town.minutes = 1440.0 * 13 + 17 * 60
	await create_timer(0.8).timeout
	_check(not C._table.visible and C._bodies[0].collision_layer == 0 and not C._blocked, "it's taken in again")
	_check(not C._lamps[0].visible, "no lamps yet")
	town.minutes = 1440.0 * 17 + 20 * 60
	await create_timer(0.8).timeout
	_check(C._lamps[0].visible and C._glow[0].visible, "two lamps for the south road")
	town.minutes = 1440.0 * 19 + 11 * 60
	_check(Count.is_open() and Count.now() == 1 and Count.hint("book").begins_with("E  Count"), "and again at the end of the year")

	print("test_count: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
