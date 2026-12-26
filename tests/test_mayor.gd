extends SceneTree
## Headless test for the mayor's room: Isolde asks her in, sleeps and sits there, the letters come one after
## another, whatever is chosen stands in the town and stays, and every answer has something that came of it.
## Run: godot --headless --path . -s res://tests/test_mayor.gd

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
	var desk: GDScript = load("res://scripts/town/mayor_desk.gd")
	var story: Node = root.get_node("StoryState")
	var town: Node = root.get_node("Town")
	var decor: Node = root.get_node("Decor")
	town.debug_clock_frozen = true
	for one: Dictionary in desk.MATTERS:
		_check(one.choices.size() == 3 and one.choices.all(func(c: Array) -> bool: return c[0] != "" and c[1] != ""), one.id + " has three answers and what came of them")
		for k in 3:
			story.set_flag("matter:%s:%d" % [one.id, k], false)
	for flag: String in ["chapter_1", "chapter_6", "desk_invited", "met_mayor"]:
		story.set_flag(flag, false)
	_check(desk.invited() and not desk.hint().begins_with("E"), "nobody has asked her in yet")
	story.set_flag("chapter_1")
	story.set_flag("met_mayor")
	_check(not desk.invited() and desk.hint().begins_with("E"), "Isolde would like to")
	story.set_flag("desk_invited")
	_check(desk.next().id == "overlook", "the first letter")
	var view: Node = root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == desk)[0]
	desk.choose("overlook", 0)
	desk.choose("overlook", 1)
	_check(desk.chosen("overlook") == 0 and view._made.overlook[1].size() == 1, "a swing stands on the overlook, and it's only asked once")
	_check(desk.next().id == "lamps", "then the next")
	desk.choose("lamps", 1)
	var street: Array = get_nodes_in_group("decor_light").filter(func(l: Node) -> bool: return l.has_meta("street"))
	_check(not street.is_empty() and street.all(func(l: Node) -> bool: return l.light_color.is_equal_approx(desk.GLASS[1])), "the lamps are rose")
	desk.choose("lane", 2)
	_check(desk.lane() == "Goodnight Lane" and view._made.lane[1].size() == 1, "the lane has a name, and a sign")
	desk.choose("gate", 1)
	_check(view._made.gate[1].size() == 4, "sunflowers by the gate")
	_check(desk.next().is_empty(), "that's all, till later")
	story.set_flag("chapter_6")
	_check(desk.next().id == "house", "and one more")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	story.from_save({})
	_check(desk.lane() == "", "a new game has none of it")
	story.changed.emit()
	_check(view._made.gate[1].is_empty(), "nor the flowers")
	story.from_save(kept)
	story.changed.emit()
	_check(desk.lane() == "Goodnight Lane" and view._made.gate[1].size() == 4, "a saved one has")
	for type: String in desk.PLOTS + ["moon_swing", "bench"]:
		_check(decor.ITEMS.has(type), type + " is a thing")
	var panel: Node = main.get_node("MayorPanel")
	panel.open()
	_check(panel.on() and panel._letter.get_child_count() > 5, "the letter is on the desk")
	panel.close()
	_check(not main.player.controls_locked, "and she can go again")
	# her day there
	town.minutes = 1440.0 + 20.5 * 60
	_check(town.scheduled("isolde")[0] == "counter:tower_e", "she's at her desk of an evening")
	var at: Vector3 = town.place("counter:tower_e")[0]
	_check(load("res://scripts/town/night.gd").house_of(at + Vector3.UP) == "tower_e", "in her own room")
	var bed: Array = load("res://scripts/town/night.gd").bed("isolde")
	_check(bed.size() == 4 and load("res://scripts/town/night.gd").house_of(bed[0] + Vector3.UP * 0.5) == "tower_e", "her bed is there")
	print("test_mayor: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
