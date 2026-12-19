extends SceneTree
## Headless sim test: gatherer -> ribbons -> cauldron -> ribbons -> chest must produce potions;
## building costs, dismantle refunds, hand-gathering and save/load must round-trip.
## Run: godot --headless --path . -s res://tests/test_factory.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	var sim = load("res://scripts/factory/factory_sim.gd").new()
	sim.source_nodes[Vector2i(0, 0)] = "moonpetal"
	# Everything faces East (dir 1): gatherer x=0, ribbons x=1..2, cauldron x=3, ribbons x=4..5, chest x=6
	_check(sim.place("gatherer", Vector2i(0, 0), 1), "place gatherer")
	for x in [1, 2]:
		sim.place("ribbon", Vector2i(x, 0), 1)
	sim.place("cauldron", Vector2i(3, 0), 1)
	for x in [4, 5]:
		sim.place("ribbon", Vector2i(x, 0), 1)
	sim.place("chest", Vector2i(6, 0), 0)
	_check(not sim.place("ribbon", Vector2i(0, 0), 0), "cell occupied")
	_check(not sim.place("gatherer", Vector2i(9, 9), 0), "gatherer needs a source node")

	for i in 60 * 30:  # 30 simulated seconds at 60 Hz
		sim.step(1.0 / 60.0)
	var potions: int = sim.totals.get("moon_potion", 0)
	print("Moon potions after 30s: ", potions)
	_check(potions >= 5, "factory produces potions")

	# Costs and refunds.
	sim.totals = {"moonpetal": 3}
	_check(not sim.build("chest", Vector2i(0, 5), 0), "can't build without the cost")
	_check(sim.missing_for("chest") == {"moonpetal": 5}, "missing_for reports the shortfall")
	_check(sim.build("ribbon", Vector2i(0, 5), 0), "build ribbon")
	_check(sim.totals.moonpetal == 2, "ribbon cost paid")
	_check(sim.dismantle(Vector2i(0, 5)), "dismantle ribbon")
	_check(sim.totals.moonpetal == 3, "ribbon cost refunded")
	_check(not sim.machines.has(Vector2i(0, 5)), "dismantled cell is empty")

	# Hand-gathering only works on free source nodes.
	sim.source_nodes[Vector2i(0, 9)] = "moonpetal"
	_check(sim.gather(Vector2i(0, 9)) == "moonpetal" and sim.totals.moonpetal == 4, "gather from free node")
	_check(sim.gather(Vector2i(0, 0)) == "", "can't gather under a gatherer")

	# Save/load round-trip through JSON, like the real save file.
	var json := JSON.stringify(sim.to_save())
	var before: int = sim.machines.size()
	var loaded = load("res://scripts/factory/factory_sim.gd").new()
	loaded.source_nodes = sim.source_nodes.duplicate()
	loaded.from_save(JSON.parse_string(json))
	_check(loaded.machines.size() == before, "same machine count after load")
	_check(loaded.machines[Vector2i(3, 0)].type == "cauldron" and loaded.machines[Vector2i(3, 0)].dir == 1, "machine type and dir survive")
	_check(loaded.totals.moonpetal == 4 and loaded.totals.moonpetal is int, "stash survives as ints")
	for i in 60 * 10:
		loaded.step(1.0 / 60.0)
	_check(loaded.totals.get("moon_potion", 0) > sim.totals.get("moon_potion", 0), "loaded factory keeps running")

	sim.free()
	loaded.free()
	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
