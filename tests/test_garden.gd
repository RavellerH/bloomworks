extends SceneTree
## Headless test for Pearlhaven's White Garden and Marlow's lost crates.
## Run: godot --headless --path . -s res://tests/test_garden.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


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

	if _failures.is_empty():
		print("PASS: garden")
	else:
		for line in _failures:
			print("FAIL: ", line)
	quit(0 if _failures.is_empty() else 1)
