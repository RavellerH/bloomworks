extends SceneTree
## Headless test for the case in the castle's library: what was found goes on the shelves at one touch, stays there
## when the game is saved, costs nothing, and can be read; and she can walk up to it.
## Run: godot --headless --path . -s res://tests/test_keeping.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var story: Node = root.get_node("StoryState")
	var finds: Node = root.get_node("Finds")
	var factory: Node = root.get_node("Factory")
	var old: Script = load("res://scripts/world/old_things.gd")
	var room: Node3D = main.build.keeping
	var pages := []
	room.page.connect(func(content: Array) -> void: pages.append(content))

	_check(room._things.is_empty() and "empty" in room.hint("baker"), "to begin with the shelves are empty")
	room.use("baker")
	_check(pages.size() == 1 and "Blooming Fields" in pages[0][1] and "Sunspire Desert" in pages[0][1], "and an empty cushion says which land to look in")

	finds.taken["old_thing:scoop"] = true
	finds.taken["old_thing:duck"] = true
	var bag: Dictionary = factory.totals.duplicate()
	_check("Put" in room.hint("writer"), "with something to put there, any of the bays will do")
	room.use("writer")
	_check(room.kept("scoop") and room.kept("duck") and not room.kept("stamp") and room._things.size() == 2, "both go on their shelves at once")
	_check(factory.totals == bag, "and nothing leaves the bag")
	await create_timer(1.6).timeout
	_check(room._flying == 0, "they've come to rest")
	for id: String in ["scoop", "duck"]:
		var box := AABB()
		for mi: MeshInstance3D in room._things[id].find_children("*", "MeshInstance3D", true, false):
			var own: AABB = room._things[id].transform * mi.transform * mi.get_aabb()
			box = own if box.size == Vector3.ZERO else box.merge(own)
		var spot: Vector3 = room.shelf(id)
		_check(absf(box.position.y - spot.y) < 0.01 and box.size.x < 0.46 and box.size.y < 0.35 and box.size.z < 0.26, "the %s stands on its cushion and fits its shelf" % id)
	room.use("baker")
	_check("A flour scoop" in pages[-1][1] and "empty cushion" in pages[-1][1], "she can look at what is there, and what isn't")

	var saved: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	story.from_save({})
	await process_frame
	_check(room._things.is_empty(), "another game has shelves of its own")
	story.from_save(saved)
	await process_frame
	_check(room._things.size() == 2, "and this one has what was put there")

	for id: String in old.ALL:
		finds.taken["old_thing:" + id] = true
	room.use("child")
	await create_timer(5.5).timeout
	_check(room._things.size() == 18 and room._flying == 0, "all eighteen find room")
	room.use("rower")
	_check(pages[-1] == [old.WHO.rower.name, old.WHO.rower.note], "a whole bay says whose it was")

	var way := PhysicsShapeQueryParameters3D.new()
	way.shape = CapsuleShape3D.new()
	way.shape.radius = 0.3
	way.shape.height = 1.6
	way.collision_mask = 1
	for k in 6:
		way.transform.origin = room.global_position + Vector3(k * room.WIDE, 1.0, 0.72)
		_check(main.get_world_3d().direct_space_state.intersect_shape(way, 1).is_empty(), "there's room to stand before bay %d" % (k + 1))
	print("test_keeping: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	for f in _failures:
		print("  - FAIL: ", f)
	main.free()
	quit(0 if _failures.is_empty() else 1)
