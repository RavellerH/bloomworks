extends SceneTree
## Headless test for Everybody's Coat: nothing of it before its time, the excuses, Odile's word, the morning it is given
## from end to end, and that it is hers afterwards and still is in the save.
## Run: godot --headless --path . -s res://tests/test_coat.gd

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
	var player: Node = main.player
	player.controls_locked = false
	var story: Node = root.get_node("StoryState")
	var shops: Node = root.get_node("Shops")
	var town: Node = root.get_node("Town")
	var day: GDScript = load("res://scripts/story/coat_day.gd")
	var onward: GDScript = load("res://scripts/story/onward.gd")
	var coat: Node = main.build.coat
	town.debug_clock_frozen = true
	town.minutes = 1440.0 * 9 + 12.0 * 60.0
	await create_timer(0.8).timeout
	_check(story.coat_day == -1 and day.word("odile") == "" and not shops.has(day.WARE), "nobody has begun")
	coat.use()
	_check(not story.has_flag("coat:given"), "it can't be had by asking")
	story.set_flag("chapter_7")
	await create_timer(0.8).timeout
	_check(story.coat_day == town.day(), "they begin on it")
	_check(day.word("zahra") == "" and day.word("odile") == "", "not on the same day")
	town.minutes += 1440.0
	for who: String in day.HIDING:
		_check(day.word(who) == "hide" and day.lines(who).size() > 1, "%s makes excuses" % who)
		_check(day.heard(who).length() > 20 and day.word(who) == "", "%s only once" % who)
	_check(day.word("odile") == "", "Odile isn't done")
	town.minutes += 1440.0 * 2
	_check(day.word("odile") == "come", "now she is")
	_check(onward.ready().any(func(s: Dictionary) -> bool: return s.id == "coat"), "and it's in the journal")
	_check(not coat._stand.visible, "it isn't out yet")
	_check(day.heard("odile") == day.ASKED and day.word("odile") == "", "she asks once")
	_check(not onward.ready().any(func(s: Dictionary) -> bool: return s.id == "coat"), "and then it's out of the journal")
	await create_timer(0.8).timeout
	_check(coat._stand.visible and coat._ear.collision_layer == 2, "there it hangs")
	town.minutes += 11.0 * 60.0
	_check(not coat.hint().begins_with("E"), "not at night")
	coat.use()
	_check(not story.has_flag("coat:given"), "really not")
	town.minutes -= 11.0 * 60.0
	_check(coat.hint().begins_with("E  "), "by day")
	coat.use()
	_check(main._scene.playing() and shops.has(day.WARE), "it's hers from the first moment")
	for i in 200:
		await create_timer(0.1).timeout
		if main._scene.playing():
			main._scene._skip()
		elif not coat._busy:
			break
	_check(not coat._busy and not main._scene.playing(), "the scene ends")
	_check(player.wardrobe.look.top[0] == "every" and not coat._stand.visible, "she has it on, and the stand is put away")
	for npc: Node in get_nodes_in_group("npc"):
		if day.FOLK.has(npc.id):
			_check(not npc.speaking, "%s goes on with the day" % npc.id)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	var when: int = story.coat_day
	story.coat_day = -1
	story.from_save(kept)
	_check(story.coat_day == when and story.has_flag("coat:given"), "the save remembers")
	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
