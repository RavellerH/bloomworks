extends SceneTree
## Headless test for the soup on the step: everybody's piece of it, in any order, and the table afterwards.
## Run: godot --headless --path . -s res://tests/test_supper.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _world() -> Node:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	root.get_node("Town").debug_clock_frozen = true
	main.playing = true
	main.player.controls_locked = false
	return main


func _init() -> void:
	var main: Node = await _world()
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var supper: Node = main.build.supper
	var from := Vector3.ZERO
	town.minutes = 1440.0 + 18.0 * 60.0
	for id: String in supper.WHO:
		town.spoke(id)
	_check(supper.word("barnaby") == "", "not before the fountain runs")
	for flag in ["first_potion_brewed", "pim_delivery_done", "fountain_fixed"]:
		story.set_flag(flag)
	_check(supper.word("barnaby") == "ask" and supper.word("sorrel") == "", "then Barnaby asks, and nobody else")
	supper.heard("barnaby")
	_check(quests.is_active("barnaby_soup") and not quests.can_deliver("barnaby_soup"), "it is a request")
	_check(supper.word("barnaby") == "" and supper.target(from) == supper.step_at(), "and the way leads to the step")
	supper.use("step")
	for i in 40:
		await create_timer(0.1).timeout
		if supper.has("step"):
			break
	_check(supper.has("step"), "the bowl is put down")
	for id: String in ["fennick", "sorrel", "barnaby"]:
		_check(supper.word(id) == "piece" and not supper.lines(id).is_empty(), "%s has a piece of it" % id)
		_check(supper.target(from) != Vector3.INF and supper.clue() != "", "there is somewhere to go")
		supper.heard(id)
		_check(supper.word(id) == "", "%s says it once" % id)
	_check(supper.target(from).distance_to(town._in_shop("inn", supper.CHAIR.x, supper.CHAIR.y)) < 0.1, "to the chair")
	supper.use("chair")
	_check(supper.has("box") and supper.word("barnaby") == "told", "what's under the chair is Barnaby's to tell")
	supper.heard("barnaby")
	for id: String in ["sorrel", "fennick"]:
		_check(supper.word(id) == "carry", "and %s ought to hear it" % id)
		supper.heard(id)
	_check(supper.clue().contains("supper"), "then there's supper")
	supper._refresh()
	_check(supper._table.collision_layer == 2, "at the table")
	var shots: Array = supper.shots()
	_check(shots.size() >= 10 and shots.all(func(s: Dictionary) -> bool: return s.text.length() * 0.035 < s.time), "every line can be read in its time")
	supper._seat_them()
	_check(supper.WHO.all(func(id: String) -> bool: return supper.at_table(id)), "everybody comes")
	supper._after()
	_check(quests.can_deliver("barnaby_soup") and not supper.sitting, "and it's done")
	_check(supper.WHO.all(func(id: String) -> bool: return supper.word(id) == ""), "nobody goes on about it")
	town.minutes = town.day() * 1440.0 + 20.0 * 60.0
	_check(supper.at_table("sorrel"), "they stay a while")
	town.minutes += 1440.0
	var evenings := 0
	for i in 6:
		evenings += int(supper.at_table("sorrel"))
		town.minutes += 1440.0
	_check(evenings == 2, "and every third evening they sit down again")
	_check(not supper.at_table("pim"), "only the three of them")
	_check(supper._warmers.visible, "and it's warm under the benches")
	_finish()
