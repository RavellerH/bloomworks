extends SceneTree
## Headless test for the night school: the bell that answers after dark, what the air remembers, the song in
## its order, the shawl, the candles, the ball, and a name in the register. And the echoes on the island.
## Run: godot --headless --path . -s res://tests/test_ever.gd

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
	var shops: Node = root.get_node("Shops")
	var g: Node = main.build.ever
	var words: GDScript = load("res://scripts/world/ever_words.gd")
	town.debug_clock_frozen = true
	_check(not quests.accept("orin_bell") and g.hint("bell") == "", "nothing answers till the school bell is mended")
	story.set_flag("bell_mended")
	_check(quests.accept("orin_bell"), "then Orin has something to ask")
	town.minutes = 1440.0 + 13.0 * 60.0
	g.use("bell")
	_check(not g.hint("bell").begins_with("E") and not g.going, "it wants the dark")
	town.minutes = 1440.0 + 21.0 * 60.0
	_check(g.hint("bell").begins_with("E"), "after dark it can be rung")
	story.set_flag("ever:in")
	g.raise()
	g.put(g.doorstep()[0], 0.0)
	g.wear(true)
	g.came()
	await create_timer(0.6).timeout
	_check(main.player.is_on_floor() and load("res://scripts/world/far_place.gd").at(main.player.global_position) == g, "she stands on the steps")
	for spot: String in g.STEPS:
		_check(words.ECHOES.has(spot) and g.hint("echo:" + spot) == "", "%s keeps still until she can ask" % spot)
		for who: Array in words.ECHOES[spot].who:
			_check(ResourceLoader.exists("res://assets/characters/npcs/%s.vrm" % who[0]), "%s: %s was there" % [spot, who[0]])
	g.mark("hello")
	g._learn()
	_check(story.has_flag("spell:echo"), "Echo")
	for spot: String in g.STEPS:
		g.use("echo:" + spot)
		_check(g.scene.playing(), "%s speaks" % spot)
		g.scene._skip()
		await create_timer(0.1).timeout
	_check(g.heard() == 5, "all five")
	g.use("book:1")
	_check(g._said_lines == 0, "the song doesn't start in the middle")
	for i in 4:
		g.use("book:%d" % i)
	_check(g.has("song") and story.has_flag("verse:evermere"), "it goes in order")
	await create_timer(2.0).timeout
	main.player.controls_locked = false
	main._page_panel._shade.visible = false
	g.use("loom")
	_check(not g.has("warp"), "the loom wants thread")
	for item: String in g.WARP:
		factory.add_items(item, g.WARP[item])
	g.use("loom")
	g.use("loom")
	_check(g.has("warp") and not g.has("shawl"), "and the ends of the lights")
	for i in 3:
		g.use("thread:%d" % i)
	g.use("loom")
	_check(g.has("shawl"), "woven")
	await create_timer(5.6).timeout
	_check(shops.has("wear:back:shawl") and main.player.wardrobe.look.back[0] == "shawl", "she's wearing it")
	_check(not g.hint("floor").begins_with("E"), "not dark enough to dance")
	for i in g._candles.size():
		g.use("candle:%d" % i)
	_check(g.has("beds") and story.has_flag("spell:nightfall") and g.hint("floor").begins_with("E"), "Nightfall, and the floor is ready")
	g.use("floor")
	_check(g._dancers.size() == 10, "ten of them")
	for i in 3:
		g.scene._skip()
		await create_timer(0.3).timeout
	_check(g.asking(), "she's asked to write her name")
	g._sign_it()
	_check(g.has("home") and shops.has("look:23") and quests.can_deliver("orin_bell"), "and it's hers")
	_check(g.target() == g.CHARTS, "one room more")
	g.use("chart")
	story.set_flag("star:letter")
	main._page_panel._shade.visible = false
	main.player.controls_locked = false
	g._choice = null
	g.use("person:ottoline")
	_check(g.has("told") and main.get_node("Talks").camera.active(), "a letter, rather late")

	var isle: GDScript = load("res://scripts/world/echo_spots.gd")
	for id: String in isle.ALL:
		var p: Vector3 = isle.ALL[id].at
		_check(Island.height(p.x, p.z) > -0.5, "%s is on dry land" % id)
		for other: String in isle.ALL:
			_check(other == id or Vector2(p.x, p.z).distance_to(Vector2(isle.ALL[other].at.x, isle.ALL[other].at.z)) > 6.0, "%s and %s are two places" % [id, other])

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
