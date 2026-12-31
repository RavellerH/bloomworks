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

	var letters: Node = root.get_node("Letters")
	root.get_node("Town").minutes = 1440.0 + 10 * 60
	story.set_flag("chapter_1")
	story.set_flag("school_letter")
	letters.waiting = -1
	finds.taken["old_thing:scoop"] = true
	await process_frame
	await process_frame
	_check(letters.waiting == letters.SHELVES, "Thessaly writes when the first thing has been found")
	var letter: Array = letters.open()
	_check("drawer" in letter[1] and letter.size() == 3 and letters.waiting < 0, "and it can be read")
	await process_frame
	await process_frame
	_check(letters.waiting != letters.SHELVES, "once")
	main.player.global_position = room.to_global(room.HERS) + Vector3(-13, 0, 0)
	await create_timer(1.0).timeout
	_check(room._thessaly != null and room._thessaly.global_position.distance_to(room.to_global(room.HERS)) < 2.1, "she's there when there is something to put away")
	finds.taken["old_thing:duck"] = true
	var bag: Dictionary = factory.totals.duplicate()
	_check("Put" in room.hint("writer"), "with something to put there, any of the bays will do")
	room.use("writer")
	_check(room.kept("scoop") and room.kept("duck") and not room.kept("stamp") and room._things.size() == 2, "both go on their shelves at once")
	_check(factory.totals == bag, "and nothing leaves the bag")
	await create_timer(1.6).timeout
	_check(room._flying == 0, "they've come to rest")
	_check(room.owed().size() == 1 and room.owed()[0][1] == room.FIRST, "she has a word to say about the first")
	main.get_node("Talks").begin(room._thessaly)
	_check(main.get_node("Talks").dialogue._text.text == room.FIRST and room.owed().is_empty(), "and says it, once")
	main.get_node("Talks").camera.finish()
	await create_timer(0.3).timeout
	for id: String in ["scoop", "duck"]:
		var box := AABB()
		for mi: MeshInstance3D in room._things[id].find_children("*", "MeshInstance3D", true, false):
			var own: AABB = room._things[id].transform * mi.transform * mi.get_aabb()
			box = own if box.size == Vector3.ZERO else box.merge(own)
		var spot: Vector3 = room.shelf(id).origin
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

	var fishing: Node = root.get_node("Fishing")
	var memories: Node = root.get_node("Memories")
	fishing.met["lake_perch"] = 1
	memories.pressed.append("rose")
	factory.totals["sunstone"] = 1
	_check(room.brought().size() == 3, "a fish, a flower and a stone have places as well")
	bag = factory.totals.duplicate()
	room.use("fish")
	await create_timer(1.8).timeout
	_check(room.kept("fish:lake_perch") and room.kept("flower:rose") and room.kept("stone:sunstone") and factory.totals == bag, "and go there, and she keeps hers")
	room.use("fish")
	_check("Lake Perch" in pages[-1][1] and "Starfall Lake" in pages[-1][1], "the fish are named, and where there are more")
	room.use("flowers")
	_check("Dearness" in pages[-1][1] and not "Rest" in pages[-1][1], "the flowers say what they say")
	room.use("stones")
	_check("Sunspire Desert" in pages[-1][1], "the stones where they're from")
	var before: Dictionary = JSON.parse_string(JSON.stringify(story.to_save()))
	for id: String in room.all():
		story.set_flag("kept:" + id)
	_check(room._things.size() == room.all().size() and room._things.values().all(func(n: Node3D) -> bool: return n.get_child_count() > 0), "there is something to show for every one of them")
	story.from_save(before)
	await process_frame
	for id: String in room.all():
		_check(room.shelf(id).origin.length() < 9.0, "%s has a place" % id)

	for id: String in old.ALL:
		finds.taken["old_thing:" + id] = true
	room.use("child")
	await create_timer(5.5).timeout
	_check(room._things.size() == 21 and room._flying == 0, "all eighteen find room")
	room.use("rower")
	_check(room.owed().size() == 6 and not room.to_write(), "she has something to say about each of the six")
	var last: Callable = room.heard(room.owed())
	_check(last.is_valid() and room.owed().is_empty(), "and then she writes")
	last.call()
	_check(pages[-1] == room.WRITTEN and not room.to_write(), "their page in the town book")
	_check(root.get_node("Shops").has("decor:toy_duck") and not root.get_node("Shops").has("decor:fish_frame"), "and there's a duck for her own house")
	room.use("rower")
	_check(pages[-1] == [old.WHO.rower.name, old.WHO.rower.note], "a whole bay says whose it was")
	main.player.global_position = room.global_position + Vector3(-60, 0, 60)
	await create_timer(1.0).timeout
	_check(room._thessaly == null, "she goes back to her day")

	_check(room.ready_for("tobin") and not room.ready_for("orin"), "somebody comes for what is there, and nobody for what isn't")
	story.set_flag("keep_word:bramble")
	main.player.global_position = room.to_global(room.HERS) + Vector3(-13, 0, 0)
	await create_timer(1.0).timeout
	_check(room._here.has("tobin") and room._here.size() == 1, "one at a time")
	if room._here.has("tobin"):
		var word: String = room.word_of(room._here.tobin)
		main.get_node("Talks").begin(room._here.tobin)
		_check(word != "" and main.get_node("Talks").dialogue._text.text == word and room.word_of(room._here.tobin) == "", "and has a word to say, once")
		main.get_node("Talks").camera.finish()
	for what: String in room.FULL:
		_check(room.due() == "", "nothing is full yet")
		for id: String in room._of(what):
			story.set_flag("kept:" + id)
		_check(room.due() == what, "now the %s are" % what)
		main.player.controls_locked = false
		room.use(what)
		_check(main._scene.playing(), "so there's a scene of it")
		main._scene._skip()
		await create_timer(1.6).timeout
		_check(not main._scene.playing() and root.get_node("Shops").has("decor:" + room.FULL[what][0]), "that can be left, and something to take home")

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
