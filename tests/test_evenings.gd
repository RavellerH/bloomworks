extends SceneTree
## Headless test for evenings out: each of the men has something new to say the second and the third
## time at every place, then they come round again; breakfast is once a day, at home, when married.
## Run: godot --headless --path . -s res://tests/test_evenings.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var hearts: Node = root.get_node("Hearts")
	var factory: Node = root.get_node("Factory")
	var evenings: GDScript = load("res://scripts/story/evenings.gd")
	town.debug_clock_frozen = true
	town.minutes = 10.0 * 60.0
	var all := {}
	for id: String in hearts.CANDIDATES:
		for place: String in hearts.DATES:
			var seen := []
			for i in 6:
				var n: int = evenings.which(id, place)
				seen.append(n)
				var words: Array = evenings.words(id, place, n)
				_check(words.size() == 2 and words.all(func(w: String) -> bool: return w != "" and w.length() < 170), "%s at %s, evening %d" % [id, place, n])
				var said: Array = evenings.answers(id, place, n)
				_check(said.size() == (2 if n == 2 else 0) and said.all(func(a: Array) -> bool: return a.size() == 2 and a[0].length() < 42), "%s at %s: answers" % [id, place])
				if i < 3:
					for w: String in words:
						_check(not all.has(w), "said once: " + w)
						all[w] = true
				evenings.went(id, place)
			_check(seen == [1, 2, 3, 1, 2, 3], "%s at %s: in turn %s" % [id, place, seen])
		_check(evenings.BREAKFAST[id].size() == 3 and evenings.BREAKFAST[id][0].size() == 2 and evenings.HOME[id].size() == 3, "%s at home" % id)

	town.warm("rowan", 200)
	for at in [2, 5, 8]:
		hearts.heard("rowan", at)
	factory.add_items("moon_ribbon", 1)
	factory.add_items("promise_lantern", 1)
	hearts.court("rowan")
	_check(hearts.go_out("rowan", "stars") == "stars" and hearts.go_out("rowan", "springs") == "", "she chooses the place, once a day")
	town.minutes += 1440.0
	_check(hearts.go_out("rowan", "nowhere") in hearts.DATES, "or leaves it to chance")
	_check(not evenings.breakfast("rowan"), "no breakfast before the wedding")
	_check(hearts.marry("rowan"), "married")
	town.minutes = 4.0 * 1440.0 + 5.5 * 60.0
	_check(evenings.breakfast("rowan"), "breakfast at home")
	evenings.had_breakfast("rowan")
	_check(not evenings.breakfast("rowan"), "once")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS, %d things said" % all.size() if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
