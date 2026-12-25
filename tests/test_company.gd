extends SceneTree
## Headless test for the townsfolk's own conversations: everybody in one is free to be there, nobody is
## in two at once, each place is open ground with nobody else on it, and there is something to say.
## Run: godot --headless --path . -s res://tests/test_company.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var shops: Node = root.get_node("Shops")
	var company: GDScript = load("res://scripts/town/company.gd")
	town.debug_clock_frozen = true
	for n in range(1, 9):
		story.set_flag("chapter_%d" % n)
	story.set_flag("sup:home")
	var keys := {}
	var played := {}
	for m: Dictionary in company.MEETINGS:
		var name := "%s and %s" % m.who
		_check(m.who.all(func(id: String) -> bool: return town.NPCS.has(id)) and m.hours[0] < m.hours[1] and m.talks.size() >= 2, "%s: real people, real hours" % name)
		for i in m.talks.size():
			var key: String = company._key(m, i)
			_check(not keys.has(key), "%s: once" % key)
			keys[key] = true
			var talk: Dictionary = m.talks[i]
			_check(talk.say.size() >= 4 and talk.say.all(func(s: Array) -> bool: return s[0] in [0, 1] and s[1].length() <= 125), "%s: short lines" % key)
			_check(talk.ask[0] in [0, 1] and talk.answers.size() == 2 and talk.answers.all(func(a: Array) -> bool: return a.size() == 3 and a[0].length() < 48), "%s: a question with answers" % key)

	# Six rounds of days, every quarter of an hour.
	for day in range(1, 31):
		for quarter in range(24, 92):
			town.minutes = (day - 1) * 1440.0 + quarter * 15.0
			var on: Array = company.MEETINGS.filter(func(m: Dictionary) -> bool: return company.on(m))
			var here := {}
			for m: Dictionary in on:
				if root.get_node("Festival").is_open():
					continue
				played[company._key(m, 0)] = true
				var at: Array = m.who.map(func(id: String) -> Vector3: return town.place(town.scheduled(id)[0])[0])
				_check(at[0].distance_to(at[1]) < company.TOGETHER and at[0].distance_to(at[1]) > 1.2, "%s and %s stand together (%.1f m)" % [m.who[0], m.who[1], at[0].distance_to(at[1])])
				for i in 2:
					_check(not here.has(m.who[i]), "%s is in one place" % m.who[i])
					here[m.who[i]] = true
					_check(absf(Island.height(at[i].x, at[i].z) - at[i].y) < 0.6, "%s stands on the ground" % m.who[i])
					_check(m.at[i] == "" or shops.minding(m.who[i]) == "", "%s isn't wanted in the shop" % m.who[i])
					if m.at[i] != "":
						var own: Array = town._timetable(m.who[i])
						_check(not shops.LIST.keys().any(func(shop: String) -> bool: return shops.LIST[shop].keeper == m.who[i] and own[0] in ["counter:" + shop, "front:" + shop]), "%s leaves no shop for it" % m.who[i])
					for other: String in town.NPCS:
						if not other in m.who and (not town.NPCS[other].get("caravan", false) or root.get_node("Caravan").here()):
							_check(Vector3(town.place(town.scheduled(other)[0])[0]).distance_to(at[i]) > 0.9, "%s stands on %s's toes" % [other, m.who[i]])
	_check(played.size() == company.MEETINGS.size(), "all of them meet within a month (%d of %d)" % [played.size(), company.MEETINGS.size()])
	town.minutes = 1440.0 * 2 + 18.5 * 60.0   # day 3
	_check(town.place_name("meet:plaza.2:0") == "by the fountain", "in words")
	_check(town.route("counter:hats", "meet:plaza.2:1").size() >= 4, "there is a way there")

	company.asking = {"who": ["pim", "odile"]}
	var before: float = town.warmth("pim") + town.friendship.get("pim", 0)
	company.answered()
	_check(town.warmth("pim") + town.friendship.get("pim", 0) > before and company.asking.is_empty(), "both like her the better for it")

	var said := {}
	for f in _failures:
		if not said.has(f):
			printerr("FAIL: ", f)
		said[f] = true
	print("PASS, %d conversations" % keys.size() if _failures.is_empty() else "FAILED %d" % said.size())
	quit(1 if _failures else 0)
