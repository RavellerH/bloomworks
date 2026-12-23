extends SceneTree
## Headless test for the townsfolk's own stories: every word is there, meetings are asked for and kept,
## answers are remembered, and the blue notebook is read in order.
## Run: godot --headless --path . -s res://tests/test_stories.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var stories: Node = root.get_node("Stories")
	var story: Node = root.get_node("StoryState")
	var finds: Node = root.get_node("Finds")
	var hearts: Node = root.get_node("Hearts")
	var factory: Node = root.get_node("Factory")
	town.debug_clock_frozen = true
	for id in town.NPCS:
		_check(StoryLines.ANSWERS.has(id) or StoryLines.MEETINGS.has(id), "%s: answers or meetings" % id)
		var beats: Array = StoryLines.MEETINGS.get(id, []).map(func(m): return m.choices)
		if StoryLines.ANSWERS.has(id):
			beats.append(StoryLines.ANSWERS[id])
		for beat: Array in beats:
			_check(beat.size() in [2, 3] and beat.all(func(c): return c.size() == 3 and c.all(func(w): return w != "")), "%s: two or three answers, each with what follows" % id)
	for id in hearts.CANDIDATES:
		_check(hearts.ANNIVERSARY[id].contains("%d") and hearts.JEALOUS.has(id) and StoryLines.MEETINGS.has(id), "%s: a sweetheart's words" % id)
	var taken := {}
	for id: String in StoryLines.MEETINGS:
		for m: Dictionary in StoryLines.MEETINGS[id]:
			_check(m.hours[0] < m.hours[1] and town.place_name(m.place) != "" and town.place(m.place).size() == 2, "%s: a real place at a real hour" % id)
			_check(town.route("inside:" + ("bakery" if id == "pim" else "lab"), m.place).size() > 0, "%s: a way there" % id)
			for hour in range(int(m.hours[0]), int(m.hours[1])):
				var key := "%s|%d" % [m.place, hour]
				_check(not taken.has(key) or taken[key] == id, "%s and %s: both at %s" % [id, taken.get(key, ""), key])
				taken[key] = id
				town.minutes = hour * 60.0 + 5.0
				for other in town.NPCS:
					if other != id and not StoryLines.MEETINGS.has(other):
						_check(town.scheduled(other)[0] != m.place, "%s: %s stands there at %d" % [id, other, hour])

	# Asked, kept, answered, remembered.
	town.minutes = 10.0 * 60.0
	_check(stories.to_ask("rowan").is_empty(), "nobody asks a stranger")
	town.friendship.rowan = 3
	_check(not stories.to_ask("rowan").is_empty() and not stories.due("rowan"), "ready to ask")
	stories.ask("rowan")
	_check(stories.to_ask("rowan").is_empty() and not stories.waiting("rowan").is_empty() and not stories.due("rowan"), "asked once, and not before the hour")
	town.minutes = 3 * 1440.0 + 20.0 * 60.0
	_check(stories.due("rowan") and town.scheduled("rowan")[0] == "spot:gate_walk" and root.get_node("Quests").npc_marker("rowan") == "!", "there at the hour, on any day")
	stories.answer("rowan", "0", 1)
	stories.finish("rowan")
	_check(not stories.due("rowan") and town.friendship.rowan == 4 and stories.recall("rowan") == "", "kept, and a heart for it")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(stories.to_save()))
	stories.from_save({})
	_check(stories.said.is_empty() and stories.waiting("rowan").is_empty(), "an old save has none of it")
	stories.from_save(saved)
	town.minutes += 2 * 1440.0
	_check(stories.recall("rowan") == StoryLines.MEETINGS.rowan[0].choices[1][2] and stories.recall("rowan") == "", "comes back to what she said, once")
	town.friendship.rowan = 6
	_check(stories.to_ask("rowan") == StoryLines.MEETINGS.rowan[1], "and asks again")

	# The blue notebook: whichever leaf is found, the pages come in order.
	for k in [4, 0, 6, 1, 2, 3, 5]:
		_check(finds.take("diary_page:%d" % k), "leaf %d is there" % k)
	_check(range(1, 8).all(func(i): return story.has_flag("diary_%d" % i)) and not factory.totals.has("diary_page"), "seven pages, and nothing in the bag")
	stories.from_save({"met": {"isolde": 2}, "asked": {"isolde": 2}})
	_check(stories.to_ask("isolde").get("flag", "") == "diary_7", "Isolde asks about the notebook")

	# Days that count, and a little jealousy.
	hearts.stages = {"rowan": "courting"}
	hearts.since = {"rowan": town.day()}
	_check(hearts.special_line("rowan") == "", "nothing on the day itself")
	factory.add_items("honey", 1)
	hearts.give("orin", "honey")
	_check(hearts.special_line("rowan") == hearts.JEALOUS.rowan and hearts.special_line("rowan") == "", "he heard about it, once")
	town.minutes += 12 * 1440.0
	var before: int = factory.totals.get("timber_frame", 0)
	_check(hearts.special_line("rowan").begins_with("10 days") and factory.totals.timber_frame == before + 2 and hearts.special_line("rowan") == "", "ten days, with something to go with it")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
