extends SceneTree
## Headless test for the Gloomlings: where they are, making friends, and lending machines a hand.
## Run: godot --headless --path . -s res://tests/test_gloomlings.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _made(f: Node, cell: Vector2i, seconds: float) -> int:
	f.machines[cell + Vector2i(0, -1)].contents = {}
	for i in int(seconds * 20.0):
		if f.machines[cell].recipe == "" and f.machines[cell].in_items.is_empty():
			f.accept(cell, "moonpetal", cell + Vector2i(0, 1))
		f.step(0.05)
	var n := 0
	for k in f.machines[cell + Vector2i(0, -1)].contents.values():
		n += k
	return n


func _init() -> void:
	await process_frame
	var f: Node = root.get_node("Factory")
	var g: Node = root.get_node("Gloomlings")
	var story: Node = root.get_node("StoryState")
	f.set_physics_process(false)
	f.totals = {}
	_check(not g.awake(), "asleep before the first chapter is over")
	story.set_flag("chapter_1")
	_check(g.awake(), "about once it is")
	var spots: Dictionary = g.spots()
	_check(spots.size() == g.everyone().size() and spots.size() == 15, "a place for everybody")
	for id: String in spots:
		if g.KINDS[g.kind_of(id)].biome == "reef":
			var at: Vector3 = spots[id][0]
			_check(Island.height(at.x, at.z) < Island.SEA_LEVEL - 3.0 and at.y < Island.SEA_LEVEL - 1.0, "%s in deep enough water" % id)
			continue
		for p: Vector3 in spots[id]:
			if p != Vector3.INF or g.kind_of(id) == "wick":
				_check(is_finite(p.y) and p.y > Island.SEA_LEVEL and Biomes.dominant(p.x, p.z) == "grove", "%s on dry ground in the grove" % id)
		_check(spots[id][0] != Vector3.INF, "%s has somewhere to be" % id)
		_check(f.ITEMS.has_all(g.KINDS[g.kind_of(id)].likes), "%s likes real things" % id)

	_check(g.treat_for("button") == "", "nothing to offer")
	f.totals = {"honey": 1}
	_check(g.treat_for("button") == "honey", "honey will do")
	g.send("button", "home")
	_check(g.friends.is_empty(), "a stranger can't be sent anywhere")
	for id: String in ["button", "nib", "flick"]:
		g.soothe(id)
	_check(g.friends.button == "wild" and g.small_friends().size() == 3, "three friends")
	g.send("button", "with")
	g.send("flick", "with")
	_check(g.friends.button == "home" and g.friends.flick == "with", "one along at a time")

	var pot := Vector2i(0, 0)
	f.place("cauldron", pot, 0)
	f.place("big_trunk", pot + Vector2i(0, -1), 0)
	f.machines[pot + Vector2i(0, -1)].out_filter = "none"
	var alone := _made(f, pot, 240.0)
	g.help_at(pot, "nib")
	_check(g.friends.nib == "at:0,0" and f.machines[pot].helper == "nib" and g.idle_friends().size() == 2, "Nib lends a hand")
	var helped := _made(f, pot, 240.0)
	_check(helped > alone * 1.15 and helped < alone * 1.35, "a quarter quicker: %d then %d" % [alone, helped])
	g.help_at(pot, "button")
	_check(g.friends.nib == "home" and f.machines[pot].helper == "button", "Button takes over")
	var other := Vector2i(4, 0)
	f.place("cauldron", other, 0)
	g.help_at(other, "button")
	_check(f.machines[pot].helper == "" and f.machines[other].helper == "button" and g.friends.button == "at:4,0", "one machine at a time")
	g.from_save(JSON.parse_string(JSON.stringify(g.to_save())))
	_check(g.friends.button == "at:4,0" and g.friends.flick == "with" and g.met.has("nib"), "remembered")
	var edits: Script = load("res://scripts/build/edits.gd")
	var e = edits.new()
	e.change([["machine", other]], func(): f.dismantle(other))
	_check(g.friends.button == "home", "goes home when the machine is taken down")
	e.undo()
	_check((g.friends.button == "at:4,0") == (f.machines[other].get("helper", "") == "button"), "and undo leaves nobody in two places")
	g.send("button", "with")
	_check(f.machines[other].get("helper", "") == "", "called away from it")

	g.soothe("old_hush")
	_check(story.has_flag("grove_soothed") and f.totals.golden_sprout == 1 and f.totals.starshard == 2, "the Old Hush leaves something behind")
	g.soothe("old_hush")
	_check(f.totals.golden_sprout == 1, "once")
	g.send("old_hush", "with")
	_check(g.friends.old_hush == "wild", "and stays where it is")

	g.soothe("brolly")
	_check(g.small_friends().has("brolly") and not g.small_friends().has("old_hush"), "umbrels are small friends")
	g.soothe("long_tide")
	g.send("long_tide", "home")
	_check(story.has_flag("tide_soothed") and f.totals.moon_pearl == 3 and g.friends.long_tide == "wild" and not g.small_friends().has("long_tide"), "the Long Tide wakes, and won't fit by the bed")

	if _failures.is_empty():
		print("PASS: gloomlings")
	else:
		for line in _failures:
			print("FAIL: ", line)
	quit(0 if _failures.is_empty() else 1)
