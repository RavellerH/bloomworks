extends SceneTree
## Headless test for where to go next: once the main story is told there is always somebody to talk to, whoever
## has a request says so when she talks to them, and what isn't open yet says what it's waiting for.
## Run: godot --headless --path . -s res://tests/test_onward.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var quests: Node = root.get_node("Quests")
	var state: Node = root.get_node("StoryState")
	var chapter: Node = root.get_node("Chapter")
	var stories: Node = root.get_node("Stories")
	var on: GDScript = load("res://scripts/story/onward.gd")
	town.debug_clock_frozen = true
	town.minutes = 12.0 * 60.0

	for id: String in quests.QUESTS:
		var q: Dictionary = quests.QUESTS[id]
		if q.get("board", false) and q.type == "side" and not q.get("repeatable", false):
			_check(on.ASKS.has(id) and on.ASKS[id].size() >= 2, "%s asks for it in person" % id)
	for flag: String in on.OPENS:
		_check(town.NPCS.has(on.OPENS[flag][0]), "somebody real knows about %s" % flag)
	var words := JSON.stringify(on.later())
	_check(not words.contains("dragon") and not words.contains("Moira"), "before the end nothing gives it away")

	for step: Dictionary in chapter.STEPS:
		state.set_flag(step.done)
	for flag: String in ["first_potion_brewed", "pim_delivery_done"]:
		state.set_flag(flag)
	quests.delivered["pim_sweet_delivery"] = 1
	quests.accepted.erase("pim_sweet_delivery")
	_check(chapter.current().is_empty(), "the main story is told")
	var seen := {}
	var turns := 0
	while turns < 90:      # all of it can be got through by going where one is pointed
		turns += 1
		var story: Dictionary = on.next()
		if story.is_empty():
			break
		_check(town.NPCS.has(story.who) and story.say != "" and quests.next_objective().contains(story.say), "%s is pointed at" % story.id)
		_check(not seen.has(story.id) or story.id.begins_with("ask:") or story.id.begins_with("meet:"), "%s only once" % story.id)
		seen[story.id] = true
		if story.id.begins_with("ask:"):
			stories.ask(story.who)
		elif story.id.begins_with("meet:"):
			stories.finish(story.who)
		elif story.id == "garrick_below":
			state.set_flag("hollow_met")
			quests.accept("garrick_below")
		else:
			_check(quests.accept(story.id), "%s can be begun" % story.id)
			quests.delivered[story.id] = 1
			quests.accepted.erase(story.id)
			for flag: String in quests.QUESTS[story.id].get("sets", []):
				state.set_flag(flag)
		if on.ready().is_empty():      # and what's left says how
			for wait: Dictionary in on.later():
				_check(wait.say.length() > 20, "%s waits for something" % wait.who)
			for flag: String in on.OPENS:
				if not state.has_flag(flag):
					_check(JSON.stringify(on.later()).contains(on.OPENS[flag][1].left(20)) or flag.begins_with("town:rank") or flag == "town:ready" or flag in ["star_home", "town:amabel"], "%s is hinted at" % flag)
					state.set_flag(flag)
					break
	for id: String in on.ASKS:
		_check(seen.has(id), "%s was come to" % id)
	_check(turns < 90, "it comes to an end")

	quests.from_save({})
	_check(on.offer("fennick") == "fennick_cable_car", "Fennick asks")
	on.put_off["fennick_cable_car"] = town.day()
	_check(on.offer("fennick") != "fennick_cable_car", "and leaves it there for the day")
	_check(on.ready()[-1].id == "fennick_cable_car" or on.ready().size() > 1, "but it's still in the journal")
	town.minutes += 1440.0
	_check(on.offer("fennick") == "fennick_cable_car", "and asks again tomorrow")
	on.picked = "wren_pearl_hat"
	_check(on.next().id == "wren_pearl_hat", "she can pick another")
	quests.accept("wren_pearl_hat")
	_check(on.next().id != "wren_pearl_hat" and on.picked == "", "until it's begun")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
