extends SceneTree
## Headless test for what the witch studied: she thinks of it as she builds, the town has noticed, an old
## save isn't told what it has long since done, and the smallest desk is where it was.
## Run: godot --headless --path . -s res://tests/test_calling.gd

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
	var story: Node = root.get_node("StoryState")
	var factory: Node = root.get_node("Factory")
	var town: Node = root.get_node("Town")
	main.playing = true
	main.player.controls_locked = false
	var calling: Node = main._calling
	factory.machines.clear()
	calling._look(true)
	_check(not story.has_flag("calling:first"), "nothing built, nothing thought")
	for i in 6:
		factory.machines[Vector2i(900 + i, 900)] = {"type": "chest"}
	calling._look()
	_check(story.has_flag("calling:first") and not story.has_flag("calling:goes"), "the first thing she builds")
	calling._look(true)
	_check(story.has_flag("calling:goes") and not story.has_flag("calling:many"), "and it goes on without her")
	_check(load("res://scripts/town/remarks.gd")._happened("calling"), "people have noticed")
	for id: String in load("res://scripts/town/remarks.gd").NEWS.calling:
		_check(town.NPCS.has(id), "%s is somebody" % id)
	story.set_flag("chapter_1")
	calling._process(10.0)
	_check(not story.has_flag("calling:tap"), "it takes her a while")
	calling._process(40.0)
	_check(story.has_flag("calling:tap") and not story.has_flag("calling:gave"), "to see what it has to do with her")
	for flag: String in ["calling:first", "calling:goes", "calling:tap"]:
		story.flags.erase(flag)
	calling.catch_up()
	_check(story.has_flag("calling:first") and story.has_flag("calling:tap") and not story.has_flag("calling:turned"), "an old save knows what it has done")
	var rooms: Node3D = load("res://scripts/world/school_rooms.gd").new()
	root.add_child(rooms)
	_check(rooms.get_children().any(func(n: Node) -> bool: return n.has_meta("cloud") and n.get_meta("cloud") == "desk"), "a desk in the corner")
	_check(main.build.cloud.hint("desk") != "" and "{" not in story.address(load("res://scripts/story/calling.gd").DESK[1]), "with a book in it")
	factory.machines.clear()
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
