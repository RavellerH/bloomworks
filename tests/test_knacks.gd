extends SceneTree
## Headless test for the keys that are shown when they would come in handy: every one of them has a key that does
## something, a moment, and a way of being known, and a game that has got far enough isn't told how to walk.
## Run: godot --headless --path . -s res://tests/test_knacks.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var state: Node = root.get_node("StoryState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 5:
		await process_frame
	var script: GDScript = load("res://scripts/ui/knacks.gd")
	var knacks: Node = main.get_node("Knacks")
	var names: Array = script.ALL.map(func(k: Array) -> String: return k[0])
	for k: Array in script.ALL:
		_check(k[3] == "" or InputMap.has_action(k[3]), "%s: a key that does something" % k[0])
		_check(not script.knows(k[0]), "%s: not known in a new game" % k[0])
		knacks._wants(k[0])
		knacks._did(k[0])
	for key: String in script.KEYS:
		_check(script.KEYS[key] in names, "%s is one of them" % key)
		_check(main._hud.HELP.any(func(e: Array) -> bool: return e[0] == key), "%s is in the list of keys" % key)
	main.build.tool = "cauldron"
	_check(knacks._wants("turn") and not knacks._wants("run"), "with a cauldron in her hand, how to turn it")
	knacks._show(script.ALL[1])
	_check(knacks.up == "turn" and knacks.showing(), "it shows")
	knacks.learn("turn")
	_check(knacks._done and script.knows("turn"), "and goes, once she has done it")
	_check(not script.knows("copy"), "the rest is still to come")
	state.set_flag("chapter_2")
	_check(script.knows("run") and not script.knows("copy"), "an old hand isn't told how to run")
	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
