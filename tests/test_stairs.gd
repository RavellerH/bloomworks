extends SceneTree
## Headless test for stairs: she walks up and down every flight in town, without a halt and without
## sinking in. Run: godot --headless --path . -s res://tests/test_stairs.gd

var _bad := 0


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	main.playing = true
	var her: CharacterBody3D = main.player
	her.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var island: Script = load("res://scripts/world/island.gd")
	for i in island.STAIRS.size():
		var flight: Array = island.stair(i)
		for up: bool in [true, false]:
			var a: Vector3 = flight[0 if up else 1]
			var b: Vector3 = flight[1 if up else 0]
			var way := Vector3(b.x - a.x, 0, b.z - a.z)
			var long := way.length()
			way /= long
			her.global_position = a - way * 1.6 + Vector3.UP * 0.5
			her.velocity = Vector3.ZERO
			for k in 20:
				await physics_frame
			her._yaw.rotation.y = atan2(-way.x, -way.z)
			Input.action_press("move_forward")
			var sunk := 0.0
			var far := 0.0
			for k in 400:
				await physics_frame
				far = (her.global_position - a).dot(way)
				if far > 1.0 and far < long - 1.0:
					sunk = maxf(sunk, lerpf(a.y, b.y, far / long) - her.global_position.y)
				if far > long + 0.5:
					break
			Input.action_release("move_forward")
			_check(far > long + 0.5 and sunk <= 0.0, "flight %d, %s: %.1f of %.1f m, %.2f into the slope" % [i, "up" if up else "down", far, long, sunk])
	quit(_bad)


func _check(good: bool, what: String) -> void:
	print(("PASS: " if good else "FAIL: ") + what)
	_bad += int(not good)
