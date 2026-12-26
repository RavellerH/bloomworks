extends SceneTree
## Headless test for the Town Book: what may be put in and when, what it costs, rank, the morning's share, how a
## place looks and how it used to look, and that a saved game remembers all of it.
## Run: godot --headless --path . -s res://tests/test_township.gd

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
	main.player.controls_locked = false
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var shops: Node = root.get_node("Shops")
	var factory: Node = root.get_node("Factory")
	var ship: Node = root.get_node("Township")
	town.debug_clock_frozen = true
	var growth: Node = main.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("_book_stand"))[0]

	for id: String in ship.WORKS:
		var work: Dictionary = ship.WORKS[id]
		_check(work.levels.size() == ship.TOP and town.NPCS.has(work.who) and factory.ITEMS.has(work.gift[0]), "%s is written up" % id)
		for step: Array in work.levels:
			_check(step.size() == 4 and step[1].length() < 190 and step[3].size() in [2, 3], "%s: %s" % [id, step[0]])
			for item: String in step[3]:
				_check(factory.ITEMS.has(item), "%s wants a real thing: %s" % [id, item])
	var most := 0
	for id: String in ship.WORKS:
		for f: int in ship.FAME:
			most += f
	_check(most >= ship.RANKS[-1][1] + 10, "there's more than enough to be had: %d" % most)

	shops.coins = 1000
	_check(not ship.invest("bakery"), "not before the lighthouse is lit")
	story.set_flag("chapter_4")
	await create_timer(0.4).timeout
	_check(growth._stand.visible, "the book's on its stand")
	_check(not ship.invest("bakery") and shops.coins == 1000, "it wants a few more things")
	for item: String in factory.ITEMS:
		factory.totals[item] = 500
	_check(ship.invest("bakery") and shops.coins == 940 and factory.totals.plank == 488, "paid for")
	_check(story.has_flag("town:first") and ship.fame() == 1 and ship.rank() == 1, "a start")
	_check(main._scene.playing(), "and there's something to see")
	main._scene._skip()
	_check(growth._drawn.bakery[0] == 1 and growth._drawn.bakery[1].has_node("Dress"), "honeysuckle")
	_check(ship.refusal("bakery").begins_with("When"), "the clock can wait")
	_check(ship.room("bakery") > 0 and shops.fresh_left("bakery", "honey") == shops.FRESH + ship.room("bakery"), "she's glad of more")
	ship.as_it_was("bakery", true)
	_check(ship.shows("bakery") == 0 and ship.at("bakery") == 1 and not growth._drawn.bakery[1].has_node("Dress"), "as it used to be")
	ship.as_it_was("bakery", false)
	_check(growth._drawn.bakery[0] == 1, "and back")

	shops.coins = 100000
	for item: String in factory.ITEMS:
		factory.totals[item] = 100000
	for far in 3:
		for id: String in ship.WORKS:
			if ship.at(id) == far:
				_check(ship.invest(id), "%s, level %d: %s" % [id, far + 1, ship.refusal(id)])
				while main._scene.playing():
					main._scene._skip()
	_check(ship.WORKS.keys().all(func(id: String) -> bool: return ship.at(id) == 3 and ship.next(id).is_empty()), "all of it")
	_check(ship.rank() == 4 and story.has_flag("town:rank2") and story.has_flag("town:rank4"), "a city, but for one night's work")
	ship.crown()
	_check(ship.rank() == 5 and ship.toward().is_empty(), "two skies")
	_check(root.get_node("Quests").QUESTS.vesper_book.after == "town:rank2", "Vesper hears about it")

	town.minutes = town.day() * 1440.0 + 7.0 * 60.0
	await create_timer(0.2).timeout
	var coins: int = shops.coins
	town.minutes += 1440.0
	await create_timer(0.2).timeout
	_check(shops.coins == coins + ship.share() and ship.gifts().size() >= 10, "the morning's share")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(ship.to_save()))
	ship.from_save({})
	_check(ship.rank() == 1 and ship.share() == 0 and growth._drawn.inn[0] == 0, "another town")
	ship.from_save(kept)
	_check(ship.rank() == 5 and ship.at("inn") == 3 and growth._drawn.inn[0] == 3, "and this one again")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
