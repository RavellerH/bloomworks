extends SceneTree
## Headless test for the Petal Tram: that it isn't there till it's been tied, that it keeps clear of roofs,
## rock and its other gondola the whole way round, that it calls everywhere, that the witch can get in and out
## of it, and that somebody else can as well.
## Run: godot --headless --path . -s res://tests/test_tram.gd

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
	var quests: Node = root.get_node("Quests")
	var factory: Node = root.get_node("Factory")
	var sky: Node3D = main.build.skyworks
	var tram: Node3D = sky.tram
	town.debug_clock_frozen = true
	town.minutes = 1440.0 + 660.0
	await create_timer(0.8).timeout
	_check(not tram.cars[0].visible and not tram._stands[0].visible, "nothing there yet")

	for flag: String in ["chapter_8", "town_begun", "town:amabel", "town:rank2", "town:rank3", "town:birds", "town:birds_told"]:
		story.set_flag(flag)
	_check(quests.accept("amabel_tram") and sky.job() == "tram", "she'd like a tram")
	for item: String in sky.WANTS.tram:
		factory.totals[item] = 50
	sky.use("table")
	for i in 3:
		sky.use("tie%d" % i)
	_check(story.has_flag("town:tram") and main._scene.playing(), "tied")
	main._scene._skip()
	_check(quests.can_deliver("amabel_tram") and quests.deliver("amabel_tram"), "and she's heard")
	await create_timer(0.8).timeout
	_check(tram.cars[0].visible and tram._stands[1].visible and not tram._stands[2].visible, "two stops")

	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	for high in 2:
		if high == 1:
			story.set_flag("town:high")
			await create_timer(0.8).timeout
		var whole: float = tram._round()
		var called := {}
		var last: Vector3 = tram.where(0.0)[0]
		var bumps := {}
		var t := 0.0
		while t < whole:
			t += 0.25
			var now: Array = tram.where(t)
			_check(now[0].distance_to(last) < 8.0, "no jumps, at %.1f: %.1f" % [t, now[0].distance_to(last)])
			last = now[0]
			if now[1] >= 0:
				called[now[1]] = true
			_check(now[0].distance_to(tram.where(t + whole / 2.0)[0]) > 3.0, "the two of them keep apart, at %.1f" % t)
			if fmod(t, 0.5) == 0.0:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = SphereShape3D.new()
				q.shape.radius = 0.95
				q.transform.origin = now[0] + Vector3(0, 1.0, 0)
				q.collision_mask = 1
				for hit: Dictionary in space.intersect_shape(q, 4):
					if not hit.collider is CharacterBody3D and not hit.collider in tram.cars and not hit.collider.has_meta("npc"):
						bumps[hit.collider] = now[0]
		_check(called.size() == 2 + high, "it calls everywhere: %s" % [called.keys()])
		_check(bumps.is_empty(), "it doesn't go through anything: %s" % [bumps])
	story.flags.erase("town:high")

	tram._clock = 1.0
	await create_timer(0.3).timeout
	var i: int = tram._at.find(0)
	_check(i >= 0 and tram.hint("car%d" % i).begins_with("E  Get in"), "one's in")
	tram.use("car%d" % i)
	_check(main.player.resting == "sit" and main.player.held() and tram.riding == i, "and so is she")
	tram._clock = tram.REST + 6.0
	await create_timer(0.3).timeout
	_check(main.player.global_position.y > 10.0, "up it goes")
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	tram._input(e)
	_check(tram.riding == i, "not in mid-air")
	tram._clock = tram._round() / 2.0 + 1.0
	await create_timer(0.3).timeout
	tram._input(e)
	await create_timer(0.3).timeout
	_check(tram.riding == -1 and main.player.resting == "" and main.player.global_position.distance_to(tram.STOPS[1]) < 3.0, "and out at the other end")

	var who: Node3D = main.build.settlers._here.linnea
	_check(tram.take(who, 0) and tram.take(who, 0) and tram.take(who, 0) and not tram.take(who, 0), "three seats besides hers")
	tram.put_out(who)
	_check(tram._aboard[0].is_empty(), "everybody out")

	# The dock, and the swans.
	var dock: Node3D = sky.dock
	_check(not dock.swans[0].visible and not dock._jetty.visible, "no dock yet")
	story.set_flag("town:rank4")
	_check(quests.accept("amabel_dock"), "somewhere to moor something")
	for item: String in sky.WANTS.dock:
		factory.totals[item] = 50
	sky.use("table")
	_check(story.has_flag("dock:made") and not sky.hint("table").begins_with("E"), "she'd like them read first")
	for k in 3:
		sky.use("paper%d" % k)
	sky.use("table")
	_check(story.has_flag("dock:hers"), "and hers")
	sky._put_out_the_dock()
	main._scene._skip()
	main.player.controls_locked = false
	_check(quests.can_deliver("amabel_dock") and dock.swans[0].visible, "moored")
	dock.use("0")
	await create_timer(0.3).timeout
	_check(dock.riding == 0 and main.player.held(), "in the swan")
	dock.swans[0].global_position = Vector3(30, 60, 30)
	await create_timer(0.1).timeout
	_check(dock.ashore() != "" and dock.riding == 0, "not from up there")
	dock.swans[0].global_position = Vector3(12, 1.6, -30)
	await create_timer(0.1).timeout
	_check(dock.ashore() == "" and dock.riding == -1 and not main.player.held(), "out on the grass")
	main.player.global_position = Vector3(80, 6, 40)
	await create_timer(0.5).timeout
	_check(dock.swans[0].global_position.distance_to(dock._home[0].origin) < 0.5, "and it's gone home")

	for f in _failures.slice(0, 12):
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
