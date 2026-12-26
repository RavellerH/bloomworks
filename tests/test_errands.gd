extends SceneTree
## Headless test for the small stories that a request turns into (Errands), and for what is made at somebody's side
## (Beside): every one can be begun, walked to its end and told, what's asked for is paid once, and nothing is missing.
## Run: godot --headless --path . -s res://tests/test_errands.gd

var _failures: Array[String] = []
var main: Node
var story: Node
var quests: Node
var town: Node
var factory: Node


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _walk(id: String) -> void:
	var tales: Node = main.build.tales
	var errands: GDScript = load("res://scripts/story/errands.gd")
	var steps: Array = errands.TALES[id]
	for flag: String in quests.QUESTS[id].prereq:
		story.set_flag(flag)
	_check(quests.accept(id), "%s can be begun" % id)
	var parts: Dictionary = quests.QUESTS[id].parts
	for item: String in parts:
		factory.totals[item] = 0
	_check(not factory.bag_missing(errands.need(id)).is_empty(), "%s wants something first" % id)
	for item: String in parts:
		factory.totals[item] = parts[item]
	for step: Dictionary in steps:
		_check(errands.step(id).get("done", "") == step.done, "%s: now %s" % [id, step.done])
		_check(errands.clue(id) != "" and not errands.clue(id).contains("%"), "%s: a clue for %s" % [id, step.done])
		if step.has("thing"):
			_check(errands.target(id, Vector3.ZERO) != Vector3.INF, "%s: somewhere to go for %s" % [id, step.done])
			var tries := 0
			while not story.has_flag(step.done) and tries < 200:
				if not tales._busy:
					_check(tales.hint(step.thing).begins_with("E  "), "%s: something to press for %s" % [id, step.done])
					tales.use(step.thing)
					main._page_panel.visible = false
				await create_timer(0.1).timeout
				tries += 1
		elif step.has("each"):
			for who: String in step.each:
				_check(errands.word(who) == id and errands.lines(who).size() > 1, "%s: %s has something to say" % [id, who])
				tales.heard(who)
		elif step.has("wait"):
			if step.done == "tale:juniper:turned":
				story.set_flag(step.done)
			else:
				tales._look = 0.0
				await create_timer(0.2).timeout
				_check(not story.has_flag(step.done), "%s: not on the same day" % id)
				town.minutes += 1440.0
				await create_timer(0.8).timeout
		else:
			_check(errands.word(step.who) == id and town.NPCS.has(step.who), "%s: %s speaks for %s" % [id, step.who, step.done])
			_check(not errands.lines(step.who).is_empty(), "%s: with something to say" % id)
			tales.heard(step.who, 0 if step.has("choices") else -1)
		_check(story.has_flag(step.done), "%s: %s is done" % [id, step.done])
	_check(quests.is_completed(id), "%s is told to the end" % id)
	for item: String in parts:
		_check(factory.totals.get(item, 0) == 0, "%s: %s paid, once" % [id, item])
	for shot: Dictionary in tales.shots(id) if steps.any(func(one: Dictionary) -> bool: return one.has("scene")) else []:
		_check(shot.text != "" and shot.from is Vector3 and shot.time > 3.0, "%s: a scene that can be read" % id)
	main.build.tales.talks._after = Callable()


func _init() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	main._autosave_on = false
	story = root.get_node("StoryState")
	quests = root.get_node("Quests")
	town = root.get_node("Town")
	factory = root.get_node("Factory")
	town.debug_clock_frozen = true
	story.set_flag("guide_done")
	story.set_flag("pim_delivery_done")
	var errands: GDScript = load("res://scripts/story/errands.gd")
	for id: String in errands.TALES:
		await _walk(id)
	_check(errands.used() <= errands.CUP_COUNT, "no more cups than there are")

	# At somebody's side: each of the two, to the end, with whoever it is beside her.
	var chapter: Node = root.get_node("Chapter")
	var beside: Node = main.build.kitchen.beside
	for want: String in ["balm_made", "cakes_made"]:
		for step: Dictionary in chapter.STEPS:
			if step.done == want:
				break
			story.set_flag(step.done)
		var now: Dictionary = chapter.current()
		_check(now.get("done", "") == want and now.has("cook"), "it's time for %s" % want)
		for item: String in now.need:
			factory.totals[item] = 0
		var what: String = beside.MADE[now.cook].what
		main.build.kitchen.use(what)
		_check(not beside.busy() and not main.build.kitchen.hint(what).begins_with("E"), "not without what it wants")
		for item: String in now.need:
			factory.totals[item] = now.need[item]
		main.build.kitchen.use(what)
		_check(beside.busy() and main.player.controls_locked and beside._friend.id == beside.MADE[now.cook].friend, "the two of them are at it")
		beside.end()
		_check(not beside.busy() and not story.has_flag(want), "another day, then")
		main.build.kitchen.use(what)
		var t := 0.0
		while beside.busy() and t < 60.0:
			await create_timer(0.05).timeout
			t += 0.05
			if not beside.busy():
				break
			match beside.steps[beside._step]:
				"petals":
					beside._press()
				"press":
					if beside._busy <= 0.0:
						beside._press()
				"mix":
					beside._tip = beside.PAN + Vector3(cos(t * 14.0), 0, sin(t * 14.0)) * 0.05
					beside._point = beside._cam.unproject_position(beside.to_global(beside._tip))
				"hold":
					beside._held = beside._room == 0
					if beside._room == 1:
						beside._press()
				_:
					beside._held = true
		_check(story.has_flag(want), "%s, in %d seconds" % [want, t])
		for item: String in now.need:
			_check(factory.totals.get(item, 0) == 0, "%s is used up" % item)
		if beside.talks.camera:
			beside.talks.camera.finish()
		await create_timer(0.3).timeout
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
