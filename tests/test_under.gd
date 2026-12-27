extends SceneTree
## Headless test for the green country in the west: flying there, three stories about a ship, the book and the
## box, three stones, the evening, and coming home with a gown.
## Run: godot --headless --path . -s res://tests/test_under.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _scene(g: Node) -> void:
	for i in 80:
		if g.scene.playing():
			break
		await create_timer(0.1).timeout
	while g.scene.playing():
		g.scene._skip()
		await create_timer(0.1).timeout


func _talk(main: Node, g: Node, who: String) -> void:
	main.player.global_position = g._folk[who].global_position + Vector3(0, 0.1, 1.8)
	g.use("person:" + who)
	var talks: Node = main.get_node("Talks")
	_check(talks.camera.active(), "%s has something to say" % who)
	for i in 40:
		if not talks.camera.active():
			break
		var e := InputEventAction.new()
		e.action = "interact"
		e.pressed = true
		Input.parse_input_event(e)
		await create_timer(0.12).timeout
		e = InputEventAction.new()
		e.action = "interact"
		Input.parse_input_event(e)
		await create_timer(0.12).timeout
	_check(not talks.camera.active(), "and %s gets to the end of it" % who)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	var player: Node = main.player
	player.controls_locked = false
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var shops: Node = root.get_node("Shops")
	root.get_node("Town").debug_clock_frozen = true
	var g: Node = main.build.under
	var ride: Node = main.build.dragon
	var far: GDScript = load("res://scripts/world/far_place.gd")
	await process_frame
	_check(not quests.accept("rowan_cloud"), "Rowan hasn't noticed yet")
	ride.scoop()
	ride.move(Vector3(-1049, 120, 0), PI / 2.0)
	await create_timer(0.4).timeout
	_check(not g.going, "and there's nothing out there, till somebody has")
	story.set_flag("chapter_8")
	load("res://scripts/player/light_wings.gd").give(player)
	_check(quests.accept("rowan_cloud"), "Rowan has logged a cloud")
	ride.move(Vector3(-1049, 120, 0), PI / 2.0)
	for i in 60:
		await create_timer(0.1).timeout
		if g.scene.playing():
			break
	_check(g.has("in") and far.at(player.global_position) == g, "west of the west")
	await _scene(g)
	await create_timer(2.0).timeout
	for i in g.TOWERS.size():
		_check(g.foot_of(i).y < g.ground(g.TOWERS[i][0], g.TOWERS[i][1]), "tower %d stands on something" % i)
	ride.move(g.middle + Vector3(0, -20, 0), 0.0)
	await create_timer(0.2).timeout
	_check(ride.where().y > g.middle.y + 3.0, "she stays out of the ground")
	ride.move(g.middle + g.HOME + Vector3(-2, 9, 6), 0.0)
	_check(ride.room(ride.where()) == "", "there's room for her")
	ride.land()
	await create_timer(3.0).timeout
	_check(ride.state == "down" and not player.held(), "down, by the tree")
	await _talk(main, g, "fenna")
	_check(not g.has("fenna"), "Maelis first")
	_check(not g.hint("front").begins_with("E"), "nobody's asked")
	for who: String in ["maelis", "tavren", "fenna", "maelis"]:
		await _talk(main, g, who)
	g.use("front")
	_check(g.has("asked") and not g.asking() and not g.hint("front").begins_with("E"), "nobody's looked, though")
	for what: String in g.SEEN:
		_check(g.clue().contains("/3") and g.target().is_equal_approx(g.aboard(g.SEEN[what][0] + Vector3(0, 1.4, 0))), "%s is next" % what)
		player.global_position = g.middle + g.aboard(g.SEEN[what][0] + Vector3(-1.6, 0.4, 0))
		player.velocity = Vector3.ZERO
		await create_timer(0.5).timeout
		_check(player.is_on_floor(), "one can stand by the %s" % what)
		g.use("look:" + what)
	_check(g.looked() == 3 and g.hint("front").begins_with("E"), "three things seen")
	for i in [0, 1]:
		g.use("front")
		_check(g.asking(), "what does she think?")
		g._choice.get_parent().queue_free()
		g._choice = null
		player.controls_locked = false
		g._guess(i)
		_check(not g.has("hold"), "it doesn't fit what she saw")
	player.global_position = g.middle + g.aboard(Vector3(-20, 0.4, 0))
	await create_timer(0.6).timeout
	_check(player.is_on_floor() and g.underfoot(player.global_position) == "wood", "one can walk along her")
	g.use("front")
	g._choice.get_parent().queue_free()
	g._choice = null
	player.controls_locked = false
	g._guess(2)
	await _scene(g)
	_check(g.has("hold") and g.has("worked") and not g._door.visible, "in")
	g.use("boxes")
	_check(not g.has("box"), "the book first")
	g.use("log")
	main._page_panel._shade.visible = false
	player.controls_locked = false
	g.use("boxes")
	_check(g.has("box"), "one of them says Halla")
	await _talk(main, g, "maelis")
	await _scene(g)
	_check(g.has("given"), "she hung them up, and stayed to supper")
	await create_timer(0.3).timeout
	await _talk(main, g, "maelis")
	_check(g.has("told") and g.hint("stone:flat").begins_with("E"), "good morning to the stones")
	for which: String in ["flat", "thin"]:
		player.global_position = g.middle + g.stone_at(which) + Vector3(-1.6, 0.4, -1.6)
		player.velocity = Vector3.ZERO
		await create_timer(0.6).timeout
		_check(player.is_on_floor(), "one can stand by the %s one" % which)
		g.use("stone:" + which)
		await _scene(g)
		await create_timer(0.3).timeout
		_check(g.has("stone:" + which) and player._model.visible, "%s says good morning" % which)
	player.global_position = g.middle + Vector3(g.WARM.x, g.top_of(0).y - 3.0, g.WARM.z)
	player.velocity = Vector3.ZERO
	await create_timer(4.5).timeout
	_check(g.here().y > g.top_of(1).y + 3.0, "the leaves take her up")
	ride.scoop()
	ride.move(g.middle + g.ring_at().origin + Vector3(2, 0, 14), 0.0)
	for i in 50:
		await create_timer(0.1).timeout
		if g.scene.playing():
			break
	await _scene(g)
	_check(g.has("stone:ring") and g.awake() == 3 and not ride.mount.led, "it only listens if you go through it")
	ride.move(g.middle + g.HOME + Vector3(-2, 9, 6), 0.0)
	ride.land()
	await create_timer(3.0).timeout
	await _talk(main, g, "maelis")
	await _scene(g)
	await create_timer(0.4).timeout
	_check(g.asking() and g._late == 1.0, "what does one say?")
	g._choice.get_parent().queue_free()
	g._choice = null
	player.controls_locked = false
	g._send(1)
	await _scene(g)
	await create_timer(2.0).timeout
	_check(g.has("home") and story.has_flag("under_home") and shops.has("look:26") and quests.can_deliver("rowan_cloud"), "somebody lit a lamp")
	_check(g._crowd.is_empty(), "and they've all gone in to supper")
	for who: String in ["maelis", "tavren", "fenna"]:
		await _talk(main, g, who)
	player.global_position = g.middle + Vector3(g.gorge(-20.0), 0.2, -20.0)
	await create_timer(0.3).timeout
	_check(ride.state == "ridden", "nobody gets wet feet")
	ride.move(g.middle + Vector3(0, 100, g.OUT + 20.0), 0.0)
	await create_timer(1.6).timeout
	_check(far.at(player.global_position) == null and ride.state == "ridden" and not g.visible, "and home")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
