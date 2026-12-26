extends SceneTree
## Headless test for the people who come to Moonwell as it grows: when each of them comes, that every hour of
## their day is somewhere one can stand, that they've one new thing to tell a day and remember what she said,
## what they leave about the place, and what Amabel makes (skyworks.gd).
## Run: godot --headless --path . -s res://tests/test_settlers.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	main.player.controls_locked = false
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var factory: Node = root.get_node("Factory")
	var quests: Node = root.get_node("Quests")
	var ship: Node = root.get_node("Township")
	var words: GDScript = load("res://scripts/town/settler_words.gd")
	var folk: GDScript = load("res://scripts/world/school_folk.gd")
	town.debug_clock_frozen = true
	town.minutes = 1440.0 + 600.0
	var settlers: Node3D = main.build.settlers
	var things: Node3D = settlers.get_child(0)
	var sky: Node3D = main.build.skyworks
	await create_timer(1.0).timeout
	_check(settlers._here.is_empty() and not town.here("amabel"), "nobody's come yet")

	# Amabel, the morning after Vesper has had her letter.
	story.set_flag("chapter_8")
	story.set_flag("town_begun")
	ship.level = {"bakery": 1}
	ship.paid_day = 1
	town.minutes += 1440.0
	await create_timer(0.6).timeout
	_check(town.here("amabel") and get_nodes_in_group("npc").any(func(n: Node) -> bool: return n.id == "amabel"), "Amabel's at the gate")

	for rank: String in ["guide_done", "town:rank2", "town:rank3", "town:rank4"]:
		story.set_flag(rank)
	await create_timer(1.0).timeout
	_check(settlers._here.size() == settlers.DAYS.size(), "and the rest of them")
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state if main is Node3D else root.get_world_3d().direct_space_state
	for id: String in settlers.DAYS:
		for stop: Array in settlers.DAYS[id][1]:
			if stop[3] == "":
				continue
			_check(settlers._here[id]._anim.has_animation(stop[3]), "%s knows how: %s" % [id, stop[3]])
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = SphereShape3D.new()
			q.shape.radius = 0.25
			q.transform.origin = stop[1] + Vector3(0, 0.8, 0)
			q.collision_mask = 1
			var in_way := space.intersect_shape(q, 8).filter(func(h: Dictionary) -> bool: return not h.collider is CharacterBody3D and not h.collider.has_meta("story") and not h.collider.has_meta("npc"))
			_check(in_way.is_empty(), "%s at %d isn't standing in anything: %s" % [id, stop[0], in_way.map(func(h: Dictionary) -> Node: return h.collider.get_parent())])

	# What they tell.
	for id: String in words.TALKS:
		for talk: Dictionary in words.TALKS[id]:
			for line: String in talk.lines:
				_check(line.length() < 260, "%s: too long to read: %s" % [id, line.left(40)])
			for c: Array in talk.get("choices", []):
				_check(c.size() == 3 and c[0].length() < 60, "%s: %s" % [id, c[0]])
		_check(words.SMALL[id].size() >= 3, "%s has small talk" % id)
	for id: String in words.TALKS:
		var many: int = words.TALKS[id].size()
		for i in many:
			var said: Dictionary = folk.words(id)
			_check(said.get("talk", -1) == i, "%s, day %d" % [id, i + 1])
			if i > 0:
				_check(said.lines[0] == words.TALKS[id][i - 1].choices[0][2], "%s remembers" % id)
			folk.told(id, i)
			if words.TALKS[id][i].has("choices"):
				folk.answered(id, i, 0)
			_check(not folk.words(id).has("talk"), "%s: one thing a day" % id)
			town.minutes += 1440.0
			settlers._another_day()
	await create_timer(1.0).timeout
	for id: String in things._left:
		_check(story.has_flag("settled:" + id) and things._left[id].visible, "%s has left something" % id)

	# The bird.
	_check(sky.job() == "" and quests.accept("amabel_bird") and sky.job() == "bird", "she'd like a bird")
	for item: String in factory.ITEMS:
		factory.totals[item] = 0
	sky.use("table")
	_check(not story.has_flag("bird:made") and sky.hint("table").begins_with("It still wants"), "not out of nothing")
	for one: String in sky.WANTS:
		for item: String in sky.WANTS[one]:
			_check(factory.ITEMS.has(item), "a real thing: %s" % item)
			factory.totals[item] = 200
	sky.use("table")
	_check(story.has_flag("bird:made") and factory.totals.copper_leaf == 200 - sky.WANTS.bird.copper_leaf, "made")
	sky.use("table")
	main._scene._skip()
	_check(story.has_flag("town:birds") and quests.deliverable_for("amabel") == "amabel_bird" and quests.deliver("amabel_bird"), "and let go")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
