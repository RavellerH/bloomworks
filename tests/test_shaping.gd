extends SceneTree
## The Land Charm: level ground on a hillside, what mustn't change, undo, saving, and the ground underfoot.

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)


func ray(p: Vector2) -> float:
	var hit := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 200, p.y), Vector3(p.x, -20, p.y), 1))
	return hit.position.y if not hit.is_empty() else NAN


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 4:
		await physics_frame
	var factory: Node = root.get_node("Factory")
	var build: Node = main.build
	var shaping: Script = load("res://scripts/build/shaping.gd")
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	# a hillside nobody needs
	var spot := Vector2.INF
	for r in range(60, 300, 7):
		for k in 24:
			var p := (Vector2.from_angle(TAU * k / 24.0) * r).round()
			var part: Dictionary = shaping.patch(space, p, 4.0, {})
			var lie := absf(Island.height(p.x + 4, p.y) - Island.height(p.x - 4, p.y))
			if part.size() > 120 and lie > 2.5 and lie < 5.0:
				spot = p
				break
		if spot != Vector2.INF:
			break
	check(spot != Vector2.INF, "there's a hillside to shape")
	var was := {}
	for x in range(-9, 10):
		for z in range(-9, 10):
			was[Vector2i(spot) + Vector2i(x, z)] = Island.height(spot.x + x, spot.y + z)
	var plants := func() -> float:
		var off := 0.0
		for stand: MultiMeshInstance3D in get_nodes_in_group("growing"):
			if stand.get_aabb().grow(1.0).has_point(Vector3(spot.x, stand.get_aabb().get_center().y, spot.y)):
				for i in stand.multimesh.instance_count:
					var o := stand.multimesh.get_instance_transform(i).origin
					if Vector2(o.x, o.z).distance_to(spot) < 6.0:
						off = maxf(off, absf(o.y - Island.height(o.x, o.z)))
		return off
	var before_off: float = plants.call()

	build.set_tool(build.LAND)
	check(build.tool == "land", "the charm can be picked up")
	var began := {}
	var most := {}
	var to: float = Island.height(spot.x, spot.y)
	var known := {}
	for i in 5:
		shaping.put(self, shaping.shaped("level", shaping.patch(space, spot, 4.0, known), to, began, most))
	for off: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 1), Vector2(0, -3)]:
		check(absf(Island.height(spot.x + off.x, spot.y + off.y) - to) < 0.03, "it's level at %s" % off)
	await physics_frame
	await physics_frame
	for off: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 1)]:
		check(absf(ray(spot + off) - to) < 0.05, "and level underfoot at %s: %.2f, %.2f" % [off, ray(spot + off), to])
	check(plants.call() < before_off + 0.1, "the grass went along: %.2f, %.2f" % [plants.call(), before_off])
	var cell: Vector2i = factory.world_to_cell(Vector3(spot.x, 0, spot.y))
	build.aim_point = Vector3(spot.x, to, spot.y)
	check(not build._support(cell, to, "cauldron").is_empty(), "a cauldron will stand there")

	# saving, and a fresh start
	var saved: Array = JSON.parse_string(JSON.stringify(shaping.to_save()))
	check(saved.size() > 90, "there's something to save")
	shaping.wipe(self)
	var same := true
	for at: Vector2i in was:
		same = same and absf(Island.height(at.x, at.y) - was[at]) < 0.002
	check(same and shaping.heights.is_empty(), "wiped, it's as it was")
	shaping.from_save(self, saved)
	check(absf(Island.height(spot.x + 3, spot.y) - to) < 0.03, "and it comes back out of a save")

	# undo
	var one := {}
	for at: Vector2i in shaping.heights:
		one[at] = was[at]
	build.edits.note([["ground", 0, one, shaping.heights.duplicate()]])
	build.edits.undo()
	check(absf(Island.height(spot.x + 3, spot.y) - was[Vector2i(spot) + Vector2i(3, 0)]) < 0.01, "undone")
	build.edits.redo()
	check(absf(Island.height(spot.x + 3, spot.y) - to) < 0.03, "and done again")

	# no higher or lower than it should go, and never under the sea
	for i in 60:
		shaping.put(self, shaping.shaped("raise", shaping.patch(space, spot, 4.0, known), 0.0, {}, {}))
	check(Island.height(spot.x, spot.y) <= shaping.first(Vector2i(spot)) + shaping.MOST + 0.02, "it only goes so high")
	shaping.wipe(self)

	# what stands on the ground keeps it
	factory.build("cauldron", cell, 0, to, false)
	await physics_frame
	await physics_frame
	check(not shaping.patch(space, Vector2(factory.cell_to_world(cell).x, factory.cell_to_world(cell).z), 4.0, {}).has(Vector2i(Vector2(factory.cell_to_world(cell).x, factory.cell_to_world(cell).z).round())), "the ground under a cauldron stays")

	# and what belongs to somebody
	for p: Vector2 in [Vector2(0, -90), Vector2(0, -50), Vector2(10, 10), Vector2(-110, 25), Vector2(80, -95), Vector2(-47, 81), Vector2(24, -222)]:
		check(shaping.why_not(p) != "", "%s is left alone" % p)
	for at: Vector3 in root.get_node("Flowers").spots().values():
		check(shaping.why_not(Vector2(at.x, at.z)) != "", "the flowers at %s are left alone" % at)
	print("PASS" if fails == 0 else "FAIL: %d" % fails)
	quit(fails)
