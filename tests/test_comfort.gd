extends SceneTree
## Headless test for hugs and bad days: everybody has the words, only friends are hugged, one person at a
## time is sad and stays so all day, sitting with them helps, and they say so later.
## Run: godot --headless --path . -s res://tests/test_comfort.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var comfort: GDScript = load("res://scripts/town/comfort.gd")
	town.debug_clock_frozen = true
	for id: String in town.NPCS:
		_check(comfort.HUG.has(id) and comfort.HUG[id].size() == 2, "%s: two hugs" % id)
		_check(comfort.BAD.has(id) and comfort.BAD[id].size() == 4 and comfort.BAD[id][0].size() == 2, "%s: a bad day, all of it" % id)
		for words: String in comfort.HUG.get(id, []) + comfort.BAD[id][0] + comfort.BAD[id].slice(1):
			_check(words.length() < 240, "%s: fits the box (%d)" % [id, words.length()])

	town.minutes = 1440.0 * 5 + 600.0   # day 6
	_check(comfort.sad_today() == "", "nobody she doesn't know")
	town.friendship = {"pim": 4, "odile": 6, "tobin": 1}
	var who: String = comfort.sad_today()
	_check(who in ["pim", "odile"], "somebody she knows")
	town.friendship.wren = 5
	town.friendship[who] = 9
	_check(comfort.is_sad(who) or comfort.sad_today() != "", "somebody still")
	who = comfort.sad_today()
	_check(comfort.answers(who).size() == (3 if comfort.can_hug(who) else 2), "a hug if they're close")
	comfort.comforted(who)
	_check(comfort.sad_today() == who and not comfort.is_sad(who), "better for it")
	_check(comfort.after(who) == "", "nothing more that day")
	town.minutes += 1440.0
	_check(comfort.sad_today() == "", "not every day")
	_check(comfort.after(who) == comfort.BAD[who][3] and comfort.after(who) == "", "says so afterwards, once")
	town.minutes += 1440.0 * 3
	_check(comfort.sad_today() != "" and comfort.sad_today() != who, "somebody else the next time")
	_check(comfort.can_hug("odile") and not comfort.can_hug("tobin"), "friends can be hugged")
	var before: float = town.friendship.odile + town.warmth("odile")
	var first: String = comfort.hugged("odile")
	var warmed: float = town.friendship.odile + town.warmth("odile")
	_check(first != comfort.hugged("odile") and warmed > before and is_equal_approx(town.friendship.odile + town.warmth("odile"), warmed), "as many as she likes, and it counts once a day")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
