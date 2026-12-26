extends SceneTree
## Headless test for a new player's first steps: finding the line they are building and what it still wants.
## Run: godot --headless --path . -s res://tests/test_guide.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var factory: Node = root.get_node("Factory")
	var guide: Script = load("res://scripts/ui/guide.gd")
	_check(guide.best_line().is_empty(), "nothing built, no line")
	factory.source_nodes[Vector2i(0, 0)] = "moonpetal"
	factory.source_nodes[Vector2i(9, 9)] = "wood"
	factory.place("gatherer", Vector2i(9, 9), 1)
	_check(guide.best_line().is_empty(), "a gatherer on timber isn't one")
	factory.place("gatherer", Vector2i(0, 0), 2)
	_check(guide.best_line().next == [["ribbon", Vector2i(0, 1), 2], ["ribbon", Vector2i(0, 2), 2]], "two ribbons, the way it faces")
	factory.place("ribbon", Vector2i(0, 1), 1)
	_check(guide.best_line().next == [["ribbon", Vector2i(1, 1), 1]], "it follows a bend")
	factory.place("ribbon_mk2", Vector2i(1, 1), 1)
	_check(guide.best_line().next == [["cauldron", Vector2i(2, 1), 1]], "then a cauldron")
	factory.place("cauldron", Vector2i(2, 1), 1)
	_check(guide.best_line().next.size() == 3 and guide.best_line().next[2] == ["chest", Vector2i(5, 1), 1], "then two ribbons and a chest")
	factory.place("big_trunk", Vector2i(3, 1), 0)
	_check(not guide.best_line().has("next") and guide.best_line().pot == Vector2i(2, 1), "any storage will do, ribbons or none")
	factory.remove(Vector2i(3, 1))
	factory.place("rain_barrel", Vector2i(3, 1), 0)
	_check(guide.best_line().has("next"), "but not a Rain Barrel: no potion goes in there")
	factory.remove(Vector2i(3, 1))
	factory.place("big_trunk", Vector2i(3, 1), 0)
	factory.source_nodes[Vector2i(0, 5)] = "moonpetal"
	factory.place("gatherer", Vector2i(0, 5), 1)
	_check(not guide.best_line().has("next"), "the furthest line counts")
	var kit: Script = load("res://scripts/ui/ui_kit.gd")
	for item in factory.ITEMS:
		_check(kit.how_to_get(item).length() > 10, "how to get %s" % item)
	_check(kit.how_to_get("sweet_elixir").contains("Sugar Crystal") and kit.how_to_get("ember_coal").contains("Ember Crater"), "how to get things")
	_check(kit.how_to_get("moon_dew").contains("made, not found") and kit.how_to_get("spring_water").contains("Dew Collector"), "Moon Dew is made")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
