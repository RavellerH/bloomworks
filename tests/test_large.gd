extends SceneTree
## Large machines: a door behind for each thing that goes in, the way out in front; the squares they stand on,
## what may stand over them, leftovers, saves, and the ones from before that keep to one square.
## Run: godot --headless --path . -s res://tests/test_large.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	var Sim = load("res://scripts/factory/factory_sim.gd")
	for dir in 4:
		var on: Vector2i = Sim.DIRS[dir]
		var right: Vector2i = Sim.DIRS[(dir + 1) % 4]
		var sim = Sim.new()
		var at := Vector2i(10, 10)
		_check(sim.place("alchemy_table", at, dir, 0.0, true, true), "a large table is placed, facing %d" % dir)
		var ground: Array = sim.squares_of(at)
		_check(ground.size() == 4 and at in ground and at + right in ground and at - on in ground and at + right - on in ground, "it stands on two squares by two, facing %d" % dir)
		_check(not sim.place("chest", at + right - on, 0) and not sim.place("alchemy_table", at + on, dir, 0.0, true, true), "nothing fits in where it stands, facing %d" % dir)
		_check(sim.can_place("chest", at - on, false, 3.0), "but there's room on the floor above")
		for k in 2:
			_check(sim.place("ribbon", at + right * k - on * 2, dir), "a ribbon behind each door")
			_check(sim.beside(at + right * k - on * 2, dir) == at, "each leads into the table, facing %d" % dir)
		sim.place("ribbon", at + on, dir)
		sim.place("chest", at + on * 2, dir)
		sim.place("ribbon", at + right * 2, (dir + 3) % 4)
		_check(not sim.accept(at, "moon_glass", at + right * 2), "nothing goes in by the side, facing %d" % dir)
		_check(sim.feeders(at).size() == 2, "two ribbons feed it")
		for i in 4:
			for step in 90:
				sim.accept(at - on * 2, "moon_potion", at - on * 3)
				sim.accept(at + right - on * 2, "moon_glass", at + right - on * 3)
				sim.step(0.05)
		_check(sim.stored("starlight_tonic") >= 2, "both go in and a tonic comes out ahead, facing %d: %d" % [dir, sim.stored("starlight_tonic")])
		var kept = Sim.new()
		kept.from_save(JSON.parse_string(JSON.stringify(sim.to_save())))
		_check(kept.squares_of(at).size() == 4 and kept.beside(at + right - on * 2, dir) == at, "a save brings all of it back")
		_check(sim.dismantle(at) and sim.column(at - on).is_empty() and sim.place("chest", at - on, 0), "taken away, all its ground is free again")
		sim.free()
		kept.free()

	var old = Sim.new()
	old.place("alchemy_table", Vector2i(0, 0), 0)
	_check(old.squares_of(Vector2i.ZERO).size() == 1 and old.accept(Vector2i.ZERO, "moon_glass", Vector2i(-1, 0)), "one from before keeps to its square and its side ways")
	old.free()

	# Leftovers come out in front, beside what was made.
	var still = Sim.new()
	still.place("grand_alembic", Vector2i(0, 0), 0, 0.0, true, true)
	still.place("chest", Vector2i(0, -1), 0)
	still.place("ribbon", Vector2i(1, -1), 0)
	still.place("chest", Vector2i(1, -2), 0)
	for i in 3:
		still.accept(Vector2i.ZERO, "spring_water", Vector2i(0, 2))
		still.accept(Vector2i.ZERO, "moon_potion", Vector2i(1, 2))
	for i in 400:
		still.step(0.05)
	_check(still.machines[Vector2i(0, -1)].contents.get("moon_dew", 0) >= 2, "the dew goes straight ahead")
	_check(still.machines[Vector2i(1, -2)].contents.get("petal_residue", 0) >= 1, "leftovers go out by the second way")
	still.free()

	var altar = Sim.new()
	altar.place("enchanting_altar", Vector2i(0, 0), 0, 0.0, true, true)
	_check(altar.squares_of(Vector2i.ZERO).size() == 8 and Vector2i(-1, 1) in altar.squares_of(Vector2i.ZERO) and Vector2i(2, 0) in altar.squares_of(Vector2i.ZERO), "the altar is four across")
	_check(Sim.doors_of("enchanting_altar", Vector2i.ZERO, 0) == [Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)], "with four doors behind")
	altar.free()

	for id: String in Sim.MACHINES:
		if Sim.MACHINES[id].has("size"):
			var most := 0
			for rid: String in Sim.RECIPES:
				if Sim.RECIPES[rid].machine == id:
					most = maxi(most, Sim.RECIPES[rid]["in"].size())
			_check(int(Sim.MACHINES[id].size[0]) == maxi(most, 2), "%s has a door for each thing that goes in" % id)
	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)
