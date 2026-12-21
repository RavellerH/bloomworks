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

	if _failures.is_empty():
		print("PASS test_decor")
	else:
		for f in _failures:
			print("FAIL ", f)
	quit()
