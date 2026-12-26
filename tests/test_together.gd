extends SceneTree
## Headless test for what each festival does together: there's one for all four, everybody can be gone round to by
## hand and with no clock on it, leaving off costs nothing, nobody's left holding anything, somebody's getting ready the
## day before, and it's talked about for some days.
## Run: godot --headless --path . -s res://tests/test_together.gd

var _failures: Array[String] = []
var main: Node
var G: Node
var town: Node
var festival: Node


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _to(day: int, hour: float) -> void:
	town.minutes = 1440.0 * (day - 1) + hour * 60.0
	await create_timer(1.2).timeout


func _go_round() -> int:
	var n := 0
	while G._going and not G._over and n < 60:
		n += 1
		var next := {}
		for mark in G._marks:
			if not mark.lit:
				next = mark
				break
		if not next.is_empty():
			var at: Vector3 = next.at
			main.player.global_position = town.PLAZA + at * (1.0 + 1.0 / at.length()) + Vector3(0, 0.1, 0)
		await create_timer(0.1).timeout
	return n


func _init() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	G = main.build.together
	var Together: GDScript = load("res://scripts/town/together.gd")
	var story: Node = root.get_node("StoryState")
	town = root.get_node("Town")
	festival = root.get_node("Festival")
	town.debug_clock_frozen = true
	story.set_flag("chapter_1")
	story.set_flag("festival_called", false)

	for kind: String in load("res://scripts/town/festivals.gd").ORDER:
		var about: Dictionary = Together.ALL.get(kind, {})
		_check(about.size() == 8 and about.shots.size() == 3 and about.two.size() == 2 and about.eve.size() == 2 and about.after.size() >= 5, "%s is whole" % kind)
		for two: Array in about.two:
			_check(town.NPCS.has(two[0]) and town.NPCS.has(two[1]), "%s: both of them are real" % kind)
		for id: String in about.after:
			_check(town.NPCS.has(id), "%s is somebody" % id)

	await _to(6, 11.0)
	_check(Together.eve() == "lantern" and G._eve != null, "the square's being got ready the day before")
	_check(town.scheduled("nettie")[0] == "eve:0" and Together.word("nettie") != "", "and somebody's at it (%s)" % [town.scheduled("nettie")])
	G.use("eve")
	await create_timer(2.8).timeout
	_check(G._garland.position.y > 2.9 and Together.hint("eve").begins_with("It'll"), "the garland goes up")

	for kind: Array in [["lantern", 7, 18.5], ["bloom", 12, 18.5], ["harvest", 17, 14.0], ["stars", 22, 20.0]]:
		await _to(kind[1], kind[2])
		_check(festival.kind() == kind[0] and G._made == kind[0], "%s is set out" % kind[0])
		_check(G._eve == null, "and what was lying about has gone")
		for npc in get_nodes_in_group("npc"):
			var at: Array = town.scheduled(npc.id)
			if str(at[0]).begins_with("fest:"):
				npc._route.clear()
				npc._place = at[0]
				npc.global_position = town.place(at[0])[0]
		main.player.global_position = town.PLAZA + Vector3(0, 0.1, 10.6)
		_check(G.hint("start").begins_with("E  "), "%s can be begun" % kind[0])
		G.use("start")
		_check(G._going and G._marks.size() >= 8, "%s: %d to go round to" % [kind[0], G._marks.size()])
		if kind[0] == "lantern":      # she thinks better of it
			main.player.global_position = town.PLAZA + Vector3(0, 0.1, 60)
			await create_timer(0.3).timeout
			_check(not G._going and not festival.still and not Together.done_today(), "she can walk off")
			_check(get_nodes_in_group("npc").all(func(n: Node) -> bool: return not n._posed), "and nobody's left standing there")
			main.player.global_position = town.PLAZA + Vector3(0, 0.1, 10.6)
			G.use("start")
		await _go_round()
		_check(G._over, "%s: everybody has been gone round to" % kind[0])
		var t := 0.0
		while not main._scene.playing() and t < 6.0:
			await create_timer(0.1).timeout
			t += 0.1
		_check(main._scene.playing() and Together.done_today(), "%s: and it happens" % kind[0])
		await create_timer(0.4).timeout
		main._scene._skip()
		await create_timer(0.6).timeout
		_check(not G._going and not festival.still, "%s: it's over" % kind[0])
		for npc in get_nodes_in_group("npc"):
			_check(not npc._posed and npc._bearing.held == "", "%s: %s isn't still holding something (%s, %s)" % [kind[0], npc.id, npc._bearing.held, npc._posed])
		_check(not G.hint("start").begins_with("E  "), "%s: once an evening" % kind[0])
	await _to(24, 11.0)
	_check(Together.word("orin") != "" and Together.word("vesper") == "", "it's talked about, by those who were in it")
	await _to(26, 13.0)
	var said: Dictionary = festival.to_save()
	festival.from_save({})
	_check(festival.together.is_empty(), "an old save has none of it")
	festival.from_save(said)
	_check(festival.together.size() == 4 and int(festival.together.stars[0]) == 22, "and it's kept")
	story.set_flag("festival_called")
	story.set_flag("chapter_6", false)
	_check(not Together.wanted(), "the evening of the story has its own")
	print("test_together: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
