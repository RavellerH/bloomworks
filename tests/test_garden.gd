extends SceneTree
## Headless test for Pearlhaven's gardens (white_garden.gd, tide_bells.gd, dark_forest.gd, salt_gate.gd, sea_cauldron.gd) and Marlow's lost crates.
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
	_check(f.totals.get("lost_goods", 0) == 5 and main.build.tales.word("marlow") == "marlow_lost_goods", "five crates to bring back")
	var before: int = shops.coins
	main.build.tales.heard("marlow")
	for flag: String in ["labels", "asked", "hung", "slate"]:
		root.get_node("StoryState").set_flag("tale:sea:" + flag)
	main.build.tales.heard("marlow")
	main.build.tales.talks._after = Callable()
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

	var w: Node = main.build.deep.forest
	var p: CharacterBody3D = main.player
	p.set_physics_process(false)
	f.totals = {}
	var mid := Vector3(w.PLACE.x, -6.0, w.PLACE.y)
	_check(w.dark(mid) > 0.95, "dark under the kelp")
	p.global_position = mid + Vector3(0, 0, 2)
	var tries := 0
	while not w.home(0) and tries < 30:   # gold: sparks, a little ahead of it each time
		tries += 1
		w.spark(w._at[0].move_toward(w._crystals[0].global_position + Vector3(0, 2, 0), 5.0))
		await create_timer(0.5).timeout
	_check(w.home(0), "gold goes after sparks")
	_check(w.dark(mid) < 0.7, "and it is lighter")
	p.global_position = w._at[1] + Vector3(2.0, -1.0, 0)
	var was: Vector3 = w._at[1]
	await create_timer(0.8).timeout
	_check(w._at[1].distance_to(was) > 1.0 and not w.home(1), "rose bolts from her")
	tries = 0
	while not w.home(1) and tries < 60:
		tries += 1
		p.global_position = w._at[1] + Vector3(0, 0, 9.0)
		w.spark(w._at[1].move_toward(w._crystals[1].global_position + Vector3(0, 2, 0), 5.0))
		await create_timer(0.5).timeout
	_check(w.home(1), "but comes to a spark from further off")
	p.global_position = w._at[2] + Vector3(0, -1.0, 4.0)
	was = w._at[2]
	w.spark(was + Vector3(6, 0, 0))
	await create_timer(1.0).timeout
	_check(w._at[2].distance_to(was) < 1.8, "blue minds neither her nor sparks")
	f.totals = {"glowing_lantern": 1}
	tries = 0
	while not w.home(2) and tries < 60:
		tries += 1
		p.global_position = w._at[2].move_toward(w._crystals[2].global_position + Vector3(0, 1.6, 0), 4.0) - Vector3(0, 1.3, 0)
		await create_timer(0.4).timeout
	_check(w.home(2) and w.done(), "blue follows a lantern")
	_check(w.dark(mid) == 0.0 and f.totals.get("aether_dust", 0) == 2 and f.totals.glowing_lantern == 1, "the wood is light again, and the lantern still hers")

	var s: Node = main.build.deep.reef.gate
	f.totals = {"moon_potion": 2, "sweet_elixir": 1, "glowcap_salve": 1, "dew_tonic": 1}
	s.pour(0, "sweet_elixir")
	_check(f.totals.sweet_elixir == 1 and not s.melted(0), "the wrong potion is handed back")
	_check(f.ITEMS.has_all(s.STONES.map(func(one: Array) -> String: return one[0])), "the stones mean real potions")
	for i in 3:
		_check(not s.open(), "shut until the last")
		s.pour(i, s.STONES[i][0])
	await create_timer(1.5).timeout
	_check(s.open() and s._bars.disabled and f.totals.moon_potion == 1, "the salt melts and the doors open")

	var pot: Node = s.cauldron
	_check(pot.awake() and not pot.done(), "three gardens awake, and the cauldron waits")
	f.totals = {"rose_dye": 6, "gold_dye": 6, "tide_dye": 6}
	story.set_flag("pot_read")
	for dye: String in ["rose_dye", "rose_dye", "rose_dye", "rose_dye", "rose_dye", "gold_dye", "gold_dye", "gold_dye", "tide_dye", "tide_dye", "tide_dye"]:
		pot.pour(dye)
	_check(pot.measure("rose_dye") == 4 and pot.filled() == 9 and not pot.even(), "full, but it leans to rose: %d" % pot.filled())
	pot.use("saltpot")
	_check(pot.filled() == 0 and f.totals.rose_dye == 6 and f.totals.tide_dye == 6, "it gives every dye back")
	for i in 3:
		for dye: String in ["rose_dye", "gold_dye", "tide_dye"]:
			pot.pour(dye)
	_check(pot.even() and not pot.done() and pot.colour().s < 0.2, "three of each make pearl")
	var had: int = shops.coins
	pot.spark()
	await create_timer(1.0).timeout
	_check(pot.done() and shops.coins == had + 300 and f.totals.golden_sprout == 2, "a spark wakes it")

	story.set_flag("reef_found")
	f.totals = {"moon_pearl": 3, "moon_silk": 1}
	story.set_flag("tale:wren:crowned")
	_check(not shops.has("wear:hat:pearl") and quests.accept("wren_pearl_hat") and quests.deliver("wren_pearl_hat"), "Wren takes the pearls")
	shops.from_save(JSON.parse_string(JSON.stringify(shops.to_save())))
	_check(shops.has("wear:hat:pearl"), "and the tiara stays the witch's")
	story.set_flag("pim_delivery_done")
	_check(quests.accept("pippa_admiral") and not quests.can_deliver("pippa_admiral"), "the Admiral has to be found first")
	var first: String = quests.clue("pippa_admiral")
	for i in range(1, 6):
		story.set_flag("admiral_%d" % i)
		_check(quests.can_deliver("pippa_admiral") == (i == 5), "five times: %d" % i)
	_check(quests.clue("pippa_admiral") != first and quests.deliver("pippa_admiral") and story.has_flag("admiral_done"), "then Pippa hears of it")

	if _failures.is_empty():
		print("PASS: garden")
	else:
		for line in _failures:
			print("FAIL: ", line)
	quit(0 if _failures.is_empty() else 1)
