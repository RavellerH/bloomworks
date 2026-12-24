extends SceneTree
## Headless test for the garden behind the stillroom: it can be got into only when asked, every herb wakes
## in its own way, the spring spreads and is counted, the stag carries her, and it all is remembered.
## Run: godot --headless --path . -s res://tests/test_still.gd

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
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var factory: Node = root.get_node("Factory")
	var g: Node = main.build.still
	var words: GDScript = load("res://scripts/world/still_words.gd")
	_check(not g.open() and g.hint("cupboard") != "" and not g.made, "shut till Sorrel asks")
	for n in [1, 2, 3]:
		story.set_flag("chapter_%d" % n)
	_check(quests.accept("sorrel_stillroom") and g.open(), "she asks after the third chapter")
	story.set_flag("still:in")
	story.set_flag("still:hello")
	g.raise()
	g.put(g.doorstep()[0], 0.0)
	g.wear(true)
	g.came()
	await create_timer(0.6).timeout
	var place: GDScript = load("res://scripts/world/far_place.gd")
	_check(place.at(main.player.global_position) == g and main.player.is_on_floor(), "she stands in it")
	_check(not load("res://scripts/world/mirrormere.gd").within(main.player.global_position) and not load("res://scripts/world/hollow.gd").within(main.player.global_position), "and nowhere else")
	_check(g.underfoot(main.player.global_position) == "snow", "on snow")
	for herb: String in g.BEDS:
		var at: Vector3 = g.bed(herb)
		_check(words.HERBS.has(herb) and g._figures.has(herb) and Vector2(at.x, at.z).length() < g.WALL - 6.0, "%s has a bed" % herb)
		for other: String in g.BEDS:
			_check(other == herb or at.distance_to(g.bed(other)) > 7.0, "%s has room beside %s" % [herb, other])
	var short: String = g.clue()
	g.use("herb:sage")
	_check(not g.has("sage"), "sage wants its potions")
	for item: String in g.POUR:
		factory.add_items(item, g.POUR[item])
	g.use("herb:sage")
	_check(g.has("sage") and int(factory.totals.get("dew_tonic", 0)) == 0, "and drinks them")
	g._graced("curtsy")
	_check(not g.has("elder"), "a curtsy from here doesn't count")
	main.player.global_position = g.middle + g.bed("elder") + Vector3(4, 0.5, 0)
	g._graced("curtsy")
	for i in 3:
		g._sparked(g._lamps[i][1].global_position, "attack", Color.WHITE)
	for i in g.MINT_RUN.size():
		g._chase()
	await create_timer(1.6).timeout
	_check(g.has("elder") and g.has("mugwort") and g.has("mint"), "elder, mugwort and mint")
	_check(not story.has_flag("still:up"), "not all of them yet")
	for herb: String in g.HERB_ORDER:
		g._wake(herb)
	_check(g.woken() == 8 and story.has_flag("still:up") and g.clue() != short, "eight are up")
	_check(g.hint("herb:rue") != "" and not g.has("rue"), "and one isn't")
	g._rouse()
	g.scene._skip()
	await create_timer(0.3).timeout
	g.use("stag")
	_check(g._stag.ridden and main.player.resting == "sit", "she rides")
	g._all_green()
	await create_timer(4.0).timeout
	_check(g._how_green() > 0.95, "green to the walls (%.2f)" % g._how_green())
	g._stag.get_off(main.player.global_position + Vector3(1.5, 0.2, 0))
	_check(not g._stag.ridden and main.player.resting == "", "and gets down")
	g.use("herb:rue")
	g.scene._skip()
	await create_timer(0.3).timeout
	_check(g.has("rue_told") and quests.clue("sorrel_stillroom").contains("Sorrel"), "somebody has to be told")
	g.mark("met")
	g._seat_her()
	for what: String in words.CARES:
		_check(g.hint("care:" + what) != "", "%s can be done" % what)
		g._care(what)
	await create_timer(5.4).timeout
	g.scene._skip()
	await create_timer(0.4).timeout
	_check(g.has("home") and g.has("rue") and g._dawn > 0.0, "morning")
	_check(root.get_node("Shops").owned.has("look:22") and load("res://scripts/player/wardrobe.gd").LOOKS[22][0] == "The Stillroom Gown", "the gown is hers")
	_check(quests.can_deliver("sorrel_stillroom"), "and Sorrel can be told")
	g.leave()
	await create_timer(1.6).timeout
	_check(place.at(main.player.global_position) == null and not g.visible, "and home through the cupboard")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
