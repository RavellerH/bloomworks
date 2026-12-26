extends SceneTree
## The arrows shown while building tell the truth: a machine takes things in on every side with a
## lilac hat, and hands them on where the gold ones point.
## Run: godot --headless --path . -s res://tests/test_arrows.gd

var _failures: Array[String] = []


func _init() -> void:
	await process_frame
	var arrows = load("res://scripts/build/flow_arrows.gd")
	var sim = root.get_node("Factory")
	var item_for := {"rain_barrel": "spring_water", "cistern": "spring_water"}
	var at := Vector2i(400, 400)
	var tried := 0
	for type: String in sim.MACHINES:
		if sim.MACHINES[type].has("span") or sim.MACHINES[type].category == "none":   # a Soaring Ribbon takes two ends to stand
			continue
		for dir in 4:
			var outs: Array = arrows.outs(type, dir)
			var ins: Array = arrows.ins(type, dir)
			for d: int in ins:
				_put(sim, at, type, dir)
				var item: String = item_for.get(type, "moonpetal")
				if sim.MACHINES[type].get("role", "") == "processor":
					var recipe: Dictionary = sim.RECIPES[sim._candidate_recipes(sim.machines[at])[0]]
					item = recipe["in"].keys()[0]
				if not sim.accept(at, item, at + sim.DIRS[d]):
					_failures.append("%s facing %d takes nothing in from %d" % [type, dir, d])
				tried += 1
				sim.machines.erase(at)
			for d: int in outs:
				if d in ins:
					_failures.append("%s: %d is both in and out" % [type, d])
			if type in ["ribbon", "ribbon_splitter", "ribbon_merger"]:
				_put(sim, at, type, dir)
				for d: int in outs:
					_put(sim, at + sim.DIRS[d], "chest", 0)
				for i in outs.size():
					sim.accept(at, "moonpetal", at + sim.DIRS[(dir + 2) % 4])
					for k in 60:
						sim._process(0.05) if not sim.has_method("step") else sim.step(0.05)
				for d: int in outs:
					if int(sim.machines[at + sim.DIRS[d]].contents.get("moonpetal", 0)) == 0:
						_failures.append("%s facing %d hands nothing on to %d" % [type, dir, d])
					tried += 1
					sim.machines.erase(at + sim.DIRS[d])
				sim.machines.erase(at)
	var kiln := Vector2i(40, 40)
	_put(sim, kiln, "kiln", 0)
	sim.select_recipe(kiln, "sunstone_lens")
	for d in [2, 3, 1]:      # the back, the left, the right
		if arrows.open_sides(kiln).size() != 3 - arrows.ribbons_into(kiln):
			_failures.append("a kiln with %d ribbons has %s open" % [arrows.ribbons_into(kiln), arrows.open_sides(kiln)])
		_put(sim, kiln + sim.DIRS[d], "ribbon", (d + 2) % 4)
	if arrows.ribbons_into(kiln) != 3 or not arrows.open_sides(kiln).is_empty():
		_failures.append("three ribbons fill a kiln's three ways in")
	print("sides tried ", tried)
	for f in _failures:
		print("FAIL ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _put(sim: Node, at: Vector2i, type: String, dir: int) -> void:
	sim.source_nodes[at] = "moonpetal" if sim.MACHINES[type].has("gathers") else sim.source_nodes.get(at, "")
	if not sim.MACHINES[type].has("gathers"):
		sim.source_nodes.erase(at)
	if not sim.place(type, at, dir):
		_failures.append("could not place %s" % type)
