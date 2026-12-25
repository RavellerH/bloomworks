extends SceneTree
## Headless test for what she wonders about: every chapter and request asks something, every thought hangs on
## something that really happens, and none of it is said over somebody else or twice.
## Run: godot --headless --path . -s res://tests/test_wonders.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _world() -> Node:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	root.get_node("Town").debug_clock_frozen = true
	main.playing = true
	main.player.controls_locked = false
	return main


func _sources(at: String) -> String:
	var out := ""
	for f in DirAccess.get_files_at(at):
		if f.ends_with(".gd") and f != "wonders.gd":
			out += FileAccess.get_file_as_string(at.path_join(f))
	for d in DirAccess.get_directories_at(at):
		out += _sources(at.path_join(d))
	return out


func _init() -> void:
	var main: Node = await _world()
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var wonders: Script = load("res://scripts/story/wonders.gd")
	var code := _sources("res://scripts")
	_check(wonders.CHAPTERS.size() == root.get_node("Chapter").CHAPTERS.size(), "a question for every chapter")
	for id: String in quests.QUESTS:
		_check(wonders.about(id) != "", "%s asks something" % id)
	var said := {}
	for wonder: Dictionary in wonders.all():
		_check(wonder.ask.ends_with("?"), "a question: %s" % wonder.ask)
		_check(not wonder.notes.is_empty(), "with something to think: %s" % wonder.ask)
		for note: Array in wonder.notes:
			_check(note[1].length() <= 140, "short enough: %s" % note[1])
			_check(not said.has(note[1]), "said once: %s" % note[1])
			said[note[1]] = true
			var flag: String = note[0]
			if flag.begins_with("quest:"):
				_check(quests.QUESTS.has(flag.trim_prefix("quest:")), "there is a %s" % flag)
			elif not flag.begins_with("sup:") and not flag.begins_with("admiral_"):
				var stem := flag.rstrip("0123456789")
				_check(code.contains('"' + flag + '"') or code.contains('"' + stem + '%d"') or code.contains(flag.get_slice(":", 0) + ":"), "something sets %s" % flag)
	var musing: Node = main.musing
	musing.settle()
	_check(musing._queue.is_empty(), "what is known already isn't thought again")
	var first: Array = wonders.CHAPTERS[0].notes[0]
	story.set_flag(first[0])
	_check(musing._queue == [first[1]], "something new is")
	story.changed.emit()
	_check(musing._queue.size() == 1, "once")
	_check(wonders.thoughts(wonders.CHAPTERS[0]) == [first[1]], "and it's in the journal")
	main.player.controls_locked = true
	musing._process(5.0)
	_check(musing._left <= 0.0, "not while somebody is talking")
	main.player.controls_locked = false
	_finish()
