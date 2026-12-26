extends SceneTree
## Headless test for warmth: what things are worth, what bowls take and where they count, that it only grows,
## what the Gate has for it, and that a saved game remembers.
## Run: godot --headless --path . -s res://tests/test_warmth.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	var warmth: Node = root.get_node("Warmth")
	var factory: Node = root.get_node("Factory")
	var story: Node = root.get_node("StoryState")
	var island: GDScript = load("res://scripts/world/island.gd")
	for item: String in factory.ITEMS:
		var w: float = warmth.worth(item)
		_check(w >= 1.0 and w < 100000.0, "%s is worth %f" % [item, w])
	_check(warmth.worth("moonpetal") == 1.0 and warmth.worth("moon_potion") > 2.0, "making adds to it")
	_check(warmth.worth("starmetal_ingot") > warmth.worth("moon_potion") and warmth.worth("astral_elixir") > warmth.worth("moon_silk"), "more making, more warmth")
	for id: String in factory.RECIPES:      # nothing is worth less than what the cheapest way to it takes
		var r: Dictionary = factory.RECIPES[id]
		var paid := 0.0
		for item: String in r["in"]:
			paid += warmth.worth(item) * r["in"][item]
		var got := 0.0
		for item: String in r["out"]:
			got += warmth.worth(item) * r["out"][item]
		_check(got <= (paid + r.time) * 1.2501, "%s makes warmth out of nothing" % id)
	var gate: Vector2 = island.PEAK_SITES.gate[0]
	var near: Vector2i = factory.world_to_cell(Vector3(gate.x - 6.0, 0, gate.y + 10.0))
	var far := Vector2i(3, 30)
	factory.place("giving_bowl", near, 0)
	factory.place("giving_bowl", far, 0)
	_check(factory.accept(far, "wood", far + Vector2i(1, 0)) and warmth.total == 0.0, "far from the Gate it takes, and it isn't counted")
	_check(factory.accept(near, "wood", near + Vector2i(1, 0)) and is_equal_approx(warmth.total, warmth.worth("wood")), "by the Gate it is")
	_check(not factory.accept(near, "moon_gate_key", near + Vector2i(1, 0)), "not a key")
	factory.add_items("moon_potion", 30)
	factory.add_items("stone", 500)
	main.build._offer = 0
	_check(main.build._offering() == "moon_potion", "potions first")
	main.build._offer = 1
	_check(main.build._offering() != "moon_potion", "and then something else")
	var before: float = warmth.total
	_check(factory.give(near, "moon_potion", 10) == 10 and is_equal_approx(warmth.total - before, warmth.worth("moon_potion") * 10), "ten by hand")
	var stones: Node = main.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("_stone") and n.has_method("_tell"))[0]
	_check(stones._drawn == 0, "the Gate is as it was")
	var rose := []
	warmth.risen.connect(func(n: int): rose.append(n))
	story.set_flag("gate_open")
	factory.add_items("astral_elixir", 100000)
	for i in warmth.STAGES.size():
		var short: float = warmth.STAGES[i][0] - warmth.total
		factory.give(near, "astral_elixir", maxi(ceili(short / warmth.worth("astral_elixir")), 1))
		_check(warmth.stage() == i + 1 and stones._drawn == i + 1, "stage %d" % (i + 1))
		_check(stones._parts[i][0].visible, "and it can be seen")
	_check(rose == [1, 2, 3, 4, 5] and warmth.toward().is_empty(), "each of them once")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(warmth.to_save()))
	var was: float = warmth.total
	warmth.from_save({})
	_check(warmth.total == 0.0 and stones._drawn == 0, "a new game starts at nothing")
	warmth.from_save(kept)
	_check(is_equal_approx(warmth.total, was) and stones._drawn == 5, "and an old one goes on")
	var channel: GDScript = load("res://scripts/story/light_channel.gd")
	var mouth: Vector2i = factory.world_to_cell(Vector3(channel.MOUTH.x, 0, channel.MOUTH.y))
	was = warmth.total
	_check(factory.place("giving_bowl", mouth, 0) and factory.accept(mouth, "wood", mouth + Vector2i(1, 0)) and is_equal_approx(warmth.total - was, warmth.worth("wood")), "a bowl in front of the town gives to the Gate as well")
	for cell: Vector2i in factory.source_nodes:
		var p: Vector3 = factory.cell_to_world(cell)
		_check(not channel.keeps(Vector2(p.x, p.z)), "nothing that's gathered is in the channel")
	_check(warmth.written(1234567.8) == "1,234,567" and warmth.written(12.0) == "12", "numbers can be read")
	for f in _failures:
		print("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "%d failures" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
