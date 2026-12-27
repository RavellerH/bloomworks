extends SceneTree
## Headless test for a whole house from one rectangle: what goes where, the door, the steps, one step to
## undo, and saving. Run: godot --headless --path . -s res://tests/test_house.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 30:
		await process_frame
	var s: Node = root.get_node("Structures")
	var decor: Node = root.get_node("Decor")
	var plan: Script = load("res://scripts/build/house_plan.gd")
	_check(plan.rect(Vector2i(3, 3), Vector2i(3, 3)).size == Vector2i(2, 2), "never less than two by two")
	_check(plan.rect(Vector2i(0, 0), Vector2i(-20, 3)) == Rect2i(-5, 0, 6, 4), "no more than six along, and drawn either way")

	for size: Vector2i in [Vector2i(2, 2), Vector2i(4, 3), Vector2i(3, 5), Vector2i(6, 6)]:
		for side in 4:
			var r := Rect2i(Vector2i(-6, 4), size)
			var to: Vector2 = plan.middle(r) + Vector2(plan.SIDES[side]) * 40.0
			_check(plan.side_to(r, to) == side, "the door looks toward the way (%s, %d)" % [size, side])
			var all: Dictionary = plan.pieces(r, 1, side, to)
			var kinds := {}
			for key: String in all:
				kinds[all[key].type] = kinds.get(all[key].type, 0) + 1
				_check(s.PIECES[all[key].type].slot == key.get_slice("|", 0), "%s fits its slot" % key)
			_check(kinds.foundation == size.x * size.y and kinds.roof_auto == size.x * size.y, "a floor and a roof all over")
			_check(kinds.wall_door == 1, "one door")
			var walls := 0
			for key: String in all:
				walls += 1 if key.begins_with("edge") else 0
			_check(walls == 2 * (size.x + size.y), "closed all round")
			var at: Vector3 = plan.threshold(r, 1, side, to)
			var out: Vector2 = Vector2(at.x, at.z) - plan.middle(r)
			_check(out.dot(Vector2(plan.SIDES[side])) > 0.0, "the door is on its side")

	var build: Node = main.build
	var charm: Node = build._house
	build.set_physics_process(false)
	var before: int = s.pieces.size()
	var things: int = decor.items.size()
	build.set_tool("house")
	_check(build.tool == "house", "it's a tool")
	build.has_aim = true
	charm._from = Vector2i(-6, 4)
	build.aim_point = Vector3(-10, 0, 26)
	_check("16 by 12" in charm.hint(), "says how large: " + charm.hint())
	charm._put_up()
	charm.let_go()
	var there: int = s.pieces.size() - before
	_check(there > 38, "the house stands")
	_check(decor.items.size() == things + 3, "with a lamp by the door and two inside")
	await process_frame
	await process_frame
	charm._from = Vector2i(-6, 4)
	_check("in the way" in charm.hint(), "not twice in the same place")
	charm._put_up()
	_check(s.pieces.size() == before + there, "and nothing came of it")
	charm.let_go()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_save()))
	build.edits.undo()
	_check(s.pieces.size() == before and decor.items.size() == things, "one step takes it all back")
	build.edits.redo()
	_check(s.pieces.size() == before + there and decor.items.size() == things + 3, "and puts it up again")
	s.from_save(saved)
	await process_frame
	_check(s.pieces.size() == before + there, "it's saved like any other")

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
