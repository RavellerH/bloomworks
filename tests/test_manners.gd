extends SceneTree
## Headless test for how the townsfolk carry themselves: everybody has a way to stand, things to do with
## their hands, a voice, and a face for what they say.
## Run: godot --headless --path . -s res://tests/test_manners.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	for id in town.NPCS:
		var who: Dictionary = Manners.WHO.get(id, {})
		_check(not who.is_empty() and Manners.STANCES.has(who.stance) and who.does.size() >= 3 and who.does.all(func(g): return Manners.GESTURES.has(g)), "%s has ways of their own" % id)
		_check(who.voice > 0.5 and who.voice < 1.8 and Manners.GESTURES.has(who.glad) and (Manners.GESTURES.has(who.shy) or Manners.STANCES.has(who.shy)), "%s has a voice" % id)
		for mood: String in Manners.MOODS:
			var does := Manners.gesture_for(id, mood)
			_check(does == "" or Manners.GESTURES.has(does), "%s when %s: %s" % [id, mood, does])
	for mood: String in Manners.MOODS:
		_check(ResourceLoader.exists("res://assets/sounds/voice_%s.ogg" % Manners.MOODS[mood][2]), "%s can be heard" % mood)
	_check(Manners.mood_of("You CAME! You had the CRUST! Oh!") == "joy" and Manners.mood_of("...Aye. That'll do.") == "shy" and Manners.mood_of("I'm sorry, my love.") in ["love", "sad"], "moods from words")
	_check(Manners.mood_of("Would you take the drain?") == "ask" and Manners.mood_of("Mine's shut.") == "calm" and Manners.mood_of("Lovely to see you!") == "glad", "and calmer ones")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
