extends SceneTree
## Headless test for the stall by the gate: shut until she lifts the sheet, filled by hand, emptied once an
## afternoon however the time went, the money and the goods both waiting for ever, and all of it saved.
## Run: godot --headless --path . -s res://tests/test_stall.gd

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
	var stall: Node = root.get_node("Stall")
	var factory: Node = root.get_node("Factory")
	var story: Node = root.get_node("StoryState")
	var shops: Node = root.get_node("Shops")
	var town: Node = root.get_node("Town")
	var folk: GDScript = load("res://scripts/world/school_folk.gd")
	town.debug_clock_frozen = true
	town.minutes = 1440.0 * 3 + 10 * 60
	stall.from_save({})
	story.set_flag("stall_open", false)
	factory.totals["moon_potion"] = 60
	factory.totals["wood"] = 5
	_check(stall.put("moon_potion", 5) == 0, "nothing goes on it under the sheet")
	town.minutes = 1440.0 * 3 + 16 * 60
	await process_frame
	stall.open_up()
	_check(stall.put("moon_potion", 30) == 30 and factory.totals.moon_potion == 30, "thirty of them out of the bag")
	_check(stall.shelf[0] == ["moon_potion", 24] and stall.shelf[1] == ["moon_potion", 6], "one tray, and a bit of the next")
	_check(stall.put("wood", 9) == 5, "no more than she has")
	_check(stall.worth() == 30 * int(shops.WORTH.moon_potion) + 5, "worth what the shops say")
	stall.take_back(2)
	_check(int(factory.totals.wood) == 5 and stall.shelf[2].is_empty(), "and back in the bag")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(stall.to_save()))
	stall.from_save({})
	_check(stall.on_it() == 0, "a new one is empty")
	stall.from_save(kept)
	_check(stall.on_it() == 30 and stall.shelf[0][1] is int, "the trays are saved")
	await process_frame
	_check(stall.on_it() == 30 and stall.box == 0, "nobody has been yet")
	town.minutes = 1440.0 * 3 + 17 * 60 + 1
	await process_frame
	await process_frame
	var fetched: int = 30 * int(shops.WORTH.moon_potion)
	_check(stall.on_it() == 0 and stall.box == fetched and stall.slip != "" and story.has_flag("stall_sold"), "he has been, and paid")
	stall.put("wood", 5)
	await process_frame
	_check(stall.on_it() == 5, "only once an afternoon")
	town.minutes = 1440.0 * 6 + 8 * 60
	await process_frame
	await process_frame
	_check(stall.on_it() == 0 and stall.box == fetched + 5, "he comes while she sleeps, too, and the money waits")
	var slip: String = stall.slip
	town.minutes = 1440.0 * 9 + 8 * 60
	await process_frame
	_check(stall.box == fetched + 5 and stall.slip == slip, "an empty stall costs nothing and says nothing")
	var had: int = shops.coins
	_check(stall.empty_box() == fetched + 5 and shops.coins == had + fetched + 5 and stall.box == 0, "into the purse")
	stall.from_save({})
	_check(stall.on_it() == 0 and stall.box == 0 and stall._day == stall._calls(), "an old save starts with an empty one")
	for item: String in shops.WORTH:
		_check(factory.ITEMS.has(item), "%s can be carried" % item)
	# somebody has built there already
	_check(stall.spot == stall.SPOTS[0], "its own place")
	var cell: Vector2i = factory.at_point(stall.SPOTS[0])
	factory.place("ribbon", cell, 0)
	stall.from_save({})
	_check(factory.machines.has(cell) and stall.spot == stall.SPOTS[1], "it makes room for what she has built")
	factory.remove(cell)
	stall.from_save({})
	# Mr Pell
	story.set_flag("guide_done")
	town.minutes = 1440.0 * 9 + 17 * 60
	main.build.settlers._come_and_go()
	var pell: Node3D = main.build.settlers._here.pell
	_check(pell.position.distance_to(stall.beside()) < 0.1 and pell.visible or DisplayServer.get_name() == "headless" and pell.position.distance_to(stall.beside()) < 0.1, "he's beside it at five")
	_check(main.build.settlers.now("pell")[3] == "ual/Idle", "standing about")
	town.minutes = 1440.0 * 9 + 21 * 60
	_check(main.build.settlers.now("pell")[3] == "", "and indoors by nine")
	for flag: String in ["stall_open", "stall_sold", "chapter_2", "chapter_3", "chapter_4", "chapter_5", "chapter_6", "chapter_8"]:
		story.set_flag(flag, false)
	var told := 0
	for i in 20:
		folk._said.erase("pell")
		var words: Dictionary = folk.words("pell")
		if words.has("talk"):
			folk.told("pell", words.talk)
			told += 1
	_check(told == 1, "only the first before she has opened it, not %d" % told)
	for flag: String in ["stall_open", "stall_sold", "chapter_2", "chapter_3", "chapter_4", "chapter_5", "chapter_6", "chapter_8"]:
		story.set_flag(flag)
	for i in 20:
		folk._said.erase("pell")
		var words: Dictionary = folk.words("pell")
		if words.has("talk"):
			folk.told("pell", words.talk)
			told += 1
	_check(told == folk._book("pell").size(), "and all of it in the end")
	_check(ResourceLoader.exists("res://assets/ui/faces/pell.png"), "he has a face")
	print("test_stall: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
