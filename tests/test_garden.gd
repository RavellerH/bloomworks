extends SceneTree
## Headless test for Pearlhaven's gardens (white_garden.gd, tide_bells.gd) and Marlow's lost crates.
## Run: godot --headless --path . -s res://tests/test_garden.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## The light's way with the bells hanging as the number says, two bits to a bell.
func _run(t: Node, n: int) -> Array:
	var cell: Vector2i = t.SOURCE
	var going := 1
	var out := [cell]
	for i in 60:
		cell += t.WAYS[going]
		if not Rect2i(Vector2i.ZERO, t.WIDE).has_point(cell):
			break
		out.append(cell)
		if cell == t.GOAL:
			break
		for k in t.BELLS.size():
			if t.BELLS[k][0] == cell:
				going = (n >> (k * 2)) & 3
	return out


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	var f: Node = root.get_node("Factory")
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var finds: Node = root.get_node("Finds")
	var shops: Node = root.get_node("Shops")
	var g: Node = main.build.deep.garden
	_check(f.source_nodes.values().has("tideglass"), "tideglass grows on Pearlhaven")
	for dye: String in g.DYES:
		_check(f.recipes_for("dye_vat").has(dye), "%s comes out of the dye vat" % dye)

	_check(not quests.board_offers().has("marlow_lost_goods"), "Marlow says nothing until the boat is found")
	main.build.deep.use("chest")
	_check(quests.accept("marlow_lost_goods"), "then there is a request")
	f.totals = {}
	for id: String in finds.spots():
		if id.begins_with("lost_goods"):
			finds.take(id)
	_check(f.totals.get("lost_goods", 0) == 5 and quests.deliverable_for("marlow") == "marlow_lost_goods", "five crates to bring back")
	var before: int = shops.coins
	quests.deliver("marlow_lost_goods")
	_check(shops.coins == before + 120 and f.totals.rose_dye == 1 and f.totals.gold_dye == 1 and int(f.totals.get("lost_goods", 0)) == 0, "Marlow pays, and hands over two dyes")

	f.totals = {"rose_dye": 4, "gold_dye": 4, "tide_dye": 4}
	g.pour(0, "tide_dye")
	_check(g.poured(0) == ["tide_dye"] and not g.right(0) and f.totals.tide_dye == 3, "a wrong colour is only a colour")
	g.pour(0, "rose_dye")
	_check(g.colour(g.poured(0)) == g.MIXED["rose_dye+tide_dye"], "two run together into a third")
	g.rinse(0)
	_check(g.poured(0).is_empty() and f.totals.tide_dye == 4 and f.totals.rose_dye == 4, "the tide gives them back")
	for i in g.BEDS.size():
		_check(not g.done(), "not before the last of them")
		for dye: String in g.BEDS[i][2]:
			g.pour(i, dye)
		_check(g.right(i), "coral %d is right" % i)
	_check(g.done() and f.totals.moon_pearl == 2 and f.totals.starshard == 1, "the garden blooms")
	_check(f.totals.rose_dye == 1 and f.totals.gold_dye == 1 and f.totals.tide_dye == 2, "for three, three and two dyes")

	var t: Node = main.build.deep.tides
	_check(t.way()[-1] != t.GOAL and not t.done(), "the light starts out lost")
	var ways := 0       # every way the bells can hang: is there an answer, and must it be looked for?
	var bells: int = t.BELLS.size()
	var seen := {}
	for n in int(pow(4, bells)):
		var cells: Array = _run(t, n)
		if cells[-1] == t.GOAL and t.LAMPS.all(func(l: Vector2i) -> bool: return l in cells):
			ways += 1
			seen[str(cells)] = true
	_check(ways > 0 and seen.size() <= 3, "one road or few: %d ways to hang them, %d roads" % [ways, seen.size()])
	for plan: Array in [[0, 2], [1, 1], [2, 0], [3, 1], [4, 2], [6, 2]]:
		for i in 4:
			if t.facing(plan[0]) != plan[1]:
				t._strike(plan[0])
	_check(t.done() and t.way()[-1] == t.GOAL, "seven bells, and the light comes home: %s" % [t.way()])
	f.totals = {}
	await create_timer(9.0).timeout
	_check(f.totals.get("moon_pearl", 0) == 2 and f.totals.get("golden_sprout", 0) == 1, "the anemone opens")

	if _failures.is_empty():
		print("PASS: garden")
	else:
		for line in _failures:
			print("FAIL: ", line)
	quit(0 if _failures.is_empty() else 1)
