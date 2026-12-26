extends SceneTree
## Headless test for going back to Cloudmere and down into Hollowhearth: everybody there has something to say,
## the four floors can be walked from end to end, nothing stands in rock, and the puzzles can be worked out.
## Run: godot --headless --path . -s res://tests/test_hollow.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var story: Node = root.get_node("StoryState")
	var factory: Node = root.get_node("Factory")
	var folk: Script = load("res://scripts/world/school_folk.gd")
	for id: String in folk.WHO:
		_check((id in ["hesper", "ottoline", "maelis", "tavren", "fenna", "corwin", "mirelle", "linnea", "sunniva", "dot", "dash", "pell"] or folk.TALKS.has(id) and folk.SMALL.has(id)) and ResourceLoader.exists("res://assets/ui/faces/%s.png" % folk.WHO[id].get("face", id)), "%s has words and a face" % id)
	var tansy: Dictionary = folk.words("tansy")
	_check(tansy.get("talk", -1) == 0, "first things first")
	folk.told("tansy", 0)
	folk.answered("tansy", 0, 1)
	_check(not folk.words("tansy").has("talk"), "one thing a visit")
	story.set_flag("school_names")
	var again: Dictionary = folk.words("tansy")
	_check(again.talk == 1, "but what has just been found, at once")
	folk._said = {}
	_check(folk.words("tansy").lines[0] == folk.TALKS.tansy[0].choices[1][2], "she comes back to what was answered")
	_check(folk.words("tansy").lines[0] != folk.TALKS.tansy[0].choices[1][2], "once")
	folk.told("tansy", 1)
	_check(story.has_flag("school_asked"), "and that leads on")

	var plans: Script = load("res://scripts/world/hollow_plans.gd")
	var works: Script = load("res://scripts/world/hollow_works.gd")
	for i: int in plans.FLOORS.size():
		var plan: Dictionary = plans.FLOORS[i]
		var cave: Node3D = load("res://scripts/world/hollow_cave.gd").new()
		root.add_child(cave)
		cave.grow(plan)
		for p: Array in plan.props:
			_check(cave.edge(Vector2(p[1], p[2])) < 0.6 or p[0] == "mine_frame", "%s: %s in the open" % [plan.name, p[0]])
		for v: Array in plan.veins:
			var front := Vector2(v[1], v[2]) + Vector2(sin(v[3]), cos(v[3])) * 2.0
			_check(cave.edge(front) < -0.4, "%s: room before the vein at %s" % [plan.name, v.slice(1, 3)])
		for c: Array in plan.crust:
			_check(cave.edge(Vector2(c[1], c[2])) < -1.0, "%s: room for a %s" % [plan.name, c[0]])
			_check(not plan.ways_lamps.any(func(l: Array) -> bool: return Vector2(l[0], l[1]).distance_to(Vector2(c[1], c[2])) < 4.0), "%s: no %s by the lantern she wakes at" % [plan.name, c[0]])
		if not plan.down.is_empty():
			_check(_way(cave, Vector2(plan.lift[0], plan.lift[1] - 2.0), Vector2(plan.down[0], plan.down[1] + 2.0)), "%s: a way from lift to lift" % plan.name)
		cave.queue_free()
	var from: Vector2 = plans.NICHE
	for k in 3:   # the beam: niche, lens, lens, eye
		var to: Vector2 = [plans.LENSES[0], plans.LENSES[1], plans.EYE][k]
		if k > 0:
			_check(works.way_of(plans.RIGHT[k - 1]).dot((to - from).normalized()) > 0.985, "lens %d can point at the next" % k)
		from = to
	var seen := []
	var at := 0
	for k in 4:
		seen.append(at)
		at = plans.ANSWERS[at]
	seen.sort()
	_check(seen == [0, 1, 2, 3] and at == 0, "the stones answer all the way round")
	_check(plans.TUNE == load("res://scripts/world/secret_sites.gd").SONG, "the frogs' song")

	for item: String in ["stormglass", "storm_lamp", "copperbloom", "moonsilver", "echo_crystal", "copper_leaf", "moonsilver_bar", "singing_lens", "hearthgem"]:
		_check(factory.ITEMS.has(item) and ResourceLoader.exists("res://assets/ui/icons/item_%s.png" % item), "%s, with a picture" % item)
		_check(not load("res://scripts/ui/ui_kit.gd").how_to_get(item).contains("round the workshop meadow"), "%s: how to come by it" % item)
	_check(factory.MACHINES.crystal_chipper.gathers.has("copperbloom"), "a chipper takes what the carts tip out")
	var quests: Node = root.get_node("Quests")
	for id: String in ["garrick_lamps", "fennick_music_box", "odile_moonsilver"]:
		for ware: String in quests.QUESTS[id].wears:
			_check(not root.get_node("Shops").has(ware) and root.get_node("Shops").EARNED.has(ware), "%s is earned" % ware)
	story.set_flag("hollow_met")
	_check(quests.accept("garrick_below"), "Garrick can ask")
	var first: String = quests.clue("garrick_below")
	story.set_flag("hollow_boulder")
	_check(quests.clue("garrick_below") != first and quests.deliverable_for("garrick") == "", "the clue goes along")
	story.set_flag("hollow_done")
	_check(quests.deliverable_for("garrick") == "garrick_below", "and he hears about it")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


## Whether one can get from a to b inside the plan, with elbow room; pits count as ground (a bridge or a dry bed).
func _way(cave: Node3D, a: Vector2, b: Vector2) -> bool:
	var seen := {}
	var todo := [Vector2i(a.round())]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if Vector2(c).distance_to(b) < 2.0:
			return true
		if seen.has(c) or cave.edge(Vector2(c)) > -0.9:
			continue
		seen[c] = true
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			todo.append(c + d)
	return false
