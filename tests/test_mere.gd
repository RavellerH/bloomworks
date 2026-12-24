extends SceneTree
## Headless test for the Mirrormere: every way over the lace can be walked, every letter has an answer that
## floats round its tree, the steps come in order, and what is in the wardrobe afterwards is real.
## Run: godot --headless --path . -s res://tests/test_mere.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var state: Node = root.get_node("StoryState")
	var story: Script = load("res://scripts/world/mere_story.gd")
	var words: Script = load("res://scripts/world/mere_words.gd")
	var lace: Script = load("res://scripts/world/mere_ribbon.gd")
	var manners: Script = load("res://scripts/town/manners.gd")
	var flowers: Script = load("res://scripts/world/flowers.gd")
	for k: int in lace.WAYS.size():
		var way: Array = lace.WAYS[k]
		_check(way[0] == [0, 0] and way[-1][1] == 0, "stretch %d begins and ends in the middle" % k)
		for i in range(1, way.size()):
			_check(absi(way[i][0] - way[i - 1][0]) + absi(way[i][1] - way[i - 1][1]) == 1 and absi(way[i][1]) <= 1, "stretch %d: step %d is one step" % [k, i])
		_check((way[-1][0] + 1) * 3 - way.size() >= 8, "stretch %d: enough that only look as if they hold" % k)
	for letter: Dictionary in words.LETTERS:
		_check(letter.yes.size() >= 3 and letter.yes.keys().all(func(f: String) -> bool: return f in story.FLOWERS and flowers.LANGUAGE.has(f)), "'%s' can be answered" % letter.page[0])
		_check(story.FLOWERS.any(func(f: String) -> bool: return not letter.yes.has(f)), "'%s' isn't answered by just anything" % letter.page[0])
	for dance: Array in story.DANCES:
		for step: String in dance:
			_check(manners.GESTURES.has(step) and story.CALLED.has(step) and story.KEYED.has(step), "%s can be danced" % step)
	for scene: String in ["DRESS", "HEARD", "MEET", "DANCE", "MORNING"]:
		for shot: Array in words.get_script_constant_map()[scene]:
			_check(shot.size() in [7, 8] and shot[4] > 3.0 and shot[4] > shot[6].length() / 18.0, "time to read: %s" % shot[6])
	_check(root.get_node("Quests").QUESTS.odile_mirror.marks.size() + 1 == root.get_node("Quests").QUESTS.odile_mirror.clues.size(), "a clue for every step")
	var wardrobe: Script = load("res://scripts/player/wardrobe.gd")
	var shops: Node = root.get_node("Shops")
	_check(wardrobe.LOOKS[-1][0] == "The Dress That Waited" and not shops.has("look:%d" % (wardrobe.LOOKS.size() - 1)), "the dress waits")

	# The place itself, step by step.
	var main := Node3D.new()
	main.name = "Main"
	root.add_child(main)
	var ui := Node.new()
	ui.name = "BuildMenu"
	ui.set_script(load("res://tests/mere_menu.gd"))
	main.add_child(ui)
	var player: Node3D = load("res://scripts/player/player.gd").new()
	main.add_child(player)
	var scene: Camera3D = load("res://scripts/player/cutscene.gd").new()
	scene.player = player
	main.add_child(scene)
	var mere: Node3D = load("res://scripts/world/mirrormere.gd").new()
	mere.player = player
	mere.scene = scene
	main.add_child(mere)
	mere.arrive()
	for i in 4:
		await physics_frame
	var tale: Node3D = mere.story
	_check(mere.within(player.global_position) and mere.visible, "she is there")
	_check(player.global_position.y > mere.AT.y - 0.2, "and stands on the water")
	_check(tale.clue().contains("willow") and tale.target() != Vector3.INF, "somewhere to go first")
	for tag: String in ["door", "nest:0", "ribbon", "comb", "letter:2", "flower:rose"]:
		_check(tale.hint(tag) != "", "%s says what it is for" % tag)
	_check(tale.hint("ask") == "" and tale.hint("wheel:0") == "", "the dress comes later")
	for what: String in story.STEPS:
		state.set_flag("mere:" + what)
	_check(story.ready_for_dress() and tale.hint("wheel:0") != "" and tale.clue().contains("dress"), "then the dress")
	tale._panes = [0, 1, 2]
	_check(tale.hint("ask") != "", "and a question")
	_check(not story.wanted_by("isolde"), "Isolde hears nothing yet")
	state.set_flag("mere:dress")
	state.set_flag("mere:sat")
	_check(story.wanted_by("isolde") and not story.wanted_by("pim") and tale.clue().contains("henceforth"), "then she does")
	state.set_flag("mere:met")
	state.set_flag("mere:dance")
	_check(not story.wanted_by("isolde") and tale.clue().contains("broom"), "and one may fly")
	mere.depart()
	for i in 6:
		await physics_frame
	_check(not mere.within(player.global_position) and not mere.visible, "the glass lets her go home, and nothing pulls her back")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
