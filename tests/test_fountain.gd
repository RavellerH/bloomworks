extends SceneTree
## Headless test for the fountain: what is heard, by whom, both ways of warming the stone, the walk back with
## the water, and what stays different on the plaza afterwards.
## Run: godot --headless --path . -s res://tests/test_fountain.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var chapter: Node = root.get_node("Chapter")
	var f: Node = root.get_node("Factory")
	var player: Node = main.player
	var fount: Node = main.build.fountain
	town.debug_clock_frozen = true
	town.minutes = 1440.0 + 19.5 * 60.0
	main.playing = true
	player.controls_locked = false
	for flag in ["guide_done", "first_potion_brewed"]:
		story.set_flag(flag)
	_check(town.scheduled("pim")[0] == "plaza:0", "nobody sits by a dry fountain")
	fount.use("basin")
	_check(fount.stage() == 0, "not before anybody has asked")
	fount.spark(fount._stone.global_position)
	_check(fount._warm == 0, "and the stone sleeps on")
	story.set_flag("pim_delivery_done")
	_check(chapter.target().distance_to(town.door("guild")[0]) < 0.1, "the board is shown first")
	fount.use("basin")
	_check(quests.is_active("vesper_fountain") and fount.stage() == 1, "listening takes it on")
	_check(chapter.goal() == quests.clue("vesper_fountain") and chapter.target() == fount.LIDS[0], "east, by the lids")
	_check(not fount.has_reason("fennick"), "strangers say hello first")
	town.spoke("fennick")
	_check(fount.has_reason("fennick") and fount.reason("fennick").size() == 2 and not fount.has_reason("fennick"), "a reason is given once")
	for id: String in fount.REASONS:
		_check(town.NPCS.has(id), "%s lives here" % id)
	fount.use("lid:0")
	_check(chapter.target() == fount.LIDS[1], "the next lid")
	fount.use("lid:2")
	_check(fount.stage() == 2 and chapter.target() == fount.GATE, "the last one is enough")
	fount.use("gate")
	_check(fount.stage() == 3 and fount.hint("gate").contains("hands"), "a stone, and a label")
	# By hand, then again out of a cauldron.
	var kept: Dictionary = story.to_save()
	fount.spark(fount._stone.global_position + Vector3(9, 0, 0))
	_check(fount._warm == 0, "a miss is a miss")
	for i in 3:
		fount.spark(fount._stone.global_position)
	_check(fount.stage() == 4 and fount._run.visible, "three sparks")
	story.from_save(kept)
	_check(fount.stage() == 3 and not fount._run.visible and fount._warm == 0, "asleep again, in an older save")
	for i in 3:
		fount.use("gate")
	_check(fount.stage() == 4, "E alone will do it")
	story.from_save(kept)
	f.totals["moon_potion"] = 2
	fount.use("gate")
	_check(fount.stage() == 4 and int(f.totals.get("moon_potion", 0)) == 0, "or two potions")
	_check(chapter.target() == town.PLAZA, "and home with it")
	# It keeps a little ahead of her, and comes in when she does.
	var last := -1.0
	for i in 12:
		var d: float = fount.along(fount.point(i * 5.0))
		_check(d > last and absf(d - i * 5.0) < 0.01, "the way is measured both ways")
		last = d
	await create_timer(0.4).timeout
	_check(not story.has_flag("fountain_fixed"), "not while she's away")
	player.controls_locked = false
	player.global_position = town.PLAZA + Vector3(11, 0.2, 1)
	await create_timer(0.8).timeout
	_check(main._scene.playing() and story.has_flag("fountain_fixed") and quests.is_completed("vesper_fountain"), "it comes home")
	_check(not main._town_view._fountain._awake, "but isn't seen to before its picture")
	main._scene._skip()
	await create_timer(0.2).timeout
	_check(main._town_view._fountain._surface.visible, "the water is in")
	await create_timer(1.6).timeout
	_check(main.get_node("TalkCamera").active(), "Vesper had a line ready")
	# For ever after.
	_check(chapter.current().done == "met_mayor", "the mayor heard it")
	_check(town.scheduled("pim") == ["bench:0", "sit"], "people sit down of an evening")
	town.minutes = 1440.0 + 16.0 * 60.0
	_check(town.scheduled("marlow")[0] == "stall:water" and fount._cart.visible, "Marlow has moved the barrow")
	_check(root.get_node("Shops").minding("marlow") == "stall", "and still sells")
	_check(fount._basin.collision_layer == 0, "nothing left to listen to")
	for id: String in town.BY_WATER:
		_check(town.NPCS.has(id) and town.BY_WATER[id][2] < 4, "%s has a bench" % id)
	for bench in 4:
		var hours := {}
		for id: String in town.BY_WATER:
			if town.BY_WATER[id][2] == bench:
				for h in range(town.BY_WATER[id][0], town.BY_WATER[id][1]):
					_check(not hours.has(h), "one at a time on bench %d at %d" % [bench, h])
					hours[h] = true
	for one in _failures:
		printerr("FAIL: ", one)
	print("PASS test_fountain" if _failures.is_empty() else "FAILED test_fountain")
	quit(0 if _failures.is_empty() else 1)
