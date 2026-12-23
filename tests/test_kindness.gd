extends SceneTree
## Headless test for what friends do for the witch: everybody has the words for it, they notice a change
## of clothes, ask how she is and remember it, and give things now and then but not all at once.
## Run: godot --headless --path . -s res://tests/test_kindness.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var factory: Node = root.get_node("Factory")
	var kind: GDScript = load("res://scripts/town/kindness.gd")
	town.debug_clock_frozen = true
	town.minutes = 10.0 * 60.0
	for id: String in town.NPCS:
		_check(kind.FRIENDS.has(id), "%s has something to say" % id)
		var friend: Dictionary = kind.FRIENDS.get(id, {})
		if friend.is_empty():
			continue
		_check(factory.ITEMS.has(friend.gives[0]) and friend.gives.size() == 4, "%s gives something real" % id)
		_check(friend.ask.size() == 2 + kind.MOODS.size() and friend.dress != "", "%s: question, answers and after" % id)

	var plain := {"top": ["a"]}
	var fine := {"top": ["b"]}
	_check(kind.next("pim", plain).is_empty(), "a stranger keeps it to themselves")
	town.friendship = {"pim": 3, "odile": 3, "garrick": 5, "barnaby": 5, "isolde": 5}
	_check(kind.next("pim", fine).say == kind.FRIENDS.pim.dress, "notices something new")
	var asked: Dictionary = kind.next("pim", fine)
	_check(asked.has("asks") and asked.say == kind.FRIENDS.pim.ask[0], "asks how she is")
	_check(kind.next("odile", fine).is_empty(), "one person asks in a day")
	kind.told("pim", 1)
	_check(kind.next("pim", fine).is_empty(), "and leaves it there")
	_check(kind.next("garrick", fine).gives == {"starmetal_ingot": 1} and int(factory.totals.starmetal_ingot) == 1, "a good friend has put something by")
	_check(kind.next("garrick", fine).is_empty(), "once")
	_check(kind.next("barnaby", fine).has("gives") and not kind.next("isolde", fine).has("gives"), "two people in a day")

	var saved: Dictionary = JSON.parse_string(JSON.stringify(town.to_save()))
	town.from_save({})
	_check(kind.to_save().gave.is_empty(), "a new game knows nothing of it")
	town.from_save(saved)
	town.minutes += 1440.0
	_check(kind.next("pim", fine).say == kind.FRIENDS.pim.ask[4], "remembers that she was tired")
	_check(not kind.next("garrick", fine).has("gives"), "not every day")
	town.minutes += 3 * 1440.0
	_check(kind.next("garrick", fine).has("gives"), "but again after a while")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
