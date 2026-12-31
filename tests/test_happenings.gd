extends SceneTree
## Headless test for the small things that go on in town: two a day and never on the same ground, there only at their
## hours and never in the rain, changed only while nobody's looking, and each of them can be joined in with.
## Run: godot --headless --path . -s res://tests/test_happenings.gd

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
	var town: Node = root.get_node("Town")
	var weather: Node = root.get_node("Weather")
	var view: Node = main.build.happenings
	town.debug_clock_frozen = true
	weather.debug_kind = "clear"
	var seen := {}
	for day in range(1, 61):
		var two: Array = view.today(day)
		_check(two.size() == 2 and view.ALL[two[0]].ground != view.ALL[two[1]].ground, "two on day %d, on ground of their own" % day)
		for id: String in two:
			seen[id] = true
	_check(seen.size() == view.ALL.size(), "all of them come round")

	view.set_process(false)
	for id: String in view.stages.keys():
		view.stages[id].free()
	view.stages.clear()
	for id: String in view.ALL:
		_check(view.raise(id), "there's room for the %s" % id)
		if not view.stages.has(id):
			continue
		var stage: Node = view.stages[id]
		_check(stage.folk.size() == view.ALL[id].people.size(), "somebody's at the %s" % id)
		if view.ALL[id].people[0][2] == "kneel":
			_check(stage.folk[0]._anim.get_animation("ual/Fixing_Kneeling").loop_mode == Animation.LOOP_LINEAR, "%s: down on the ground for as long as it takes" % id)
		_check(view.hint(id).begins_with("E  "), "%s says what one can do" % id)
		_check(stage.use(), "%s can be joined in with" % id)
		_check(not stage.use(), "%s: one thing at a time" % id)
		for k in 80:
			stage._process(0.2)
		if id == "apples":
			for apple: Node3D in stage._all:
				_check(Vector2(apple.position.x, apple.position.z - 0.55).length() < 0.2, "the apples are in the basket")
		else:
			_check(stage.use(), "%s can be done again" % id)
	for k in 5:
		view.stages.painter.use()
		for j in 12:
			view.stages.painter._process(0.2)
	_check(view.stages.painter.stars == 5 and not view.stages.painter.use(), "a sky has room for five stars")

	var day: int = town.day()
	while root.get_node("Festival").is_day(day) or root.get_node("Festival").is_day(day + 1) or not "bubbles" in view.today(day):
		day += 1
	town.minutes = (day - 1) * 1440.0 + 11.0 * 60.0
	_check(town.day() == day, "the day is set")
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	main.player.global_position = Vector3(-60, 6, 60)
	cam.global_position = Vector3(-60, 8, 64)
	view._look_round()
	_check(view.stages.has("bubbles") and view.stages.size() <= 2, "they're there at eleven")
	weather.debug_kind = "rain"
	for k in 60:
		await process_frame
	view._look_round()
	if weather.amount("rain") > 0.3:
		_check(view.stages.is_empty(), "and nobody stays out in the rain")
	weather.debug_kind = "clear"
	town.minutes = (day - 1) * 1440.0 + 23.0 * 60.0
	view._look_round()
	_check(view.stages.is_empty(), "nor at night")
	town.minutes = 15.5 * 60.0                               # who sat down while nobody was near is sitting when she comes
	view.set_process(false)
	main.player.global_position = Vector3(-60, 6, 60)
	for k in 40:
		await process_frame
	view.raise("cards")
	for k in 120:
		await process_frame
	main.player.global_position = view.ALL.cards.at + Vector3(0, 0.5, 5)
	for k in 60:
		await process_frame
	var late := Time.get_ticks_msec() + 10000                # by the clock: a busy computer draws more pictures than they have time to sit down in
	while Time.get_ticks_msec() < late and not view.stages.cards.folk.all(func(one: Node3D) -> bool: return one._sitting >= 0 and "Sit" in one._anim.current_animation):
		await process_frame
	for one: Node3D in view.stages.cards.folk:
		_check(one._sitting >= 0 and "Sit" in one._anim.current_animation, "the card players are on their stools: %s" % one._anim.current_animation)
	print("test_happenings: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	for f in _failures:
		print("  - ", f)
	quit(0 if _failures.is_empty() else 1)
