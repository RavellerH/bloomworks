extends SceneTree
## Headless test for the place where the stars came down: asking the old dragon, riding and landing her, the
## three things she remembers, the nest, the wings, the lamp and the leap. And calling her afterwards.
## Run: godot --headless --path . -s res://tests/test_star.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _skip(g: Node) -> void:
	while g.scene.playing():
		g.scene._skip()
		await create_timer(0.1).timeout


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
	var town: Node = root.get_node("Town")
	town.debug_clock_frozen = true
	var g: Node = main.build.star
	var ride: Node = main.build.dragon
	var words: GDScript = load("res://scripts/world/star_words.gd")
	var far: GDScript = load("res://scripts/world/far_place.gd")
	var island: GDScript = load("res://scripts/world/island.gd")
	await process_frame
	_check(not quests.accept("moira_star") and g._ask.collision_layer == 0, "she sleeps till there's a reason to ask")
	story.set_flag("chapter_7")
	story.set_flag("chapter_8")
	story.set_flag("ever_home")
	_check(quests.accept("moira_star"), "Moira has something to ask")
	await process_frame
	await process_frame
	_check(g._ask.collision_layer == 2 and g.hint("ask").begins_with("E"), "and so has she")
	player.global_position = g._ask.global_position + Vector3(0, 0.5, 0)      # she goes home if nobody is near
	g.use("ask")
	_check(g.scene.playing() and g.has("asked"), "she dreams")
	await _skip(g)
	_check(ride.state == "ridden" and player.held() and load("res://scripts/world/frostpeak.gd").dragon_body.visible, "she's up, and she's holding the island as well")
	ride.move(town.PLAZA + Vector3(0, 12, 0), 0.0)
	_check(ride.room(ride.where()) != "", "not in the town")
	ride.move(Vector3(0, ride.CEILING + 10.0, 0), 0.0)
	for i in 40:
		await create_timer(0.1).timeout
		if g.scene.playing():
			break
	_check(g.has("in") and far.at(player.global_position) == g, "over the top of the sky")
	await _skip(g)
	await create_timer(2.6).timeout
	ride.move(g.middle + Vector3(0, 60, 200), 0.0)
	await create_timer(0.3).timeout
	_check(g.has("storm"), "through the weather")
	_check(g.a_light() == "", "nothing to land on, there")

	for which: String in g.ORDER:
		_check(g.next_light() == which, "%s comes next" % which)
		ride.move(g.middle + g.LIGHTS[which] + Vector3(0, 20, 10), 0.0)
		_check(g.a_light() == which, "%s is near enough" % which)
		g.arrive(which)
		for i in 80:
			await create_timer(0.1).timeout
			if g.scene.playing():
				break
		_check(g._then_at == which and not player._model.visible, "%s: from the inside" % which)
		await _skip(g)
		if which == "song":
			for r in g.ROUNDS.size():
				while not g._listening:
					await create_timer(0.1).timeout
				if r == 0:
					g.answer(0)
					_check(g._given == 0 and not g._listening, "a wrong note only begins it again")
					while not g._listening:
						await create_timer(0.1).timeout
				for note: int in g.ROUNDS[r]:
					g.answer(note)
			for i in 60:
				await create_timer(0.1).timeout
				if g.scene.playing():
					break
			await _skip(g)
		elif which == "down":
			await create_timer(1.8).timeout
			ride.move(g.middle + g.FIRE + Vector3(0, 30, 10), 0.0)
			for i in 60:
				await create_timer(0.1).timeout
				if g.scene.playing():
					break
			await _skip(g)
		else:
			await create_timer(1.8).timeout
			g._heave = 0.999
			Input.action_press("jump")
			for i in 40:
				await create_timer(0.1).timeout
				if g._then_at == "held":
					break
			Input.action_release("jump")
			for i in 60:
				await create_timer(0.1).timeout
				await _skip(g)
				if g._then_at == "promised":
					break
			_check(g._then_at == "promised" and g.clue().begins_with("Press Space"), "they promise her, and they wait")
			await create_timer(0.3).timeout
			Input.action_press("jump")
			await create_timer(0.2).timeout
			Input.action_release("jump")
			_check(g._then_at == "answered", "she says good evening back")
			await _skip(g)
		await create_timer(3.2).timeout
		_check(g.has(which) and ride.state == "ridden" and player._model.visible and not player.controls_locked, "%s: and back" % which)

	ride.move(g.middle + g.on_nest(g.BED) + Vector3(0, 18, 0), 0.0)
	_check(g.a_light() == "nest", "the middle of it")
	g.arrive("nest")
	for i in 80:
		await create_timer(0.1).timeout
		if g.scene.playing():
			break
	await _skip(g)
	_check(g.asking() and ride.state == "down" and not player.held(), "empty, and she's asked about it")
	g._choice.get_parent().queue_free()
	g._choice = null
	player.controls_locked = false
	_check(g.hint("saucer") == "A saucer" and not g.hint("seats").begins_with("E  ") and g.hint("lamp") == "", "one thing after another")
	for tag: String in ["shoes", "saucer"]:
		g.use(tag)
		main._page_panel._shade.visible = false
		player.controls_locked = false
	_check(g.has("letter") and words.SINGERS.size() == 11, "a letter, from eleven of them")
	for who: Array in words.SINGERS:
		_check(ResourceLoader.exists("res://assets/characters/npcs/%s.vrm" % who[0]), "%s was there" % who[0])
	g.use("seats")
	await _skip(g)
	_check(story.has_flag("spell:wing") and player.wings != null, "wings")
	player.global_position = g.middle + g.NEST + g.RISES[0][0] + Vector3(0, 3, 0)
	await create_timer(1.5).timeout
	_check(g.here().y > g.NEST.y + 10.0, "the water takes her up")
	player.global_position = g.middle + g.NEST + Vector3(0, 40, 20)
	player.velocity = Vector3.ZERO
	await create_timer(1.0).timeout
	_check(player.velocity.y > -2.0, "and the air lets her down slowly")
	player.global_position = g.middle + Vector3(0, -20, 100)
	await create_timer(0.3).timeout
	_check(ride.state == "ridden", "and there's always somebody under her")
	ride._let_go(g.middle + g.NEST + g.LAMP + Vector3(1.5, 0.3, 1.5))
	ride.state = "down"
	await create_timer(0.5).timeout
	_check(player.is_on_floor(), "there's room by the lamp")
	g.use("lamp")
	await _skip(g)
	_check(g.has("lit") and not g.has("home"), "lit")
	player.global_position += Vector3(16, 0, 0)
	await create_timer(0.3).timeout
	_check(g._leapt and g.scene.playing(), "she's caught")
	await _skip(g)
	_check(g.has("home") and story.has_flag("spell:call") and shops.has("look:24") and quests.can_deliver("moira_star"), "home, with a coat")

	ride.vanish()
	g.wear(false)
	player.global_position = Vector3(-60, island.height(-60, 60) + 0.3, 60)
	await create_timer(1.5).timeout
	_check(load("res://scripts/world/frostpeak.gd").dragon_body.visible, "she's where she always was")
	player.global_position = town.PLAZA + Vector3(4, 0.3, 4)
	ride.come()
	_check(ride.state == "home", "she won't come into the town")
	player.global_position = Vector3(-60, island.height(-60, 60) + 0.3, 60)
	ride.come()
	_check(ride.state == "busy", "anywhere else, she will")
	await create_timer(8.0).timeout
	_check(ride.state == "down" and ride.where().distance_to(player.global_position) < 45.0, "and lies down near by")
	ride.board()
	_check(ride.state == "ridden", "and off they go")
	ride.vanish()
	_check(not player.held() and player.aloft == 0.0, "and she's put down again")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
