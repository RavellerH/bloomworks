extends SceneTree
## The two gate towers: she walks in at the door, up both flights to the lookout, and over the gate to the other one;
## her head stays clear of the stairs above, and Rowan has a bed on the floor.
## Run: godot --headless --path . -s res://tests/test_towers.gd

var fails := 0


func _init() -> void:
	await process_frame
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var town = root.get_node("Town")
	var gate = load("res://scripts/town/town_gate.gd")
	var player: CharacterBody3D = main.player
	player.controls_locked = true
	player.set_physics_process(false)
	for id: String in ["gate_w", "gate_e"]:
		var mid: Vector3 = town.center(id)
		var way := [[0.0, 6.0], [0.0, 2.4], [20.0, 1.7], [30.0, 2.6]]
		for a in range(40, 206, 12):
			way.append([float(a), 2.78])
		way.append([212.0, 2.75])
		for a in range(222, 392, 12):
			way.append([float(a), 2.78])
		way.append_array([[395.0, 2.7], [410.0, 1.4], [246.0, 2.6], [246.0, 5.4]])
		player.global_position = mid + gate.spot(id, 0.0, 6.0, 0.1)
		var reached := true
		for one: Array in way:
			reached = await _walk(player, mid + gate.spot(id, one[0], one[1], 0.0))
			if not reached:
				print("%s: stopped before %s at %s" % [id, one, player.global_position - mid])
				break
		_check(reached, "%s: up the stairs and out over the gate" % id)
		_check(absf(player.global_position.y - mid.y - 9.2) < 0.15, "%s: that's nine metres up (%.2f)" % [id, player.global_position.y - mid.y])
		_check(await _walk(player, Vector3(-player.global_position.x, 0, player.global_position.z)), "%s: over to the other side" % id)
	var bed: Array = load("res://scripts/town/night.gd").bed("rowan")
	_check(not bed.is_empty() and Vector2(bed[0].x - town.center("gate_e").x, bed[0].z - town.center("gate_e").z).length() < 2.6, "Rowan sleeps in the east one")
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)


func _walk(who: CharacterBody3D, to: Vector3) -> bool:
	for i in 400:
		await physics_frame
		var d := Vector3(to.x - who.global_position.x, 0, to.z - who.global_position.z)
		if d.length() < 0.15:
			return true
		who.velocity = d.normalized() * minf(3.0, d.length() * 20.0) + Vector3(0, maxf(who.velocity.y - 0.4, -6.0) if not who.is_on_floor() else -0.5, 0)
		who.move_and_slide()
	return false


func _check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		fails += 1
