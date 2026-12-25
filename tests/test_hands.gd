extends SceneTree
## Headless test for hands: they are kept out of whatever somebody has on, sitting and standing.
## Run: godot --headless --path . -s res://tests/test_hands.gd

const LET := 0.045      # how far in one may be, for a moment, on the way from one place to another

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


func _deep(npc: Node3D) -> float:
	var skel: Skeleton3D = npc._bearing.get_skeleton()
	var now: Array = npc._bearing.girth.pose(skel)
	var most := 0.0
	for side: String in ["Left", "Right"]:
		most = maxf(most, npc._bearing.girth.out(skel.get_bone_global_pose(skel.find_bone(side + "Hand")).origin, 0.0, now).length())
	return most


func _init() -> void:
	await _world()
	var seen := 0
	for npc: Node3D in root.get_tree().get_nodes_in_group("npc"):
		if npc.get("_bearing") == null or npc._bearing.girth == null:
			continue
		seen += 1
		var g: RefCounted = npc._bearing.girth
		_check(g.far.size() == g.ROUND * g.UP and g.far[20 * g.ROUND] > 0.03, "%s has been measured" % npc.id)
		npc._bearing.close = true
		for stance: String in ["clasped", "crossed", "lap", "hips"]:
			npc._bearing.stance = stance
			await create_timer(0.12).timeout
			_check(_deep(npc) < LET, "%s, %s: %.3f in" % [npc.id, stance, _deep(npc)])
	_check(seen >= 12, "everybody with a name (%d)" % seen)
	_finish()
