extends SceneTree
## Headless test for opening one game in the middle of another: off the dragon, out of the far places, wings
## put away, and nothing of the last story left standing. And what the maps and photographs call it all.
## Run: godot --headless --path . -s res://tests/test_opening.gd

const SLOT := "slot3"

var _failures: Array[String] = []
var main: Node


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _easy(what: String) -> void:
	var p: Node = main.player
	_check(not p.controls_locked and not p.held() and p.resting == "" and p.aloft == 0.0 and p._zoom < 12.0 and main.build.dragon.state == "home" and p.camera.environment == null, what)


func _init() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	var player: Node = main.player
	var build: Node = main.build
	player.controls_locked = false
	root.get_node("Town").debug_clock_frozen = true
	var story: Node = root.get_node("StoryState")
	var path: String = main.slot_path(SLOT)
	var before := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	for flag: String in ["star_home", "under:in", "spell:call"]:
		story.set_flag(flag)
	root.get_node("Quests").accept("rowan_cloud")
	var home := Vector3(-60, load("res://scripts/world/island.gd").height(-60, 60) + 0.3, 60)
	player.global_position = home
	main.current_slot = SLOT
	_check(main.save_game(), "saved")
	var many := main.get_child_count()

	build.dragon.scoop()
	build.dragon.move(Vector3(0, 90, 0), 0.0)
	await create_timer(0.3).timeout
	main.load_game(SLOT)
	await create_timer(0.5).timeout
	_easy("off the dragon")
	_check(player.global_position.distance_to(home) < 5.0, "and where she was")

	build.dragon.scoop()
	build.dragon.move(Vector3(-1049, 120, 0), PI / 2.0)
	await create_timer(0.3).timeout
	_check(build.under.going, "on her way west")
	main.load_game(SLOT)
	await create_timer(3.0).timeout
	_easy("not on her way any more")
	_check(player.global_position.distance_to(home) < 5.0, "and not carried off")

	var small: Node = main.find_children("*", "CanvasLayer", true, false).filter(func(l: Node) -> bool: return l.has_method("_draw_town"))[0]
	build.under.enter()
	await create_timer(2.8).timeout
	_check(small._crop.get_shader_parameter("chart") == build.under.chart(), "the small map is of where she is")
	main.load_game(SLOT)
	await create_timer(0.4).timeout
	_check(small._crop.get_shader_parameter("chart") == small._texture, "and then of where she is now")
	build.under.enter()
	await create_timer(2.8).timeout
	player.global_position = build.under.middle + build.under.HOME + Vector3(0, 0.3, 4)
	main.save_game()
	build.under.mark("hold")
	build.under.mark("home")
	build.under.came()
	_check(not build.under._door.visible, "open")
	load("res://scripts/player/light_wings.gd").give(player)
	main.load_game(SLOT)
	await create_timer(0.6).timeout
	_check(build.under.made and build.under._door.visible and build.under._late == 0.0, "in the earlier game it's still shut")
	_check(player.wings == null, "wings are put away")
	for i in 3:
		main.load_game(SLOT)
		await create_timer(0.2).timeout
	await create_timer(0.3).timeout
	_check(main.get_child_count() == many, "nothing piles up: %d, and it was %d" % [main.get_child_count(), many])

	# A save that won't open changes nothing: not where she is, and not which slot is written to.
	var other: String = main.slot_path("slot_2")
	var had := FileAccess.get_file_as_string(other) if FileAccess.file_exists(other) else ""
	for bad: String in ['{"version": 99999, "factory": {}, "player": {}, "hotbar": []}', '{"version": 1, "fact', ""]:
		var f := FileAccess.open(other, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		main.load_game("slot_2")
		_check(main.current_slot == SLOT, "the slot stays")
		_check(main.slot_info("slot_2").has("trouble"), "it's told to be damaged, not empty")
		_check(main.latest_slot() != "slot_2", "and isn't offered to go on with")
		main.save_game()
		_check(FileAccess.get_file_as_string(other) == bad, "and isn't written over")
	DirAccess.remove_absolute(other)
	main.load_game("slot_2")
	_check(main.current_slot == SLOT, "nor an empty one")
	if had != "":
		FileAccess.open(other, FileAccess.WRITE).store_string(had)
	DirAccess.make_dir_absolute(path + ".tmp")
	_check(not main.save_game(), "a save that couldn't be written says so")
	DirAccess.remove_absolute(path + ".tmp")

	# In the air, and half way through planting, when another game is opened.
	player.set_flying(true)
	main.build.tales._busy = true
	main.build.tales._days["wren_lost_colour"] = 3
	root.get_node("Quests").looking_for = "wood"
	main.load_game(SLOT)
	_check(not player.flying and not player.gliding, "on her feet")
	_check(not main.build.tales._busy and main.build.tales._days.is_empty() and root.get_node("Quests").looking_for == "", "nothing of the other game goes on")
	await create_timer(0.4).timeout
	for n in 6:
		story.set_flag("tale:juniper:petal%d" % (n + 1))
	story.flags.erase("tale:juniper:planted")
	main.save_game()
	main.load_game(SLOT)
	_check(story.has_flag("tale:juniper:planted"), "six planted is planted")
	await create_timer(0.4).timeout

	for flag: String in ["mere:dance", "ever:shawl", "star:sung"]:      # closed in the middle of being given something
		story.set_flag(flag)
	story.flags.erase("spell:wing")
	var shops: Node = root.get_node("Shops")
	for ware: String in ["look:21", "wear:back:shawl"]:
		shops.owned.erase(ware)
	main.save_game()
	main.load_game(SLOT)
	_check(shops.has("look:21") and shops.has("wear:back:shawl") and story.has_flag("spell:wing"), "what she'd earned is hers")
	await create_timer(0.4).timeout
	var given := [false]
	main._scene.play([{"from": Vector3.ZERO, "to": Vector3.ONE, "look": Vector3(0, 0, -9), "time": 60.0}])
	main._scene.ended.connect(func(): given[0] = true, CONNECT_ONE_SHOT)
	main._finish_scene()
	_check(given[0] and not main._scene.playing(), "a scene that's cut short still ends")

	main.build.under.leave()
	await create_timer(3.0).timeout
	player.global_position = Vector3(8.4, 0.9, -64.0)      # between the town's wall and a house
	player.velocity = Vector3.ZERO
	await create_timer(2.0).timeout
	_check(player.is_on_floor() and not player.flying and player.global_position.distance_to(Vector3(8.4, 0.5, -64.0)) < 8.0, "she doesn't hang about between two walls: %s" % player.global_position)

	var words: GDScript = load("res://scripts/story/memories.gd")
	_check(words.place_at(build.under.middle + Vector3(0, 60, 0)) == "Undercloud" and words.place_at(Vector3(-620, 642, -620)) == "the Mirrormere", "photographs say where they were taken")
	_check(build.under.chart().get_width() > 100 and build.under.names().size() >= 3, "there's a map of it")

	if before == "":
		DirAccess.remove_absolute(path)
	else:
		FileAccess.open(path, FileAccess.WRITE).store_string(before)
	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
