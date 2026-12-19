extends SceneTree
## Headless sim test: drill -> belts -> smelter -> belts -> gift box must produce ingots.
## Run: godot --headless --path . -s res://tests/test_factory.gd

func _init() -> void:
	var sim = load("res://scripts/factory/factory_sim.gd").new()
	sim.ore_nodes[Vector2i(0, 0)] = "ore_rose"
	# Everything faces East (dir 1): drill at x=0, belts x=1..2, smelter x=3, belts x=4..5, box x=6
	assert(sim.place("miner", Vector2i(0, 0), 1))
	for x in [1, 2]:
		sim.place("belt", Vector2i(x, 0), 1)
	sim.place("smelter", Vector2i(3, 0), 1)
	for x in [4, 5]:
		sim.place("belt", Vector2i(x, 0), 1)
	sim.place("storage", Vector2i(6, 0), 0)
	assert(not sim.place("belt", Vector2i(0, 0), 0), "cell occupied")
	assert(not sim.place("miner", Vector2i(9, 9), 0), "miner needs ore")

	for i in 60 * 30:  # 30 simulated seconds at 60 Hz
		sim.step(1.0 / 60.0)

	var ingots: int = sim.totals.get("ingot_rose", 0)
	print("Rose ingots after 30s: ", ingots)
	if ingots >= 5:
		print("PASS")
		quit(0)
	else:
		print("FAIL")
		quit(1)
	sim.free()
