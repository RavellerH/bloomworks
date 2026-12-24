extends SceneTree
## Headless test for the long song: who has which verse, that it is only sung when it's whole and the night is
## clear, the night itself from end to end, and what the spell does afterwards.
## Run: godot --headless --path . -s res://tests/test_song.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	var player: Node = main.player
	player.controls_locked = false
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var shops: Node = root.get_node("Shops")
	var town: Node = root.get_node("Town")
	var weather: Node = root.get_node("Weather")
	town.debug_clock_frozen = true
	weather.debug_kind = "clear"
	var song: Node = main.build.long_song
	var words: GDScript = load("res://scripts/story/long_words.gd")
	var folk: GDScript = load("res://scripts/world/school_folk.gd")
	_check(not quests.accept("orin_song") and not song.wanted_by("bramble"), "nobody has been asked yet")
	story.set_flag("star_home")
	story.set_flag("verse:evermere")
	_check(quests.accept("orin_song"), "Orin has noticed something")
	for v: Dictionary in words.VERSES:
		_check(v.lines.size() == 4, "%s has four lines" % v.at)
		if v.who == "":
			continue
		_check(town.NPCS.has(v.who) or folk.WHO.has(v.who), "%s is somebody" % v.who)
		_check(song.wanted_by(v.who) and song.hint() == words.NOT_YET.short, "%s has it, and is asked" % v.who)
		_check(" ".join(song.lines(v.who)).contains(v.lines[3].trim_suffix(".")), "%s says all of it" % v.who)
		song.learned(v.who)
		_check(story.has_flag("verse:" + v.at) and not song.wanted_by(v.who), "%s is only asked once" % v.who)
	_check(song.whole() and story.has_flag("song_whole"), "that's all of it")
	town.minutes = 1440.0 + 12.0 * 60.0
	_check(song.hint() == words.NOT_YET.dark, "not by day")
	town.minutes = 1440.0 + 21.0 * 60.0
	weather.debug_kind = "rain"
	_check(song.hint() == words.NOT_YET.clear, "not in the rain")
	weather.debug_kind = "clear"
	_check(song.hint().begins_with("E"), "now")
	player.global_position = song.spot() + Vector3(0, 0.2, 0)
	await create_timer(0.4).timeout
	_check(player.is_on_floor(), "there's somewhere to stand")
	song.use()
	var scenes := 0
	for i in 400:
		await create_timer(0.1).timeout
		if song._asker.asking():
			_check(scenes == 1, "first by herself")
			song._asker._choice.get_parent().queue_free()
			song._asker._choice = null
			song._once_again()
		if main._scene.playing():
			main._scene._skip()
			scenes += 1
		if story.has_flag("long_song"):
			break
	_check(scenes == 6, "and then with everybody, in %d scenes" % scenes)
	_check(story.has_flag("spell:lullaby") and shops.has("look:25") and quests.can_deliver("orin_song"), "a spell and a gown")
	_check(song._lamps.is_empty() and main.build.dragon.state == "home" and not player.controls_locked and weather.debug_kind == "clear", "everybody goes home")
	town.minutes = 1440.0 * 2.0 + 22.0 * 60.0
	_check(song.they_fly(), "some nights they're about")
	town.minutes = 1440.0 * 3.0 + 22.0 * 60.0
	_check(not song.they_fly(), "and some they aren't")
	var gloom: Node = root.get_node("Gloomlings")
	var one: String = gloom.spots().keys().filter(func(id: String) -> bool: return not id in ["old_hush", "long_tide"])[0]
	player.global_position = gloom.spots()[one][0] + Vector3(0, 0.5, 0)
	song.hush()
	_check(gloom.is_friend(one), "the small and worried ones settle down")

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
