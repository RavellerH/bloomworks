extends SceneTree
## Headless test for gifts, hearts and romance: tastes, daily limits, caps, courting, marriage, save.
## Run: godot --headless --path . -s res://tests/test_hearts.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	var hearts: Node = root.get_node("Hearts")
	var factory: Node = root.get_node("Factory")
	town.minutes = 10.0 * 60.0
	town.debug_clock_frozen = true

	for id in town.NPCS:
		_check(not hearts.tastes(id).is_empty() and hearts.tastes(id).say.size() == 4, "%s: tastes and four answers" % id)
		var seen := []
		for kind in ["loved", "liked", "unwanted"]:
			for item in hearts.tastes(id)[kind]:
				_check(factory.ITEMS.has(item) and not item in seen, "%s: %s is real and listed once" % [id, item])
				seen.append(item)
	for id in hearts.CANDIDATES:
		_check(hearts.TALKS[id].keys() == [2, 5, 8], "%s: three heart talks" % id)
		for place in hearts.DATES:
			_check(hearts.DATES[place][id].size() == 2, "%s: lines for %s" % [id, place])
		_check(hearts.ANSWERS.has(id) and hearts.VOWS.has(id) and hearts.KEEPSAKES.has(id) and hearts.SWEET[id].size() == 2, "%s: words for every step" % id)

	# Gifts: from the bag, one a day, loved ones warm most.
	_check(hearts.give("pim", "honey") == "", "can't give what isn't in the bag")
	factory.add_items("honey", 3)
	_check(hearts.give("pim", "honey") == hearts.TASTES.pim.say[0], "loved gift, loved answer")
	_check(factory.totals.honey == 2 and town.friendship.pim == 2 and is_equal_approx(town.warmth("pim"), 0.5), "three points: two hearts and half of the next")
	_check(hearts.give("pim", "honey") == "" and factory.totals.honey == 2, "one gift a day")
	town.minutes += 1440.0
	factory.add_items("ember_coal", 1)
	_check(hearts.give("pim", "ember_coal") == hearts.TASTES.pim.say[3] and town.friendship.pim == 2, "unwanted gift costs nothing")
	_check(hearts.known.pim == ["honey", "ember_coal"], "remembers what was given")
	factory.add_items("moon_gate_key", 1)
	_check(hearts.give("odile", "moon_gate_key") == "", "keys aren't gifts")

	# Hearts stop at 8 for someone who could be more; others go on.
	town.warm("orin", 200)
	town.warm("isolde", 200)
	_check(town.friendship.orin == 8 and town.friendship.isolde == 10, "candidates wait at eight hearts")
	for id in town.NPCS:
		_check(hearts.talks(id).keys() == [2, 5, 8], "%s: three heart talks" % id)
		_check(id in hearts.CANDIDATES or HeartTalks.PARTING.has(id), "%s: something to give a friend" % id)
	var letters: Node = root.get_node("Letters")
	var was: float = town.minutes
	town.friendship.zahra = 1
	for i in 7:   # each time the caravan has gone, a letter, till there are no more
		town.minutes = (3 + 5 * i) * 1440.0 + 9.0 * 60.0
		letters._process(0.0)
		letters._process(0.0)
		_check((letters.waiting == i) == (i < 6), "letter %d comes when the caravan has gone" % i)
		_check((letters.open().size() == 3) == (i < 6), "letter %d can be read" % i)
	town.minutes = was
	town.friendship.erase("zahra")
	_check(hearts.talk_ready("orin") == 2, "first heart talk comes first")
	factory.add_items("moon_ribbon", 2)
	_check(hearts.offering("orin") == "", "no ribbon before the talks")
	for at in [2, 5, 8]:
		_check(hearts.talk_ready("orin") == at, "talk %d in order" % at)
		hearts.heard("orin", at)
	_check(hearts.talk_ready("orin") == 0 and hearts.offering("orin") == "moon_ribbon", "ribbon can be offered")
	_check(hearts.court("orin") and hearts.partner() == "orin" and factory.totals.moon_ribbon == 1, "courting")
	town.warm("marlow", 200)
	hearts.heard("marlow", 8)
	_check(hearts.offering("marlow") == "", "one sweetheart at a time")

	# Dates: once a day, a heart each, a new place each time.
	var first: String = hearts.go_out("orin")
	_check(first != "" and town.friendship.orin == 9 and hearts.go_out("orin") == "", "one date a day")
	town.minutes += 1440.0
	_check(not hearts.go_out("orin") in ["", first] and town.friendship.orin == 10, "second date elsewhere")
	_check(hearts.offering("orin") == "", "no promise without a lantern")
	factory.add_items("promise_lantern", 1)
	_check(hearts.marry("orin") and hearts.stage("orin") == "married", "married")
	_check(town._timetable("orin")[0] == "inside:observatory" or not town.scheduled("orin")[0].begins_with("inside:"), "a spouse sleeps at home")
	town.minutes = 5.0 * 1440.0 + 5.0 * 60.0
	_check(town.scheduled("orin")[0] == "yours:0" and town.place_name("yours:0") != "", "home at five in the morning")
	var bed: int = root.get_node("Decor").place("bed", Vector3(20, 0, 20), 0.0)
	_check(town.place("yours:0")[0].distance_to(Vector3(20, 0, 20)) < 1.5, "home is beside the witch's bed")
	root.get_node("Decor").remove(bed)
	_check(town.route("inside:observatory", "yours:0").size() > 5, "walks home through the gate")
	_check(not hearts.morning_gift("orin").is_empty() and hearts.morning_gift("orin").is_empty(), "one morning gift")

	# Save, then part.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(hearts.to_save()))
	var town_saved: Dictionary = JSON.parse_string(JSON.stringify(town.to_save()))
	hearts.from_save({})
	_check(hearts.partner() == "" and hearts.known.is_empty(), "empty save clears")
	hearts.from_save(saved)
	town.from_save(town_saved)
	_check(hearts.stage("orin") == "married" and hearts.known.pim.size() == 2 and hearts.talk_ready("orin") == 0, "save round trip")
	hearts.part("orin")
	_check(hearts.partner() == "" and town.friendship.orin == 8 and hearts.offering("marlow") == "moon_ribbon", "parting leaves friends")

	# A save from before Vesper and Garrick could be courted: they have something new to say.
	hearts.from_save({"heard": ["vesper|2", "vesper|5", "vesper|8", "garrick|2", "garrick|5", "garrick|8", "marlow|2", "marlow|5", "marlow|8"]})
	town.friendship.merge({"vesper": 10, "garrick": 10}, true)
	_check(hearts.talk_ready("vesper") == 8 and hearts.talk_ready("garrick") == 8 and hearts.talk_ready("marlow") == 0, "an old save hears the new talk")
	hearts.heard("garrick", 8)
	hearts.from_save(JSON.parse_string(JSON.stringify(hearts.to_save())))
	town.friendship["bramble"] = 8
	for at in [2, 5]:
		hearts.heard("bramble", at)
	_check(hearts.talk_ready("bramble") == 0, "Bramble can't thank her for Moira before Moira is back")
	root.get_node("StoryState").set_flag("chapter_8")
	_check(hearts.talk_ready("bramble") == 8, "and then she does")
	_check(hearts.talk_ready("garrick") == 0 and hearts.talk_ready("vesper") == 8, "and hears it once")
	factory.add_items("moon_ribbon", 1)
	factory.add_items("promise_lantern", 1)
	_check(hearts.court("garrick") and hearts.marry("garrick"), "Garrick can be married")
	town.minutes = 6.0 * 1440.0 + 6.0 * 60.0
	_check(town.scheduled("garrick")[0] == "yours:0", "and sleeps at home, not by the mine")
	town.minutes += 4.0 * 60.0
	_check(town.scheduled("garrick")[0] == "spot:mine_anvil", "and still goes to his forge")

	# The keepsakes are never made by an automatic machine.
	for machine in ["loom", "enchanting_altar"]:
		for rid in factory._candidate_recipes({"type": machine, "selected_recipe": ""}):
			_check(not "keepsake" in factory.RECIPES[rid].tags, "%s doesn't pick %s by itself" % [machine, rid])
	_check(factory._candidate_recipes({"type": "loom", "selected_recipe": "moon_ribbon"}) == ["moon_ribbon"], "chosen by hand it can")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
