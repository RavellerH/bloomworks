extends SceneTree
## Making a few things by magic: the same ingredients as a machine asks for, what's in between made on the way,
## nothing lost, and no more than two hands can manage so far.
## Run: godot --headless --path . -s res://tests/test_hand_magic.gd

var _failures: Array[String] = []


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	var factory: Node = root.get_node("Factory")
	var story: Node = root.get_node("StoryState")
	var magic: Script = load("res://scripts/player/hand_magic.gd")
	factory.totals = {"quartz": 5}
	_check(magic.can("moon_glass", 2) and not magic.can("moon_glass", 3), "as much as there is quartz for")
	_check(magic.cost("glass_jar", 1) == {"quartz": 2, "moon_glass": 0}, "the glass is made on the way")
	_check(not magic.can("quartz") and not magic.can("moon_gate_key"), "what grows isn't made, nor what the story keeps")
	_check(magic.why_not("starmetal_ingot") != "", "some of it wants a machine")
	_check(magic.why_not("moonsilver_bar") != "" and not root.get_node("Quests").wants("moonsilver_bar"), "nor a bar of Moonsilver")
	root.get_node("Quests").accepted["odile_moonsilver"] = true
	_check(magic.why_not("moonsilver_bar") == "", "unless somebody has asked her for one")
	root.get_node("Quests").accepted.erase("odile_moonsilver")
	_small_requests(magic, factory, story)
	var before: int = magic.reach()
	story.set_flag("chapter_2")
	_check(magic.reach() > before, "and it grows with the story")
	var hands: Node = main.get_node("HandMagic")
	_check(hands.begin("glass_jar", 2) and not hands.begin("glass_jar", 1), "one at a time")
	await create_timer(4.0).timeout
	_check(int(factory.totals.get("glass_jar", 0)) == 4 and int(factory.totals.quartz) == 1 and int(factory.totals.get("moon_glass", 0)) == 0, "four jars out of four quartz: %s" % [factory.totals])
	for item: String in factory.ITEMS:      # never more, and never less, than machines would ask
		if magic.why_not(item) != "":
			continue
		factory.totals = {}
		for id: String in factory.ITEMS:
			if factory.recipe_for(id) == "":
				factory.totals[id] = 60
		_check(magic.can(item), "%s can be made from what grows" % item)
		for id: String in magic.cost(item, 1):
			_check(int(magic.cost(item, 1)[id]) <= 0 or factory.recipe_for(id) == "", "%s is made of what grows alone" % item)
	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


## Every small request can be done with two hands, however early it's asked: only Amabel's works want a factory.
func _small_requests(magic: Script, factory: Node, story: Node) -> void:
	var quests: Node = root.get_node("Quests")
	var flags: Dictionary = story.flags.duplicate()
	var had: Dictionary = factory.totals
	var asks := {}
	for id: String in quests.QUESTS:
		if quests.QUESTS[id].has("parts") or not quests.QUESTS[id].need.is_empty():
			asks[id] = quests.QUESTS[id].get("parts", quests.QUESTS[id].need)
	for k in quests.PLACES.size():
		asks[quests.PLACES[k][0]] = quests.PLACES[k][2]
	var real := {"mere:seen": load("res://scripts/world/mere_story.gd").MEND, "ever:in": load("res://scripts/world/evermere.gd").WARP,
		"still:in": load("res://scripts/world/stillgarden.gd").POUR, "bell_silver": {"moonsilver_bar": load("res://scripts/world/cloudmere.gd").BARS}}
	for place: String in real:
		_check(asks[place] == real[place], "%s asks what the notebook says" % place)
	for who: String in asks:
		story.flags = {}
		quests.accepted = {}
		if quests.QUESTS.has(who):
			for flag: String in quests.QUESTS[who].prereq:
				story.flags[flag] = true
			quests.accepted[who] = true
		else:
			story.flags[who] = true
		for item: String in asks[who]:
			if factory.recipe_for(item) == "":
				continue
			factory.totals = {}
			for id: String in factory.ITEMS:
				if factory.recipe_for(id) == "":
					factory.totals[id] = 200
			var out: int = factory.RECIPES[factory.recipe_for(item)]["out"][item]
			_check(magic.can(item, ceili(float(asks[who][item]) / out)), "%s: %s by hand (%s)" % [who, item, magic.why_not(item)])
	story.flags = flags
	quests.accepted = {}
	factory.totals = had


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
