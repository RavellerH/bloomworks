extends SceneTree
## Every chair in every shop, and up at Cloudmere: she sits down, gets up, and can walk from there to the door.
## Run: godot --headless --path . -s res://tests/test_seats.gd

const STEP := 0.1
var fails := 0


func _init() -> void:
	await process_frame
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var player = main.player
	var town = root.get_node("Town")
	var rooms = main.find_children("*", "ShopInteriors", true, false)[0]
	var tried := 0
	player.controls_locked = true
	for shop: String in rooms.ROOMS:
		player.global_position = town.door(shop)[0] + Vector3(0, 0.3, 0)
		if not rooms._rooms.has(shop):
			if not rooms._asked.has(shop):
				rooms._asked[shop] = true
				ResourceLoader.load_threaded_request(rooms.PATH % shop)
			while not rooms._rooms.has(shop):
				await create_timer(0.1).timeout
		await create_timer(0.3).timeout
		for chair in rooms._rooms[shop].get_children():
			if not chair.has_meta("seat"):
				continue
			tried += 1
			player.global_position = town.door(shop)[0] + Vector3(0, 0.1, 0)
			main._use_seat(rooms.seat(chair))
			await create_timer(0.1).timeout
			player.stand_up()
			for i in 20:
				await physics_frame
			var at: Vector3 = player.global_position
			var b: Dictionary = town.BUILDINGS[shop]
			var out: bool = _way_out(player, at, town.door(shop)[0]) and Rect2(Vector2(b.tile) * town.TILE, Vector2(b.size) * town.TILE).has_point(Vector2(at.x, at.z))
			if not out:
				fails += 1
			print("%s %s: up at %s %s" % [shop, chair.get_child(0).global_position.snappedf(0.01), at.snappedf(0.01), "ok" if out else "STUCK"])
	var cloud = main.find_children("*", "Cloudmere", true, false)[0]
	cloud.go_in()
	await create_timer(3.0).timeout
	var up := 0
	for chair: Node3D in cloud._rooms.find_children("*", "StaticBody3D", true, false):
		if not chair.has_meta("seat"):
			continue
		up += 1
		var foot: Vector3 = chair.get_child(0).global_position
		player.global_position = foot + Vector3(0, 0.1, 0.9)
		main._use_seat(rooms.seat(chair))
		await create_timer(0.1).timeout
		var sat: float = player.global_position.distance_to(foot)
		player.stand_up()
		for i in 20:
			await physics_frame
		var off: float = player.global_position.distance_to(foot)
		if sat > 1.0 or off > 2.0:
			fails += 1
			print("Cloudmere %s: sat %.1f m off, up %.1f m off" % [foot.snappedf(0.01), sat, off])
	tried += up
	if up == 0:
		fails += 1
		print("no seats found at Cloudmere")
	print("%s: %d seats tried, failures %d" % ["FAIL" if fails else "PASS", tried, fails])
	quit(1 if fails else 0)


func _way_out(player: Node3D, from: Vector3, to: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = CapsuleShape3D.new()
	q.shape.radius = 0.33
	q.shape.height = 1.4
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var seen := {Vector2i.ZERO: true}
	var next: Array[Vector2i] = [Vector2i.ZERO]
	while not next.is_empty():
		var c: Vector2i = next.pop_front()
		var p := from + Vector3(c.x, 0, c.y) * STEP
		q.transform = Transform3D(Basis(), Vector3(p.x, from.y + 0.9, p.z))
		if not space.intersect_shape(q, 1).is_empty():
			continue
		if Vector2(p.x - to.x, p.z - to.z).length() < 0.4:
			return true
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not seen.has(c + d) and (c + d).length() < 120:
				seen[c + d] = true
				next.append(c + d)
	return false
