extends SceneTree
## Headless test for the days that go a little differently: not in the first days, everybody in one place and on nobody's
## toes, a word about it once, a note on an empty counter, and never whoever the story is waiting for.
## Run: godot --headless --path . -s res://tests/test_odd_days.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok and not what in _failures:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var shops: Node = root.get_node("Shops")
	var state: Node = root.get_node("StoryState")
	var odd: GDScript = load("res://scripts/town/odd_days.gd")
	town.debug_clock_frozen = true
	for day in range(1, odd.FIRST):
		_check(odd.today(day).is_empty(), "the first days go as they should")
	state.set_flag("fountain_fixed")
	state.set_flag("town:amabel")
	var seen := {}
	for day in range(odd.FIRST, 121):
		var about: Array = odd.today(day)
		_check(about.size() <= odd.MANY[day % odd.MANY.size()], "not too much at once")
		for id: String in about:
			seen[id] = true
			for p: Array in odd.ALL[id].people:
				for h: float in [p[1] + 0.05, (p[1] + p[2]) / 2.0, p[2] - 0.05]:
					town.minutes = (day - 1) * 1440.0 + h * 60.0
					if root.get_node("Festival").is_open():
						continue
					var now: Array = town.scheduled(p[0])
					if now[0] != p[3]:
						_check(odd._wanted(id) or root.get_node("Festival").is_day(day) or now[0].begins_with("table:"), "%s: %s is at %s at %.1f" % [id, p[0], now[0], h])
						continue
					var at: Vector3 = town.place(now[0])[0]
					_check(town.whereabouts(p[0]) != "" and not town.whereabouts(p[0]).contains(":"), "%s: where that is, in words" % id)
					for other: String in town.NPCS:
						if other != p[0] and town.here(other) and not town.NPCS[other].get("caravan", false):
							_check(Vector3(town.place(town.scheduled(other)[0])[0]).distance_to(at) > 0.6, "%s: %s is where %s stands (%.1f)" % [id, other, p[0], h])
					for shop: String in shops.LIST:
						if shops.LIST[shop].keeper == p[0] and shops.minding(p[0]) != shop and p[1] >= 6.0 and p[2] <= 18.0:
							_check(odd.note(p[0]) != "", "%s: a note on the counter of the %s" % [id, shop])
					_check(odd.ALL[id].says.has(p[0]) and odd.ALL[id].says[p[0]].length() < 150, "%s: %s says why" % [id, p[0]])
					_check(town.route("plaza:0", p[3]).size() >= 1, "%s: a way there" % id)
	_check(seen.size() == odd.ALL.size(), "all of them come round (%d of %d)" % [seen.size(), odd.ALL.size()])
	var word := ""
	for day in range(odd.FIRST, 60):
		if "buttonholes" in odd.today(day) and not root.get_node("Festival").is_day(day):
			town.minutes = (day - 1) * 1440.0 + 21.0 * 60.0
			word = odd.says("odile")
			_check(word == odd.ALL.buttonholes.says.odile and odd.says("odile") == "", "she says it once")
			_check(shops.minding("odile") == "tailor", "and the shop is open late")
			break
	_check(word != "", "a late evening at the tailor's")
	print("test_odd_days: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	for f in _failures:
		print("  - ", f)
	quit(0 if _failures.is_empty() else 1)
