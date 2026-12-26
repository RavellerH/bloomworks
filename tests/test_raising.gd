extends SceneTree
## Headless test for how what she builds comes together: only ever a look, and nothing left lying about.
## Run: godot --headless --path . -s res://tests/test_raising.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _settle(raising: Node3D) -> void:
	for i in 900:
		await process_frame
		if not raising.busy():
			break
	await process_frame


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var f: Node = root.get_node("Factory")
	var st: Node = root.get_node("Structures")
	var build: Node = main.build
	var r: Node3D = build.raising
	r.on = true
	f.creative = true

	for t: String in ["cauldron", "ribbon", "chest"]:
		r.ready_for(t)
	for i in 600:
		await process_frame
		if r._taken.has(["cauldron", ""]) and r._taken.has(["chest", ""]):
			break
	_check(r._taken.get(["cauldron", ""], []).size() in range(4, r.PARTS + 1), "a cauldron comes apart into parts")
	_check(not r._taken.has(["ribbon", ""]), "a ribbon stays in one piece")

	var at := Vector2i(30, 30)
	build.edits.change([["machine", at]], func(): f.build("cauldron", at, 1, 0.0, true))
	_check(f.machines.has(at), "it works from the moment it is put down")
	var node: Node3D = r.machines._machine_nodes[at]
	_check(r.busy() and not node.visible, "its parts are on their way")
	await _settle(r)
	_check(node.visible and r.get_child_count() == 1, "and then it stands there itself")
	await create_timer(0.5).timeout
	_check(node.scale.is_equal_approx(Vector3.ONE), "at its own size")

	build.edits.undo()
	_check(not f.machines.has(at) and r.busy(), "taken down, it comes apart")
	_check(r._jobs.all(func(j: Dictionary) -> bool: return j.parts.all(func(p: Dictionary) -> bool: return p.node.visible)), "with all of it there to begin with")
	var top: Dictionary = r._jobs[0].parts.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a.home.origin.y > b.home.origin.y else b)
	var low: Dictionary = r._jobs[0].parts.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a.home.origin.y < b.home.origin.y else b)
	_check(top.wait < low.wait, "from the top")
	await _settle(r)
	_check(r.get_child_count() == 1, "and nothing is left of it")

	build.edits.redo()
	await process_frame
	f.remove(at)
	await _settle(r)
	_check(r.get_child_count() == 1 and r._flying == 0, "taken away half way up, its parts go too")

	var keys := []
	for x in 60:
		keys.append(["piece", "tile|%d|1|%d" % [40 + x % 10, 40 + x / 10]])
	build.edits.change(keys, func():
		for k: Array in keys:
			st.restore(k[1], {"type": "foundation", "dir": 0, "material": "timber", "open": false}))
	_check(r._flying <= r.MOST, "a big floor doesn't fill the air")
	await _settle(r)
	_check(r.pieces.raising.is_empty() and r._flying == 0, "and is drawn with the rest of the house afterwards")
	_check(r.get_child_count() == 1, "with no board left over")

	for line in _failures:
		print("FAIL: ", line)
	print("raising: ", "PASS" if _failures.is_empty() else "FAIL")
	quit(_failures.size())
