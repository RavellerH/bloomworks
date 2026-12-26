extends SceneTree
## Headless test for the seals in the journal: kept once, on the day, by themselves; an old save gets its own without
## any fuss; what would give a story away isn't shown before; and every page of the book can be turned to.
## Run: godot --headless --path . -s res://tests/test_moments.gd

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
	var kit: GDScript = load("res://scripts/ui/ui_kit.gd")
	var made: GDScript = load("res://scripts/story/moments.gd")
	var story: Node = root.get_node("StoryState")
	var town: Node = root.get_node("Town")
	var moments: Node = main.get_node("Moments")
	var book: Node = main.get_node("Journal")
	var names := {}
	for id: String in made.ALL:
		var about: Array = made.ALL[id]
		_check(about.size() == 5 and about[0] < made.GROUPS.size() and about[3] != "", "%s is whole" % id)
		_check(kit._icon(about[2]) != null, "%s has a picture (%s)" % [id, about[2]])
		_check(not names.has(about[1]), "%s has a name of its own" % id)
		names[about[1]] = true
		made.happened(id)
	town.debug_clock_frozen = true
	town.minutes = 1440.0 * 4 + 600
	story.set_flag("knows_swim", false)
	story.set_flag("gate_open", false)
	story.set_flag("been_home")
	story.moments = {}
	story.moments_loaded = true
	moments.look()
	_check(made.day_of("home") == 0 and moments.fresh.is_empty() and moments._waiting.is_empty(), "what an old save has done is simply there")
	_check(not made.has("swim"), "and what it hasn't isn't")
	story.set_flag("knows_swim")
	moments.look()
	_check(made.day_of("swim") == town.day() and "swim" in moments.fresh, "kept, on the day")
	story.set_flag("knows_swim", false)
	moments.look()
	_check(made.has("swim"), "and never taken out again")
	root.get_node("Factory").hand_made.emit({"plank": 1})
	_check(made.has("by_hand"), "made by hand")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	var day: int = made.day_of("swim")
	story.from_save({})
	_check(story.moments.is_empty(), "a new book is empty")
	story.from_save(kept)
	_check(made.day_of("swim") == day and story.moments.swim is int, "they're saved")
	moments.look()
	main.build.menu_open = false
	main.player.controls_locked = false
	for tab in book.TABS.size():
		book.open(tab)
		_check(book._open and book._panel.visible and book._left.get_child_count() > 0, "it opens at %s" % book.TABS[tab][0])
		book.turn_to((tab + 3) % book.TABS.size())
		_check(book._tab == (tab + 3) % book.TABS.size() and book._left.modulate.a == 1.0, "and turns")
		book.close()
		_check(not book._panel.visible and not main.player.controls_locked, "and shuts")
	book.open(6)
	var words := ""
	for l: Label in book._panel.find_children("*", "Label", true, false):
		words += l.text + "\n"
	_check(not made.ALL.gate[1] in words and not made.ALL.gate[3] in words, "nothing is given away")
	book._moment = "swim"
	book.turn_to(6)
	words = ""
	for l: Label in book._right.find_children("*", "Label", true, false):
		words += l.text + "\n"
	_check(made.ALL.swim[3] in words and "Day %d" % day in words, "and what has happened can be read")
	var before: int = made.percent()
	for id: String in root.get_node("Finds").spots():
		root.get_node("Finds").taken[id] = true
	_check(before < 50 and made.percent() > before and made.percent() < 100, "how much of it: %d and then %d" % [before, made.percent()])
	for id: String in root.get_node("Secrets").ALL:
		root.get_node("Secrets").taken[id] = true
	for id: String in made.ALL:
		if not id in ["ribbon", "wedding"]:
			story.moments[id] = 1
	_check(made.percent() == 100, "a hundred, and nobody need marry for it")
	for id in ["all", "old:duck", "old:clasp"]:
		book._look_at(id)
		_check(book._right.get_child_count() > 2, "%s can be read" % id)
	book.close()
	print("test_moments: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
