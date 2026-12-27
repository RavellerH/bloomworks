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
	var tea: GDScript = load("res://scripts/world/tea_house.gd")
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

	# every place can be walked to from every other, by the door and the steps
	var g: Transform3D = view._houses.tea.global_transform.affine_inverse()
	var all := [Vector2(0.6, 16.0)]
	for what: String in view._spots.tea:
		for spot: Array in view._spots.tea[what]:
			var p: Vector3 = g * (spot[0] as Vector3)
			all.append(Vector2(p.x, p.z))
	var walls := [Rect2(-4.5, -3.8, 0.2, 7.6), Rect2(4.3, -3.8, 0.2, 7.6), Rect2(-4.4, -3.8, 8.8, 0.2), Rect2(-4.3, 0.5, 2.6, 0.2), Rect2(1.7, 0.5, 2.6, 0.2), Rect2(-1.6, -1.8, 2.2, 0.5)]
	for a: Vector2 in all:
		for b: Vector2 in all:
			var p := a
			var k := 0
			var through := false
			while p.distance_to(b) > 0.3 and k < 2000:
				p += (tea.way(p, b) - p).normalized() * 0.04
				through = through or walls.any(func(wall: Rect2) -> bool: return wall.has_point(p))
				k += 1
			_check(k < 2000 and not through, "a way from %s to %s" % [a, b])

	# and next time
	var kept: Dictionary = story.to_save().duplicate(true)
	for k in 3:
		story.set_flag("place:tea:%d" % (k + 1), false)
	story.from_save(kept)
	_check(places.opened("tea"), "it's still open after loading")
	print("test_gathering: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
