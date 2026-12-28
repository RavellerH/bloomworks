extends SceneTree
## Headless test for the places out in the biomes: three goes at the sign, paid from the bag, never on top of what she
## has built, people there by the hour who can walk in at the door, and all of it there next time.
## Run: godot --headless --path . -s res://tests/test_gathering.gd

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
	var places: GDScript = load("res://scripts/world/gathering.gd")
	var story: Node = root.get_node("StoryState")
	var town: Node = root.get_node("Town")
	var factory: Node = root.get_node("Factory")
	var view: Node = main.build.gathering
	town.debug_clock_frozen = true
	town.minutes = 1440.0 + 10.0 * 60.0
	for flag: String in ["1", "2", "3", "other"]:
		story.set_flag("place:tea:" + flag, false)
	_check(places.step("tea") == 0 and view._houses.has("tea"), "the old stones are there")
	_check(places.hint("tea").contains("tea house here once"), "and the sign says what it was")

	# something of hers stands there: the other place
	var mid: Vector2 = places.ALL.tea.sites[0][0]
	var cell: Vector2i = factory.world_to_cell(Vector3(mid.x, 0, mid.y))
	factory.machines[cell] = {}
	_check(places.taken("tea", 0) and places.site("tea") == 1, "it keeps away from what she has built")
	factory.machines.erase(cell)
	_check(places.site("tea") == 0, "and comes back when there's room")

	# paid from the bag
	var was: bool = factory.creative
	factory.creative = false
	factory.totals.clear()
	view.use("tea")
	_check(places.step("tea") == 0, "nothing is built out of an empty bag")
	for k in 3:
		var cost: Dictionary = places.ALL.tea.goes[k].cost
		for item: String in cost:
			factory.totals[item] = cost[item] + 1
		view.use("tea")
		_check(places.step("tea") == k + 1, "go %d" % (k + 1))
		for item: String in cost:
			_check(factory.totals.get(item, 0) == 1, "%s was paid once" % item)
	factory.creative = was
	view.use("tea")
	_check(places.opened("tea") and places.hint("tea").contains("Open"), "it stays open")

	# who's there
	var there := func() -> int: return view._folk.tea.filter(func(one: Node) -> bool: return one.visible).size()
	view._come_and_go("tea")
	_check(there.call() == 3, "three in the morning, not %d" % there.call())
	town.minutes = 1440.0 + 17.0 * 60.0 - 5.0
	view._come_and_go("tea")
	_check(there.call() == 6, "everybody in the afternoon, not %d" % there.call())
	town.minutes = 1440.0 + 23.0 * 60.0
	view._come_and_go("tea")
	_check(there.call() == 0, "nobody at night")

	# the other one, by the lake, and its boat
	for k in 3:
		story.set_flag("place:boat:%d" % (k + 1))
		story.set_flag("place:hut:%d" % (k + 1))
		story.set_flag("place:cap:%d" % (k + 1))
		story.set_flag("place:bridge:%d" % (k + 1))
		story.set_flag("place:salt:%d" % (k + 1))
		story.set_flag("place:glass:%d" % (k + 1))
		story.set_flag("place:reed:%d" % (k + 1))
		story.set_flag("place:weave:%d" % (k + 1))
		story.set_flag("place:kiln:%d" % (k + 1))
	await process_frame
	var boat: Node3D = view.boat
	var least := -INF
	for m in int(boat._way.get_baked_length()):
		var on: Vector3 = boat._way.sample_baked(m)
		least = maxf(least, load("res://scripts/world/island.gd").height(on.x, on.z))
	_check(least < -2.5, "deep water all the way round, not %.1f" % least)
	boat.use()
	_check(boat.aboard and main.player.resting == "sit" and boat.hint() == "", "she sits in it")
	boat._along = 20.0
	boat._turn_back()
	Engine.time_scale = 4.0
	await create_timer(12.0).timeout
	Engine.time_scale = 1.0
	var by: Vector3 = view._houses.boat.global_transform.affine_inverse() * main.player.global_position
	_check(not boat.aboard and not main.player.held() and absf(by.x) < 1.0 and by.z > 20.0, "and is back on the jetty, not at %s" % by)

	# every spot can be walked to from every other, by the door and the steps, and never over the side
	var trees: int = view.pipe.hooks.size()
	view.use("glass.blow")
	_check(not view.pipe.use(), "one piece of glass at a time")
	for k in 60:
		view.pipe._process(0.2)
	_check(view.pipe._hung.size() == 1 and story.has_flag("place:glass:hung:0"), "it's blown, and hangs in the tree")
	for n in trees:
		view.use("glass.blow")
		for k in 60:
			view.pipe._process(0.2)
	_check(view.pipe._hung.size() == trees and view.pipe._t < 0.0, "a full tree lets go of the oldest one")
	view.use("kiln.door")
	view.kiln._process(2.0)
	_check(not view.kiln.use() and view.kiln._door.rotation.y < -1.5, "the kiln door opens")
	for k in 40:
		view.kiln._process(0.2)
	_check(view.kiln._t < 0.0 and absf(view.kiln._door.rotation.y) < 0.01, "and shuts again by itself")
	for n in 6:
		view.use("kiln.draw")
		_check(not view.stick.use(), "one drawing at a time")
		for k in 60:
			view.stick._process(0.2)
		_check(view.stick._t < 0.0 and view.stick.now == (n + 1) % 6, "the charcoal draws the next picture")
	view.use("weave.lantern")
	_check(not view.weaver.use(), "one lantern at a time")
	for k in 60:
		view.weaver._process(0.2)
	_check(view.weaver._hung.size() == 1 and view.weaver._t < 0.0 and story.has_flag("place:weave:hung:0"), "it's woven, and hangs on the line")
	for n in 8:
		view.use("weave.lantern")
		for k in 60:
			view.weaver._process(0.2)
	_check(view.weaver._hung.size() == 8, "a full line lets go of the oldest one")
	for z: float in [-0.6, 0.6]:
		main.player.global_position = view.chimes.to_global(Vector3(0.2, 0.1, z))
		view.chimes._process(0.02)
	_check(view.chimes.rung == 1, "the chimes ring for whoever walks through")
	view.use("reed.cut")
	for k in 40:
		view.sickle._process(0.2)
	_check(view.sickle._tied.visible and not view.sickle.use(), "a bundle of reeds, cut and tied, and one at a time")
	for k in 560:
		view.sickle._process(0.2)
	_check(not view.sickle._tied.visible and view.sickle._t < 0.0, "and the reeds have grown again")
	var river_bed := func(p: Vector3) -> float: return load("res://scripts/world/island.gd").height(p.x, p.z)
	var raft: Node3D = view.raft
	var river: Node3D = view._houses.reed
	_check(raft.way.get_baked_length() > 9.0 and raft.far.z < 26.0 and range(int(raft.way.get_baked_length())).all(func(m: int) -> bool: return river_bed.call(river.to_global(raft.way.sample_baked(m))) < -1.6), "there's another bank to go to, not at %s" % raft.far)
	for there_ in [true, false]:
		main.player.global_position = raft.global_position + Vector3(0, 0.6, 0)
		view.use("reed.raft")
		_check(raft.aboard and main.player.resting == "sit", "she sits down on the raft")
		Engine.time_scale = 4.0
		await create_timer(24.0).timeout
		Engine.time_scale = 1.0
		var now: Vector3 = river.to_local(main.player.global_position)
		_check(not raft.aboard and not main.player.held() and raft.over == there_ and now.distance_to(raft.lands[1 if there_ else 0]) < 1.5 and now.y > -1.0, "over the river, and dry: %s" % now)
	view.use("salt.rake")
	for k in 25:
		view.comb._process(0.2)
	_check(view.comb._heap.visible and view.comb._heap.scale.x > 0.9 and not view.comb.use(), "the rake has made a heap, and does it once")
	for k in 500:
		view.comb._process(0.2)
	_check(not view.comb._heap.visible and view.comb._t < 0.0, "and after a while the salt has closed over it")
	view.use("bridge.stick")
	view.use("bridge.stick")
	_check(view.sticks._pair.size() == 2, "one stick each, and no more until they're through")
	for k in 80:
		view.sticks._process(0.2)
	_check(view.sticks._pair.all(func(one: Dictionary) -> bool: return one.out and one.node.position.y < view.sticks.water + 0.1), "both come out on the other side, on the water")
	for k in 40:
		view.sticks._process(0.2)
	_check(view.sticks._pair.is_empty(), "and drift away")
	var walls := {"tea": [Rect2(-4.5, -3.8, 0.2, 7.6), Rect2(4.3, -3.8, 0.2, 7.6), Rect2(-4.4, -3.8, 8.8, 0.2), Rect2(-4.3, 0.5, 2.6, 0.2), Rect2(1.7, 0.5, 2.6, 0.2), Rect2(-1.6, -1.8, 2.2, 0.5)],
		"boat": [Rect2(-3.5, -3.1, 0.2, 5.8), Rect2(3.3, -3.1, 0.2, 5.8), Rect2(-3.5, -3.1, 7.0, 0.2), Rect2(-3.4, 2.55, 1.8, 0.2), Rect2(1.6, 2.55, 1.8, 0.2), Rect2(-2.5, -2.3, 1.5, 3.8), Rect2(4.9, 5.0, 1.4, 2.8), Rect2(-7.7, 2.8, 2.6, 0.4), Rect2(-7.7, -0.4, 2.6, 0.4), Rect2(1.9, 4.2, 1.2, 0.4)], "hut": [Rect2(-3.1, -2.7, 0.2, 5.0), Rect2(2.9, -2.7, 0.2, 5.0), Rect2(-3.1, -2.7, 6.2, 0.2), Rect2(-3.0, 2.1, 2.25, 0.2), Rect2(0.75, 2.1, 2.25, 0.2), Rect2(-0.8, 2.3, 0.12, 1.2), Rect2(-0.9, 6.5, 1.8, 1.8), Rect2(4.3, 1.0, 0.9, 2.7), Rect2(-6.1, 1.6, 2.0, 1.1), Rect2(-4.9, 4.9, 0.6, 0.6), Rect2(2.45, 7.6, 0.25, 1.4), Rect2(-1.2, 9.9, 1.5, 0.2), Rect2(-2.7, 6.2, 0.2, 1.4), Rect2(-0.7, 4.75, 1.6, 0.2)],
		"cap": [Rect2(5.55, -0.1, 1.5, 2.6), Rect2(5.55, 3.1, 1.5, 2.6), Rect2(-5.75, 4.3, 1.7, 0.9), Rect2(-0.6, 3.1, 0.12, 0.95), Rect2(2.0, 4.95, 1.0, 0.3), Rect2(-7.9, 2.1, 0.6, 0.6), Rect2(-6.7, -5.9, 0.6, 0.6), Rect2(0.5, -8.7, 0.6, 0.6), Rect2(6.9, -5.5, 0.6, 0.6), Rect2(8.5, 8.3, 0.6, 0.6), Rect2(-5.5, 8.7, 0.6, 0.6)],
		"bridge": [Rect2(-5.2, 18.1, 1.6, 1.0), Rect2(-4.8, -18.1, 1.6, 1.0), Rect2(3.4, -18.9, 1.6, 1.0), Rect2(1.45, 4.0, 0.3, 1.2), Rect2(1.75, 15.1, 0.8, 0.8), Rect2(-2.55, 15.1, 0.8, 0.8), Rect2(1.9, -14.0, 0.4, 29.0), Rect2(-2.3, -14.0, 0.4, 29.0)],
		"salt": [Rect2(-2.7, -2.7, 0.2, 4.7), Rect2(2.5, -2.7, 0.2, 4.7), Rect2(-2.7, -2.7, 5.4, 0.2), Rect2(-2.6, 1.9, 2.05, 0.2), Rect2(0.55, 1.9, 2.05, 0.2), Rect2(-5.2, 6.9, 4.3, 6.2), Rect2(0.9, 6.9, 4.3, 6.2), Rect2(-8.25, 11.75, 1.3, 1.3), Rect2(-7.0, 12.0, 1.8, 0.4), Rect2(6.5, 7.3, 1.6, 3.5), Rect2(5.5, 14.5, 2.8, 0.2), Rect2(-6.3, 15.5, 2.8, 0.2), Rect2(-0.6, 16.0, 1.8, 0.12), Rect2(1.9, 5.4, 1.2, 0.2), Rect2(-2.58, 3.47, 0.16, 0.16), Rect2(2.42, 3.47, 0.16, 0.16)],
		"glass": [Rect2(-3.1, -3.1, 6.2, 0.42), Rect2(-3.1, -3.0, 0.42, 4.9), Rect2(2.68, -3.0, 0.42, 4.9), Rect2(-3.15, 1.5, 1.5, 0.42), Rect2(1.65, 1.5, 1.5, 0.42), Rect2(-2.65, -2.4, 1.8, 1.75), Rect2(1.25, -2.55, 1.4, 0.8), Rect2(2.25, -0.5, 0.5, 1.4), Rect2(-2.85, 2.0, 1.5, 0.4), Rect2(1.25, 2.85, 0.95, 0.3), Rect2(-7.4, 9.3, 4.0, 0.2), Rect2(5.0, 9.4, 0.4, 0.4), Rect2(0.1, 13.35, 2.2, 0.15), Rect2(-7.7, 3.8, 1.2, 1.2), Rect2(-3.0, 5.7, 0.6, 0.6), Rect2(1.95, 5.95, 1.1, 0.3)],
		"reed": [Rect2(-2.7, -2.4, 0.2, 4.3), Rect2(2.5, -2.4, 0.2, 4.3), Rect2(-2.7, -2.4, 5.4, 0.2), Rect2(-2.64, 1.7, 2.08, 0.2), Rect2(0.56, 1.7, 2.08, 0.2), Rect2(-20, 5.4, 40, 20), Rect2(-20, -6.6, 15.6, 12.0), Rect2(-20, -6.6, 23.0, 4.1), Rect2(4.6, -6.6, 20, 12.0), Rect2(-2.7, 1.95, 1.3, 0.9), Rect2(-1.6, 3.8, 1.4, 0.15), Rect2(5.0, -8.4, 1.2, 0.4), Rect2(-2.85, -10.25, 2.7, 0.5), Rect2(-6.75, -10.85, 2.7, 0.5), Rect2(7.2, -10.95, 1.6, 0.7)],
		"weave": [Rect2(-4.4, -2.7, 0.2, 5.3), Rect2(4.2, -2.7, 0.2, 5.3), Rect2(-4.4, -2.7, 8.8, 0.2), Rect2(-4.4, 2.5, 3.0, 0.2), Rect2(1.4, 2.5, 3.0, 0.2), Rect2(-4.25, -2.15, 0.6, 1.6), Rect2(2.0, -0.15, 0.7, 0.7), Rect2(2.85, -2.2, 1.0, 0.5), Rect2(-1.5, 8.3, 0.2, 0.2), Rect2(1.3, 8.3, 0.2, 0.2), Rect2(5.3, 5.7, 1.2, 1.2), Rect2(-7.5, 4.5, 2.4, 0.8), Rect2(1.6, 12.15, 2.0, 0.12), Rect2(-3.2, 4.25, 1.3, 0.3)],
		"kiln": [Rect2(-3.4, -2.25, 3.4, 3.4), Rect2(-2.45, 1.0, 1.5, 0.5), Rect2(-3.7, 2.35, 0.7, 0.7), Rect2(3.4, -2.45, 0.85, 4.0), Rect2(0.6, -2.9, 3.4, 0.2), Rect2(2.8, 2.0, 0.75, 0.75), Rect2(0.5, 2.2, 0.2, 0.2), Rect2(-5.9, 5.9, 1.8, 1.0), Rect2(3.65, 6.05, 0.7, 0.7), Rect2(-0.6, 9.3, 2.0, 0.1), Rect2(2.3, 9.0, 0.6, 0.6)]}
	for id: String in places.ALL:
		var house = view.HOUSES[id]
		var g: Transform3D = view._houses[id].global_transform.affine_inverse()
		var all := [house.GATE]
		for what: String in view._spots[id]:
			for spot: Array in view._spots[id][what]:
				var p: Vector3 = g * (spot[0] as Vector3)
				all.append(Vector2(p.x, p.z))
		for a: Vector2 in all:
			for b: Vector2 in all:
				var p := a
				var k := 0
				var through := false
				while p.distance_to(b) > 0.3 and k < 1500:
					p += (house.way(p, b) - p).normalized() * 0.06
					through = through or walls[id].any(func(wall: Rect2) -> bool: return wall.has_point(p)) or id == "cap" and absf(p.length() - 3.0) < 0.1 and not (p.y > 0.0 and absf(p.x) < 0.42) or id == "boat" and p.y > 17.0 and house._place(p) != 1
					k += 1
				_check(k < 1500 and not through, "%s: a way from %s to %s" % [id, a, b])

	# and next time
	var kept: Dictionary = story.to_save().duplicate(true)
	for k in 3:
		story.set_flag("place:tea:%d" % (k + 1), false)
	story.from_save(kept)
	_check(places.opened("tea"), "it's still open after loading")
	print("test_gathering: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
