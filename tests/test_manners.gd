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
	# Everybody's feet stay where they are put, his and hers.
	var walks: Array = []
	for who: String in ["Marlow", "Wren"]:
		var body: Node3D = load("res://assets/characters/npcs/%s.vrm" % who).instantiate()
		root.add_child(body)
		var skel: Skeleton3D = body.get_node("GeneralSkeleton")
		var anim: AnimationPlayer = body.get_node("AnimationPlayer")
		anim.add_animation_library(&"ual", Gait.clips(skel, who in Gait.MEN))
		walks.append(anim.get_animation_library(&"ual"))
		var step := Gait.stride(anim, skel)
		_check(step > 0.8 and step < 1.7 and Gait.pace(anim, skel, 1.0) / step < 1.4, "%s walks at a pace that fits (%.2f)" % [who, step])
		var brolly: Node = load("res://scripts/town/umbrella.gd").give(skel, "rose")
		brolly.up = true
		var fist := [Vector3.ZERO]        # the arm goes back to its pose once the frame is drawn, so it is looked at while it holds
		brolly.modification_processed.connect(func() -> void: fist[0] = skel.get_bone_global_pose(skel.find_bone("LeftHand")).origin)
		for i in 60:
			await process_frame
		_check(brolly._cloth.visible and brolly._cloth.position.distance_to(fist[0]) < 0.15, "%s holds an umbrella" % who)
	_check(walks[0] != walks[1], "men and women walk their own way")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
