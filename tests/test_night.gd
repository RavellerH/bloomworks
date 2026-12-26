extends SceneTree
## Headless test for the hours when Moonwell sleeps: everybody has a bed and hours of their own, the windows
## know it, and nobody who is needed at night is out of reach.
## Run: godot --headless --path . -s res://tests/test_night.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _npc(id: String) -> Node3D:
	for n: Node3D in get_nodes_in_group("npc"):
		if n.id == id:
			return n
	return null


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var night: GDScript = load("res://scripts/town/night.gd")
	town.debug_clock_frozen = true
	story.set_flag("chapter_8")

	for id: String in town.NPCS:
		_check(night.HOURS.has(id) and night.WORDS.has(id), "%s has hours and words" % id)
		var slept := 0
		var up_at_noonish := false
		for q in 96:
			town.minutes = 1440.0 * 7 + q * 15.0
			var now: Array = town.scheduled(id)
			slept += 1 if now[1] == "sleep" else 0
			up_at_noonish = up_at_noonish or (q == 56 and now[1] != "sleep")
		_check(slept >= 20 and slept <= 48, "%s sleeps five to twelve hours: %.1f" % [id, slept / 4.0])
		_check(up_at_noonish, "%s is up in the afternoon" % id)

	town.minutes = 1440.0 * 7 + 120.0
	_check(not night.light_in("house1") and not night.light_in("cafe"), "dark at two in the morning")
	town.minutes = 1440.0 * 7 + 19.5 * 60.0
	_check(night.light_in("house1") and night.light_in("cafe"), "lights in the evening")
	town.minutes = 1440.0 * 7 + 21.3 * 60.0
	_check(night.light_in("house1") and not night.light_in("apothecary"), "Pim reads a little, Sorrel does as Sorrel says")

	town.minutes = 1440.0 * 7 + 120.0
	var pim := _npc("pim")
	var barnaby := _npc("barnaby")
	for one: Node3D in [pim, barnaby]:
		one.unpose()
	await create_timer(1.2).timeout
	_check(pim.abed == "bed" and pim._quilt != null and pim.busy(), "Pim is in bed: %s" % pim.abed)
	_check(barnaby.abed == "up" and not barnaby._model.visible, "Barnaby is upstairs")
	pim.wake(pim.global_position + Vector3(1, 0, 1))
	_check(pim.abed == "" and pim._quilt == null and town.scheduled("pim")[1] != "sleep", "she gets up when she's asked")
	_check(pim._skeleton.get_bone_pose_scale(pim._hips).is_equal_approx(Vector3.ONE) and pim._model.basis.y.normalized().y > 0.99, "as she was")
	town.minutes += night.NAP + 1.0
	for i in 100:
		await create_timer(0.1).timeout
		if pim.abed == "bed":
			break
	_check(town.scheduled("pim")[1] == "sleep" and pim.abed == "bed", "and goes back to it: %s" % pim.abed)

	main.playing = true
	main.player.controls_locked = false
	for i in 80:
		main.player.global_position = town.place("inside:inn")[0] + Vector3(0.6, 0.2, 0.6)
		await create_timer(0.1).timeout
		if barnaby.abed == "":
			break
	_check(barnaby.abed == "" and town.scheduled("barnaby")[1] == "idle", "somebody's downstairs: Barnaby comes")
	_check(night.light_in("inn"), "with a light")

	town.minutes = 1440.0 * 7 + 8.5 * 60.0
	await create_timer(1.0).timeout
	_check(pim.abed == "" and pim._quilt == null, "morning")
	print("PASS test_night" if _failures.is_empty() else "FAIL test_night: " + ", ".join(_failures))
	quit(0 if _failures.is_empty() else 1)
