extends SceneTree
## Headless test for her first day: the house that stands on her plot, the order of the day, and older saves.
## Run: godot --headless --path . -s res://tests/test_welcome.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var structures: Node = root.get_node("Structures")
	var decor: Node = root.get_node("Decor")
	var story: Node = root.get_node("StoryState")
	var town: Node = root.get_node("Town")
	var welcome: Script = load("res://scripts/story/welcome.gd")
	var plot: Script = load("res://scripts/world/home_plot.gd")
	var site: Array = load("res://scripts/world/island.gd").PEAK_SITES.home
	_check(fmod(float(site[2]), structures.STOREY) == 0.0, "a floor lies level with her plot")
	for p: Array in welcome.PIECES:
		_check(structures.can_place(p[1], p[0]), "%s can stand at %s" % [p[1], p[0]])
	welcome.raise_house()
	_check(structures.pieces.size() == welcome.PIECES.size() and decor.items.size() == welcome.THINGS.size(), "the house stands, with everything in it")
	for t: Array in welcome.THINGS:
		_check(decor.ITEMS.has(t[0]) and plot.has(Vector2(t[1].x, t[1].z), -1.0), "%s is on her ground" % t[0])
	for t: String in ["bed", "wardrobe", "vanity"]:
		_check(decor.items.values().any(func(it: Dictionary) -> bool: return it.type == t and welcome.indoors(it.pos)), "a %s indoors" % t)
	_check(not welcome.indoors(welcome.gate()) and plot.has(Vector2(welcome.gate(-2.6).x, welcome.gate(-2.6).z)), "Pim waits inside the gate, not in the house")
	for leaf: Array in load("res://scripts/story/prologue.gd").LEAVES:
		_check(ResourceLoader.exists("res://assets/story/%s.webp" % leaf[0]) and leaf[4] != "", "the leaf “%s” is in the book" % leaf[0])
	var day: Node = welcome.new()
	_check(day.step() == "", "an older game has no first day")
	story.set_flag("welcome")
	for s: String in welcome.STEPS:
		_check(day.step() == s, "then %s" % s)
		_check(day.words() != "" and day.title().contains("of 4"), "words for %s" % s)
		story.set_flag("welcome_" + s)
	_check(day.step() == "", "and the day is done")
	story.set_flag("welcome_town", false)
	_check(day._next_door() == "odile" and day._met() == 0, "Odile first")
	town.talk("odile", "")
	town.talk("pim", "")
	town.talk("tobin", "")
	_check(day._met() == 2 and day._next_door() == "barnaby", "anybody counts, except Pim, who came to her")
	town.minutes = 23.5 * 60.0
	_check(day.words() == welcome.WORDS.asleep, "nobody is sent to a sleeping town")
	story.set_flag("guide_done")
	_check(day.step() == "", "the tips can be put away")
	var old := {"items": {"1": {"pos": [-47.0, 3.4, 81.0]}, "2": {"pos": [-47.0, 6.03, 81.0]}, "3": {"pos": [0.0, 3.4, 0.0]}}}
	plot.settle(old)
	_check(is_equal_approx(old.items["1"].pos[1], 3.0) and old.items["2"].pos[1] == 6.03 and old.items["3"].pos[1] == 3.4, "what stood on the plot comes down with it")
	day.free()
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
