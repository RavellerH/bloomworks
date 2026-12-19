extends SceneTree
## Headless sim test: gatherer -> ribbons -> cauldron -> ribbons -> chest must produce potions.
## Run: godot --headless --path . -s res://tests/test_factory.gd

func _init() -> void:
	var sim = load("res://scripts/factory/factory_sim.gd").new()
	sim.source_nodes[Vector2i(0, 0)] = "moonpetal"
	# Everything faces East (dir 1): gatherer x=0, ribbons x=1..2, cauldron x=3, ribbons x=4..5, chest x=6
	assert(sim.place("gatherer", Vector2i(0, 0), 1))
	for x in [1, 2]:
		sim.place("ribbon", Vector2i(x, 0), 1)
	sim.place("cauldron", Vector2i(3, 0), 1)
	for x in [4, 5]:
		sim.place("ribbon", Vector2i(x, 0), 1)
	sim.place("chest", Vector2i(6, 0), 0)
	assert(not sim.place("ribbon", Vector2i(0, 0), 0), "cell occupied")
	assert(not sim.place("gatherer", Vector2i(9, 9), 0), "gatherer needs a source node")

	for i in 60 * 30:  # 30 simulated seconds at 60 Hz
		sim.step(1.0 / 60.0)

	var potions: int = sim.totals.get("moon_potion", 0)
	print("Moon potions after 30s: ", potions)
	if potions >= 5:
		print("PASS")
		quit(0)
	else:
		print("FAIL")
		quit(1)
	sim.free()
