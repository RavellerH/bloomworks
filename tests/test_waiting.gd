extends SceneTree
## Headless test for letting time go by: a nap by day, a night's sleep that never loses a day, a while on a
## bench that leaves her sitting, and none of it in the middle of something.
## Run: godot --headless --path . -s res://tests/test_waiting.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var away: GDScript = load("res://scripts/ui/while_away.gd")
	_check(is_equal_approx(away.next(1440.0 * 3 + 600.0, 18.0), 1440.0 * 3 + 1080.0), "this evening")
	_check(is_equal_approx(away.next(1440.0 * 3 + 1200.0, 18.0), 1440.0 * 4 + 1080.0), "tomorrow evening")
	_check(is_equal_approx(away.next(1440.0 * 3 + 360.0, 6.0), 1440.0 * 4 + 360.0), "not no time at all")
	_check(is_equal_approx(away.next(1440.0 * 3 + 120.0, 6.0), 1440.0 * 3 + 360.0), "after midnight, the same morning")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	var town: Node = root.get_node("Town")
	var player: Node = main.player
	town.debug_clock_frozen = true
	main.playing = true
	player.controls_locked = false
	town.minutes = 1440.0 * 2 + 600.0
	_check(main.can_wait(), "she may, at home")
	player.rest("sit", player.global_position, 0.0, player.global_position + Vector3(0, 0.5, 0))
	main._pass_time(town.minutes + 60.0, false)
	_check(not main.can_wait(), "one thing at a time")
	await create_timer(3.2).timeout
	_check(is_equal_approx(town.minutes, 1440.0 * 2 + 660.0), "an hour")
	_check(player.resting == "sit" and not player.controls_locked, "still on her bench")
	town.minutes = 1440.0 * 2 + 1380.0
	main._sleep()
	await create_timer(3.8).timeout
	_check(town.day() == 4 and is_equal_approx(town.hour(), 6.0), "the next morning (day %d, %.1f)" % [town.day(), town.hour()])
	_check(player.resting == "" and not player.controls_locked, "up again")
	player.global_position = Vector3(-560, 900, 560)
	_check(not main.can_wait(), "not under the mountain")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS test_waiting" if _failures.is_empty() else "FAILED test_waiting")
	quit(0 if _failures.is_empty() else 1)
