extends SceneTree
## Headless test for swimming: she floats, swims, dives, leaps out, walks ashore and never sinks on the broom.
## Run: godot --headless --path . -s res://tests/test_swim.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _steps(n: int) -> void:
	for i in n:
		await physics_frame


func _init() -> void:
	await process_frame
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _steps(60)
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	await _steps(30)
	var p: CharacterBody3D = main.player
	p.controls_locked = false
	var lake := Vector3(-80, 1.0, 55)
	_check(Island.height(lake.x, lake.z) < Island.SEA_LEVEL - 3.0, "deep water here")
	p.global_position = lake
	p.velocity = Vector3.ZERO
	await _steps(180)
	_check(p.swimming and absf(p.global_position.y - (Island.SEA_LEVEL - 1.12)) < 0.15, "she floats: %.2f" % p.global_position.y)
	_check(p._anim.current_animation == "ual/Swim_Idle", "treading water")
	p._yaw.rotation.y = -PI / 2.0   # east, to the beach
	Input.action_press("move_forward")
	await _steps(90)
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	_check(pace > 2.6 and p._anim.current_animation == "ual/Swim_Fwd", "she swims along: %.1f" % pace)
	Input.action_press("jump")
	await _steps(2)
	Input.action_release("jump")
	var high := -9.0
	for i in 60:
		await physics_frame
		high = maxf(high, p.global_position.y)
	_check(high > Island.SEA_LEVEL + 0.2, "she can leap onto a bank: %.2f" % high)
	var t := 0
	while t < 1800 and not (p.is_on_floor() and p.global_position.y > Island.SEA_LEVEL):
		await physics_frame
		t += 1
	_check(not p.swimming and p.is_on_floor(), "and wade ashore: %s" % p.global_position)
	Input.action_release("move_forward")

	p.global_position = Vector3(-118, -1.8, -9)   # down, and through the arch at the bottom
	p.velocity = Vector3.ZERO
	await _steps(120)
	Input.action_press("fly_down")
	await _steps(75)
	Input.action_release("fly_down")
	_check(p.diving and p.global_position.y < Island.SEA_LEVEL - 2.5, "she dives: %.2f" % p.global_position.y)
	await _steps(120)
	_check(p.diving, "and stays under as long as she likes")
	var arch: Array = main.build.deep.ARCHES[1]
	var through := Vector3(sin(arch[1]), 0, cos(arch[1]))
	p.global_position = Vector3(arch[0].x, Island.height(arch[0].x, arch[0].y) + 1.0, arch[0].y) - through * 2.5
	p._yaw.rotation.y = arch[1] + PI
	p._pitch.rotation.x = 0.0
	Input.action_press("move_forward")
	await _steps(150)
	Input.action_release("move_forward")
	_check(root.get_node("StoryState").has_flag("arch_1"), "the arch lights as she goes through")
	Input.action_press("jump")
	await _steps(240)
	Input.action_release("jump")
	_check(not p.diving, "and Space brings her up")

	p.global_position = Vector3(-80, 4.0, 55)
	p.velocity = Vector3.ZERO
	p.set_flying(true)
	Input.action_press("fly_down")
	var low := 9.0
	for i in 150:
		await physics_frame
		if p.flying:
			low = minf(low, p.global_position.y)
	Input.action_release("fly_down")
	await _steps(60)
	_check(low > Island.SEA_LEVEL and not p.flying and p.swimming, "off the broom and into the water: %.2f" % low)
	p.set_flying(true)
	await _steps(20)
	_check(not p.swimming and p.global_position.y > Island.SEA_LEVEL, "and up out of it again")

	p.set_flying(false)
	p.global_position = Vector3(0, -2.0, 480)
	p.velocity = Vector3.ZERO
	await _steps(600)
	_check(p.swimming and p.global_position.z < 474.0, "the sea brings her back: %.1f" % p.global_position.z)

	var from := Biomes.REEF.normalized() * 438.0   # over to Pearlhaven, and up onto the sand
	for i in 40:
		var q := from.lerp(Biomes.REEF, i / 39.0)
		_check(Biomes.way_back(q) == Vector2.ZERO, "no current in the way at %s" % q)
	_check(Biomes.way_back(Biomes.REEF.normalized() * 700.0).length() > 1.0 and Biomes.way_back(Vector2(0, 480)).length() > 1.0, "but one everywhere else")
	from = Biomes.REEF.normalized() * 462.0 + Vector2(-40, -40)
	p.global_position = Vector3(from.x, -2.0, from.y)
	p.velocity = Vector3.ZERO
	p._yaw.rotation.y = atan2(from.x - Biomes.REEF.x, from.y - Biomes.REEF.y)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	t = 0
	while t < 6000 and not (p.is_on_floor() and p.global_position.y > 0.5):
		await physics_frame
		t += 1
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check(p.global_position.y > 0.5 and Biomes.dominant(p.global_position.x, p.global_position.z) == "reef", "she swims over to Pearlhaven: %s" % p.global_position)
	await _steps(200)
	_check(root.get_node("StoryState").has_flag("reef_found"), "and finds it")

	if _failures.is_empty():
		print("PASS: swim")
	else:
		for line in _failures:
			print("FAIL: ", line)
	quit(0 if _failures.is_empty() else 1)
