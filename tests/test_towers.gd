extends SceneTree
## The lighthouse, the castle, and the two gate towers: she walks in at the door, up both flights to the lookout, and over the gate to the other one;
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
	var castle = load("res://scripts/town/town_castle.gd")
	var keep = castle.keep()
	var at: Vector3 = castle.AT
	var up := [Vector3(-8.9, 0, 1.6), Vector3(-6.2, 0, 0), Vector3(-3.6, 0, 0), Vector3(0, 0, 2.4), Vector3(3.6, 0, 0), Vector3(7.4, 0, 0), Vector3(3.8, 0, 0)]
	for flight: Array in [[100, 325], [340, 555], [572, 785]]:
		for a in range(flight[0], flight[1], 10):
			up.append(keep.spot(float(a), 3.95, 0.0))
	player.global_position = at + Vector3(-8.9, 0.1, 6.0)
	var there := true
	for one: Vector3 in up:
		there = await _walk(player, at + one)
		if not there:
			print("castle: stopped before %s at %s" % [one, player.global_position - at])
			break
	_check(there and absf(player.global_position.y - at.y - 22.2) < 0.15, "the castle: in at the hall, through the library, and up to the lookout")
	var glass = load("res://scripts/town/town_observatory.gd").tower()
	var home: Vector3 = town.center("observatory")
	var rise := [glass.spot(0.0, 2.4, 0.0), glass.spot(20.0, 2.4, 0.0)]
	for flight: Array in [[35, 245], [265, 475]]:
		for a in range(flight[0], flight[1], 10):
			rise.append(glass.spot(float(a), 2.4, 0.0))
	rise.append(glass.spot(485.0, 2.4, 0.0))
	player.global_position = home + glass.spot(0.0, 6.0, 0.1)
	for one: Vector3 in rise:
		there = await _walk(player, home + one)
		if not there:
			print("observatory: stopped before %s at %s" % [one, player.global_position - home])
			break
	_check(there and absf(player.global_position.y - home.y - 9.2) < 0.15, "the observatory: past Orin's bed and his desk, up to the telescope")
	bed = load("res://scripts/town/night.gd").bed("orin")
	_check(not bed.is_empty() and Vector2(bed[0].x - home.x, bed[0].z - home.z).length() < 3.0, "Orin sleeps at the foot of it")
	var site: Array = load("res://scripts/world/island.gd").PEAK_SITES.watchtower
	var peak := Vector3(site[0].x, site[2], site[0].y)
	var watch = load("res://scripts/world/peak_sights.gd").tower()
	player.global_position = peak + watch.spot(0.0, 5.2, 0.6)
	for one: Vector3 in rise:
		there = await _walk(player, peak + one)
		if not there:
			print("watchtower: stopped before %s at %s" % [one, player.global_position - peak])
			break
	_check(there and absf(player.global_position.y - peak.y - 9.25) < 0.15, "the old watchtower on Frostpeak can be climbed to its broken top")
	var light = get_nodes_in_group("lighthouse")[0]
	var beacon: Node = main._beacon
	var tower = light.tower()
	var foot: Vector3 = light.global_position
	player.global_position = foot + tower.spot(-8.0, 8.5, 0.1)
	_check(not await _walk(player, foot + tower.spot(0.0, 2.4, 0.0), 150), "the lighthouse is shut until the nine lamps burn")
	root.get_node("StoryState").set_flag("lamps_lit")
	beacon._refresh(0.0)
	var steps := [tower.spot(-8.0, 8.5, 0.0), tower.spot(0.0, 5.6, 0.0), tower.spot(0.0, 2.4, 0.0), tower.spot(18.0, 2.0, 0.0)]
	for flight: Array in [[26, 268], [282, 523], [537, 778], [792, 1030]]:
		for a in range(flight[0], flight[1], 12):
			steps.append(tower.spot(float(a), 2.4, 0.0))
	steps.append_array([tower.spot(1050.0, 2.4, 0.0), tower.spot(1110.0, 2.4, 0.0), tower.spot(67.5, 2.6, 0.0), tower.spot(67.5, 3.9, 0.0), tower.spot(130.0, 3.9, 0.0)])
	for one: Vector3 in steps:
		there = await _walk(player, foot + one)
		if not there:
			print("lighthouse: stopped before %s at %s" % [one, player.global_position - foot])
			break
	_check(there and absf(player.global_position.y - foot.y - 21.34) < 0.15, "then a hundred and twelve steps up, and out to the gallery")
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)


func _walk(who: CharacterBody3D, to: Vector3, most := 400) -> bool:
	for i in most:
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
