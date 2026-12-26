extends SceneTree
## Headless test for Weavers' Lane: Isolde asks once the Gate is a little warm, a stone goes in the gap, two houses
## go up for each stage, only while she's near, never on top of what she has built, and it's all there next time.
## Run: godot --headless --path . -s res://tests/test_lane.gd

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
	var lane: GDScript = load("res://scripts/town/weavers_lane.gd")
	var story: Node = root.get_node("StoryState")
	var warmth: Node = root.get_node("Warmth")
	var town: Node = root.get_node("Town")
	var factory: Node = root.get_node("Factory")
	var view: Node = main.build.lane
	town.debug_clock_frozen = true
	town.minutes = 1440.0 + 16.0 * 60.0
	for flag: String in ["lane:asked", "lane:told"]:
		story.set_flag(flag, false)
	for k in 4:
		story.set_flag("lane:mark:%d" % k, false)
	for n in 11:
		story.set_flag("lane:house:%d" % n, false)
		story.set_flag("lane:came:%d" % n, false)
	warmth.total = 0.0
	_check(not lane.wants_asking() and lane.due().is_empty(), "nothing, before the Gate is warm")
	_check(lane.STONES.size() == 14 and lane.HOMES.size() == lane.PLOTS.size(), "a stone for everybody, and a word at every door")
	warmth.total = 450.0
	_check(lane.wants_asking() and lane.due().is_empty(), "Isolde has been counting beds")
	story.set_flag("lane:asked")
	_check(view._wall != null and view._spare.size() == 4, "the low wall stands, and four stones lie in front of it")
	for n in 9:
		_check(lane.high(n * 4.0) >= Island.height(lane.at(n * 4.0).x, lane.at(n * 4.0).y), "the paving lies over the ground at %d m" % (n * 4))
	for cell: Vector2i in factory.source_nodes:
		var p: Vector3 = factory.cell_to_world(cell)
		_check(not lane.keeps(Vector2(p.x, p.z)), "nothing that's gathered is under the lane")
	var far := Vector3(0, 1, 40)
	main.player.set_physics_process(false)
	main.player.global_position = far
	view.use("take1")
	await create_timer(1.8).timeout
	_check(lane.mark() == 1 and lane.begun() and view._hers != null, "hers is in the gap")
	_check(lane.due() == [0, 1], "two houses for the first stage")
	_check(not view._spare[0].visible, "the other three are put away")
	await create_timer(7.0).timeout
	_check(lane.many() == 0, "they wait until she's there to see it")
	var cell: Vector2i = factory.world_to_cell(lane.plot(0).origin)
	_check(factory.place(factory.MACHINES.keys().filter(func(t: String) -> bool: return factory.MACHINES[t].category == "storage")[0], cell, 0), "she can still build on the hill")
	_check(view.taken(0) and not view.taken(1), "what she has built there is left alone")
	main.player.global_position = lane.paved(16.0) + Vector3.UP
	await create_timer(1.5).timeout
	_check(lane.stands(1) and not lane.stands(0), "and the next one goes up instead")
	factory.remove(cell)
	view._rest = 0.0
	await create_timer(1.5).timeout
	_check(lane.stands(0) and lane.many() == 2, "then the first one, once there's room")
	_check(view._folk[0].size() == 3 and view._folk[0][2].child, "the Thistledowns, and Nell")
	_check(not view._things.is_empty() and view._things.filter(func(t: Node) -> bool: return t.visible).size() > 0, "the lamps at the top")
	main.player.global_position = far
	await create_timer(1.2).timeout
	_check(story.has_flag("lane:came:0") and lane.wants_telling(), "and somebody's home")
	_check(lane.knock(0, 1) != lane.knock(0, 2), "they have more than one thing to say")
	town.minutes = 1440.0 + 23.0 * 60.0
	_check(lane.knock(0, 1) == lane.HOMES[0][1][2], "and another when it's late")
	warmth.total = 300000.0
	_check(lane.due().size() == 8, "all the rest, when the Gate is as warm as it gets")
	var saved: Dictionary = story.to_save()
	story.set_flag("lane:asked", false)
	_check(view._houses.is_empty() and view._wall == null, "an earlier save has only grass")
	story.from_save(saved)
	story.changed.emit()
	await create_timer(0.8).timeout
	_check(view._houses.size() == 2 and view._folk.size() == 2, "it's all there next time")
	warmth.total = 13000.0
	main.player.global_position = lane.paved(8.0) + Vector3.UP
	for n: int in [2, 3]:
		_check(not lane.due().has(lane.BATH), "no bath house before there are four houses")
		story.set_flag("lane:house:%d" % n)
	_check(lane.due().has(lane.BATH), "and then there's one to come")
	for n: int in lane.due():
		if n != lane.BATH:
			story.set_flag("lane:house:%d" % n)
	view._rest = 0.0
	await create_timer(1.6).timeout
	_check(lane.stands(lane.BATH) and view._folk[lane.BATH].size() == 3, "the bath house, and three with their feet in")
	var bath: Node3D = view._houses[lane.BATH]
	_check(bath.find_children("*", "StaticBody3D", true, false).any(func(b: Node) -> bool: return b.has_meta("seat")), "a seat for her")
	view.use("tub")
	await process_frame
	_check(main._rituals._use == "bath" and main.player.resting != "", "in she gets")
	await create_timer(0.5).timeout
	_check(main._rituals._use == "bath", "and there she stays")
	main._rituals.end()
	_check(main.player.resting == "" and main._rituals._at == -1, "and out again, all pink")
	print("test_lane: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
