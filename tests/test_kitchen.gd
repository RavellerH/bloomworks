extends SceneTree
## Headless test for cooking: Oma Bramble mentions it only once Isolde's own story has got there, the onions come from
## the roses, every step of it can be done by hand, leaving half-way costs nothing, and Isolde eats it once.
## Run: godot --headless --path . -s res://tests/test_kitchen.gd

var _failures: Array[String] = []
var main: Node
var K: Node
var talks: Node
var dishes: GDScript


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _npc(id: String) -> Node3D:
	for n in get_nodes_in_group("npc"):
		if n.id == id:
			return n
	return null


## Holds the button down, or lets it go.
func _hold(down: bool) -> void:
	K._held = down
	if down:
		K._press()


func _until(step: int, at_most := 14.0) -> bool:
	var t := 0.0
	while K._step == step and t < at_most:
		await create_timer(0.05).timeout
		t += 0.05
		match K.STEPS[step]:
			"chop":
				K._press()
			"stir":
				var a := t * 14.0
				K._tip = K.PAN + Vector3(cos(a), 0, sin(a)) * 0.08
				K._point = K._cam.unproject_position(K.to_global(K._tip))
				if K._done >= 0.5 and not _dark:
					K._press()
			"honey", "pour", "warm":
				K._held = true
			"salt":
				K._point = K._cam.unproject_position(K.to_global(K.SALT if _salt else K.PAN))
				K._press()
			"toast":
				if not K._marks.is_empty() and K._busy <= 0.0:
					K._point = K._cam.unproject_position(K._marks[2].global_position)
					K._press()
	K._held = false
	return K._step != step


var _dark := false
var _salt := true


func _cook() -> void:
	K.use("table")
	_check(K.busy() and main.player.controls_locked, "she's at the table")
	for n in K.STEPS.size():
		_check(await _until(n), "step %s can be done" % K.STEPS[n])
	_check(not K.busy() and not main.player.controls_locked, "and away from it again")


## Everything that this one has to say, to the end.
func _talk(id: String) -> void:
	var who := _npc(id)
	_check(who != null, "%s is in town" % id)
	if who == null:
		return
	main.player.global_position = who.global_position + Vector3(0, 0.1, 1.4)
	talks.begin(who)
	var camera: Node = talks.camera
	for i in talks._lines.size():
		camera._line = i
		talks._next(who)
		await process_frame
	camera.finish()
	await create_timer(0.3).timeout


func _init() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	K = main.build.kitchen
	for node in main.get_children():
		if node.get_script() and node.get_script().resource_path.ends_with("story/talks.gd"):
			talks = node
	dishes = load("res://scripts/story/dishes.gd")
	var story: Node = root.get_node("StoryState")
	var stories: Node = root.get_node("Stories")
	var town: Node = root.get_node("Town")
	town.debug_clock_frozen = true
	town.minutes = 1440.0 * 3 + 10 * 60
	for what in ["asked", "onions", "made", "eaten", "dark", "salt"]:
		story.set_flag("dish:speech_soup:" + what, false)
	stories.met["isolde"] = 1
	_check(dishes.wants_asking() == "", "not before Isolde has told her")
	stories.met["isolde"] = 2
	_check(dishes.wants_asking() == "speech_soup", "and then she hears of it")
	K.use("onions")
	_check(not dishes.flag("speech_soup", "onions"), "nobody pulls up the mayor's roses for nothing")
	K.use("table")
	_check(not K.busy(), "nothing to cook yet")
	story.set_flag("dish:speech_soup:asked")
	K.use("onions")
	_check(dishes.ready_to_cook() == "speech_soup", "two large onions")
	var stood: Vector3 = main.player.global_position
	K.use("table")
	await _until(0)
	K.end()
	_check(not K.busy() and not main.player.controls_locked and main.player.global_position.distance_to(stood) < 0.5, "she can leave half-way")
	_check(dishes.ready_to_cook() == "speech_soup" and K._things.is_empty() and K._rings.is_empty(), "and begin again")
	await create_timer(0.8).timeout
	_check(not K.busy(), "nothing goes on by itself")
	_salt = false
	await _cook()
	_check(dishes.brings("isolde") == "speech_soup" and dishes.brings("bramble") == "", "it's for Isolde")
	_check(not dishes.flag("speech_soup", "salt") and not dishes.flag("speech_soup", "dark"), "gold, with the gap left in")
	_check(dishes.ALL.speech_soup.eat_plain[0] in dishes.eating("speech_soup") and dishes.ALL.speech_soup.eat_gold in dishes.eating("speech_soup"), "she can taste that")
	_check(dishes.ready_to_cook() == "", "one is enough")
	var was: int = town.friendship.get("isolde", 0) * 1000 + town._warmth.get("isolde", 0)
	await _talk("isolde")
	_check(dishes.flag("speech_soup", "eaten") and dishes.brings("isolde") == "", "eaten, once")
	_check(town.friendship.get("isolde", 0) * 1000 + town._warmth.get("isolde", 0) > was, "and she's glad of it")
	_salt = true
	_dark = true
	await _cook()
	_check(dishes.brings("isolde") == "" and not dishes.flag("speech_soup", "salt"), "the next one is only soup")
	dishes.made("speech_soup", 1.0, true)
	story.set_flag("dish:speech_soup:eaten", false)
	dishes.made("speech_soup", 1.0, true)
	_check(dishes.ALL.speech_soup.eat_salt[0] in dishes.eating("speech_soup") and dishes.ALL.speech_soup.eat_dark in dishes.eating("speech_soup"), "salted, and caught")
	story.set_flag("dish:speech_soup:eaten")
	story.set_flag("dish:speech_soup:asked", false)
	await _talk("bramble")
	_check(dishes.flag("speech_soup", "asked"), "Oma Bramble says it herself")
	print("test_kitchen: %s" % ("PASS" if _failures.is_empty() else "FAIL\n  " + "\n  ".join(_failures)))
	quit(0 if _failures.is_empty() else 1)
