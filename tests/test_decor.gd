extends SceneTree
## Headless test for furniture data: placing, stacking, removing with what sits on top, paint and
## save/load. Run: godot --headless --path . -s res://tests/test_decor.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var d: Node = root.get_node("Decor")
	var table: int = d.place("table", Vector3(1, 0, 1), 0.0)
	var bread: int = d.place("bread", Vector3(1, 0.78, 1), 0.0, table)
	var lamp: int = d.place("pendant", Vector3(1, 3, 1), 0.0)
	_check(table > 0 and bread > table and lamp > bread, "ids count up")
	_check(d.place("sofa_that_does_not_exist", Vector3.ZERO, 0.0) == -1, "unknown types refused")
	_check(d.children_of(table) == [bread], "bread sits on the table")
	_check(d.paint(table, "b8a3e3") and d.items[table].paint == "b8a3e3", "paint a table")

	var saved: Dictionary = JSON.parse_string(JSON.stringify(d.to_save()))
	d.remove(table)
	_check(not d.items.has(table) and not d.items.has(bread), "removing the table takes the bread too")
	_check(d.items.has(lamp), "the lamp stays")

	d.from_save(saved)
	_check(d.items.size() == 3, "save/load keeps three items")
	_check(d.items[bread].parent == table and d.items[table].paint == "b8a3e3", "load keeps stacking and paint")
	_check(is_equal_approx(d.items[bread].pos.y, 0.78), "load keeps positions")
	_check(d.place("candle", Vector3.ZERO, 0.0) > lamp, "new ids continue after loaded ones")

	var small: int = d.place("chair", Vector3(4, 0, 4), PI / 4.0, -1, "b8a3e3", 0.9)
	_check(is_equal_approx(d.box(d.items[small]).y, d.ITEMS.chair.size.y) and d.box(d.items[small]).x < d.ITEMS.chair.size.x, "a smaller chair is as high as before")
	_check(d.seat(d.items[small]).y == d.ITEMS.chair.seat.y, "and so is its seat")
	var big: int = d.place("plant", Vector3(5, 0, 4), 0.0, -1, "", 1.3)
	_check(is_equal_approx(d.box(d.items[big]).y, d.ITEMS.plant.size.y * 1.3), "a larger plant is larger every way")
	saved = JSON.parse_string(JSON.stringify(d.to_save()))
	d.from_save(saved)
	_check(is_equal_approx(d.items[big].size, 1.3) and is_equal_approx(d.items[small].yaw, PI / 4.0) and not d.items[table].has("size"), "sizes are kept, and only where there is one")
	var node: Node3D = load("res://scripts/build/decor_view.gd").build_item("plant", big, 1.3)
	var solid: CollisionShape3D = node.find_children("*", "CollisionShape3D", true, false)[0]
	_check(is_equal_approx(solid.shape.size.y, d.ITEMS.plant.size.y * 1.3) and solid.get_parent().scale == Vector3.ONE, "what is aimed at is as large, and not stretched")
	node.free()
	_check(d.sizes("vanity") == Vector2.ONE, "the dressing table stays as it is")

	var b: Node = load("res://scripts/build/build_system.gd").new()
	b.aimed_object = "decor|%d" % small
	b.tool = "plant"
	for k in 20:
		b._size(1)
	_check(is_equal_approx(b.decor_size, 1.3), "no larger than that")
	b._another()
	_check(b.tool == "chair" and is_equal_approx(b.decor_size, 0.9) and b._carry_paint == "b8a3e3" and is_equal_approx(b.decor_yaw, PI / 4.0), "one more like it")
	b._decor = {"pos": Vector3(6.13, 0, 4.07), "yaw": b.decor_yaw, "parent": -1, "problem": ""}
	b._place_decor()
	b._place_decor()
	var last: Dictionary = d.items.values()[-1]
	_check(last.type == "chair" and last.paint == "b8a3e3" and is_equal_approx(last.size, 0.9), "and the one after that as well")
	b.edits.undo()
	b.edits.undo()
	_check(d.items.values()[-1].type != "chair" or d.items.size() == 6, "both undone")
	b.free()

	if _failures.is_empty():
		print("PASS test_decor")
	else:
		for f in _failures:
			print("FAIL ", f)
	quit()
