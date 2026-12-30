extends SceneTree
## Headless test for the Plaza milestone: what each load puts up, who's there and when, that it's cleared for a
## festival, the hand of cards, the telescope, the song, and the scenes that show it.
## Run: godot --headless --path . -s res://tests/test_plaza.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var story: Node = root.get_node("StoryState")
	var town: Node = root.get_node("Town")
	var stones: Node = root.get_node("Milestones")
	var festival: Node = root.get_node("Festival")
	var life: Script = load("res://scripts/town/plaza_life.gd")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	main.playing = true
	town.debug_clock_frozen = true
	town.minutes = 1440.0 * 2 + 17.2 * 60.0
	var plaza: Node3D = main.build.plaza
	_check(plaza._things.is_empty() and not life.out() and town.scheduled("pim")[0] == "front:cafe", "nothing's there at first")
	_check(main._town_view.plaza_strings.visible, "the old strings hang over it")

	var counts := [1, 3, 4, 4, 5]
	for n in range(1, 6):
		stones.level["plaza"] = n
		stones.changed.emit()
		_check(plaza._things.size() == counts[n - 1], "load %d puts up what it should: %s" % [n, plaza._things.keys()])
	_check(plaza._seats.size() == 7 and plaza.lanterns.size() == 20, "seven chairs, and the twenty lanterns that were brought")
	_check(not main._town_view.plaza_strings.visible, "the old strings make room for them")

	_check(town.scheduled("pim")[0] == "pz:host" and town.scheduled("isolde")[0] == "pz:tea1", "Pim pours, and the mayor has come")
	_check("tea table" in town.whereabouts("pim"), "and one can ask where Pim is")
	var spots := {}
	for h in range(0, 48):
		town.minutes = 1440.0 * 2 + h * 30.0 + 1.0
		var taken := {}
		for id: String in life.HOURS:
			var now: Array = town.scheduled(id)
			if now[0].begins_with("pz:"):
				_check(not taken.has(now[0]), "%s and %s are both at %s at %.1f" % [id, taken.get(now[0]), now[0], h * 0.5])
				taken[now[0]] = id
				spots[now[0]] = true
			for one: Array in life.HOURS[id]:
				_check(one[0] < one[1] and one[4] >= 1 and one[4] <= 5, "%s has proper hours" % id)
	for need: String in ["pz:host", "pz:tea1", "pz:a1", "pz:b1", "pz:look", "pz:mast", "pz:dance0", "pz:hear0"]:
		_check(spots.has(need), "%s is used by somebody in a day" % need)
	for need: String in spots:
		var at: Array = town.place(need)
		_check(at[0].distance_to(town.PLAZA) < 18.0 and absf(at[1].length() - 1.0) < 0.01, "%s is on the plaza" % need)
	_check(life.at("tea0") == "" and life.at("a0") == "", "one chair at each table is always hers")

	var day := 2
	while not festival.is_day(day):
		day += 1
	town.minutes = 1440.0 * (day - 1) + 17.2 * 60.0
	if festival.hanging():
		plaza._mind()
		_check(not life.out() and not plaza._things.tea.visible and not town.scheduled("pim")[0].begins_with("pz"), "it's cleared for a festival")
		_check(plaza._things.tea.find_children("*", "StaticBody3D", true, false).all(func(b: StaticBody3D) -> bool: return b.collision_layer == 0), "and nobody walks into it")
	var plain := 2
	while festival.is_day(plain) or load("res://scripts/town/count_day.gd").which(plain) != "":
		plain += 1
	town.minutes = 1440.0 * (plain - 1) + 12.0 * 60.0
	plaza._mind()
	_check(plaza._things.tea.visible and not plaza.lit, "it's back the day after, and by day the lanterns are out")
	town.minutes = 1440.0 * (plain - 1) + 17.0 * 60.0
	plaza._mind()
	_check(not plaza.lit and plaza.hint("mast") == "E  Light the lanterns", "she may light them")
	plaza.use("mast")
	_check(plaza.lit, "and does")
	plaza.lit = false
	town.minutes = 1440.0 * (plain - 1) + 19.1 * 60.0
	plaza._mind()
	_check(plaza.lit, "if she doesn't, somebody else has")

	for what: String in ["tea", "tea1", "a", "a1", "b", "scope", "mast", "stage"]:
		_check(plaza.hint(what) != "", "%s says what it's for" % what)
	plaza.use("tea")
	_check(main.player.resting == "sit", "she sits down to tea")
	main.player.stand_up()

	var cards: CanvasLayer = plaza.cards
	for who: String in cards.TALK:
		_check(cards.TALK[who].all(func(hand: Array) -> bool: return hand.size() == 4), "%s has something to say with every pair" % who)
	for id: String in life.HOURS:
		for one: Array in life.HOURS[id]:
			if one[2] in ["a1", "b1"]:
				_check(cards.TALK.has(id), "%s can play" % id)
	for item: String in cards.PAIRS:
		_check(root.get_node("Factory").ITEMS.has(item), "%s is on a card" % item)
	var before := int(town.friendship.get("marlow", 0))
	cards.open("marlow", null)
	Engine.time_scale = 12.0
	for k in 60:
		if cards.pairs == 4:
			break
		if cards.hers and not cards._busy:
			var left: Array = range(8).filter(func(i: int) -> bool: return not i in cards._done)
			var first: int = left[0]
			cards.turn(first)
			cards.turn(left.filter(func(i: int) -> bool: return i != first and cards._deck[i] == cards._deck[first])[0])
		await create_timer(1.0).timeout
	_check(cards.pairs == 4, "a hand of cards comes to an end")
	_check(int(town.friendship.get("marlow", 0)) >= before, "and Marlow's glad of it")
	cards.close()
	_check(not main.player.controls_locked, "she can walk away from it")

	plaza.use("scope")
	_check(plaza.scope.is_open() and main.player.controls_locked, "she looks through the telescope")
	for n in 4:
		plaza.scope.show_view(n)
		_check(plaza.scope.eye(n)[0].distance_to(plaza.scope.eye(n)[1]) > 10.0, "view %d is of something" % n)
	plaza.scope.close()
	_check(not main.player.controls_locked and main.player.camera.current, "and steps back")

	plaza.use("stage")
	_check(plaza._song > 0.0 and life.called.size() <= 6, "the harp plays")
	for id: String in life.called:
		_check(town.scheduled(id) == ["pz:dance%d" % life.called[id], "dance"], "%s comes to dance" % id)
	plaza._song = 0.01
	await create_timer(1.0).timeout
	_check(life.called.is_empty(), "and goes home after")

	plaza._to_show.clear()
	for n in range(1, 6):
		plaza.film(n)
		_check(main._scene.playing() and not life.cast.is_empty(), "scene %d plays, with people in it" % n)
		var long := 0.0
		for shot: Dictionary in main._scene._shots:
			long += shot.time
		_check(long >= 5.0 and long <= (40.0 if n == 5 else 8.0), "scene %d is as long as it should be (%.0f s)" % [n, long])
		main._scene._skip()
		await process_frame
		_check(life.cast.is_empty() and main.get_node("DayNight").recall < 0.0 and not main.player.controls_locked, "and leaves everything as it was")
	Engine.time_scale = 1.0

	stones.level.clear()
	stones.changed.emit()
	await process_frame
	_check(plaza._things.is_empty() and plaza.lanterns.is_empty() and main._town_view.plaza_strings.visible, "another game begins with an empty plaza")

	main.free()
	await process_frame
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "%d failures" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
