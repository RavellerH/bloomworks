extends SceneTree
## Headless test for pipes: joining, sharing, pouring, burrows, gates, mixing, taking down and saves.
## Run: godot --headless --path . -s res://tests/test_brooks.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run(f: Node, seconds: float) -> void:
	for i in int(seconds * 20.0):
		f.step(0.05)


func _init() -> void:
	await process_frame
	var f: Node = root.get_node("Factory")
	f.set_physics_process(false)
	f.totals = {}

	# A barrel pours into a pipe that bends round to a cistern, past a ribbon it must leave alone.
	f.place("rain_barrel", Vector2i(0, 0), 1)
	f.machines[Vector2i(0, 0)].contents = {"spring_water": 60}
	for c: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, 1), Vector2i(3, 2)]:
		f.place("brook_pipe", c, 0)
	f.place("cistern", Vector2i(3, 3), 1)
	f.place("ribbon", Vector2i(2, 1), 2)      # starts at a pipe: that one it does feed
	f.place("ribbon", Vector2i(1, -1), 1)     # goes past
	_run(f, 0.1)
	_check(f.brooks.size() == 1 and f.brook_at(Vector2i(3, 2)).room == 25, "five pipes, one brook")
	_run(f, 40.0)
	_check(f.machines[Vector2i(1, -1)].item == "", "nothing leaks onto a ribbon going by")
	_check(f.machines[Vector2i(2, 1)].item == "spring_water", "a ribbon that starts at a pipe is fed")
	var got: int = f.machines[Vector2i(3, 3)].contents.get("spring_water", 0)
	_check(got + f.machines[Vector2i(0, 0)].contents.get("spring_water", 0) + f.brook_at(Vector2i(1, 0)).amount + 1 == 60 and got > 50, "every measure is accounted for: %d" % got)
	_check(not f.accept(Vector2i(1, 0), "wood", Vector2i(0, 0)), "no timber in the pipes")

	# One liquid at a time, and a processor takes only what it wants.
	f.remove(Vector2i(3, 3))
	f.remove(Vector2i(2, 1))
	f.machines[Vector2i(0, 0)].contents = {"spring_water": 10}
	_run(f, 8.0)
	_check(f.brook_at(Vector2i(2, 0)).amount > 5 and not f.accept(Vector2i(3, 2), "honey", Vector2i(9, 9)), "honey won't go in with water")
	f.place("grand_alembic", Vector2i(3, 3), 2)
	f.machines[Vector2i(3, 3)].in_items = {"moon_potion": 1}
	_run(f, 1.0)
	_check(f.machines[Vector2i(3, 3)].recipe == "moon_dew", "the alembic drinks its two and starts")

	# A gate cuts it in two; both halves keep what they had.
	var before: int = f.brook_at(Vector2i(1, 0)).amount
	f.remove(Vector2i(2, 0))
	f.place("brook_gate", Vector2i(2, 0), 0)
	_run(f, 0.05)
	var whole: int = f.brook_at(Vector2i(1, 0)).amount
	_check(f.brooks.size() == 1 and whole <= before, "a gate is a pipe")
	f.set_gate(Vector2i(2, 0), true)
	_check(f.brook_at(Vector2i(1, 0)) != f.brook_at(Vector2i(3, 0)), "shut, it parts them")
	f.set_gate(Vector2i(2, 0), false)
	_check(f.brook_at(Vector2i(1, 0)) == f.brook_at(Vector2i(3, 0)), "open, it joins them")

	# Burrows go under what is in the way, only when they face each other.
	f.place("brook_burrow", Vector2i(20, 0), 1)
	f.place("chest", Vector2i(22, 0), 0)
	f.place("brook_burrow", Vector2i(25, 0), 3)
	f.place("brook_pipe", Vector2i(26, 0), 0)
	f.place("brook_pipe", Vector2i(19, 0), 0)
	_check(f.brook_at(Vector2i(19, 0)) == f.brook_at(Vector2i(26, 0)) and f.brook_at(Vector2i(19, 0)).cells.size() == 4, "under the chest and out")
	f.place("brook_burrow", Vector2i(20, 5), 1)
	f.place("brook_burrow", Vector2i(24, 5), 1)
	_check(f.burrow_end(Vector2i(20, 5)) == Vector2i(20, 5), "not to one that faces away")

	# Up a storey, but not two.
	f.place("brook_pipe", Vector2i(40, 0), 0, 0.0)
	f.place("brook_pipe", Vector2i(41, 0), 0, 3.0, false)
	f.place("brook_pipe", Vector2i(42, 0), 0, 9.0, false)
	_check(f.brook_at(Vector2i(40, 0)).cells.size() == 2, "water climbs one storey at a time")

	# Mixing by joining: the greater stays, the lesser goes in the bag. Taking down gives back.
	f.place("brook_pipe", Vector2i(60, 0), 0)
	f.place("brook_pipe", Vector2i(62, 0), 0)
	for i in 4:
		f.accept(Vector2i(60, 0), "honey", Vector2i(0, 9))
	for i in 2:
		f.accept(Vector2i(62, 0), "moon_dew", Vector2i(0, 9))
	f.place("brook_pipe", Vector2i(61, 0), 0)
	_check(f.brook_at(Vector2i(61, 0)).liquid == "honey" and f.brook_at(Vector2i(61, 0)).amount == 4 and f.totals.get("moon_dew", 0) == 2, "honey stays, the dew is hers")
	f.from_save(JSON.parse_string(JSON.stringify(f.to_save())))
	_check(f.brook_at(Vector2i(61, 0)).liquid == "honey" and f.brook_at(Vector2i(61, 0)).amount == 4, "a save keeps what is in the pipes")
	for x in 3:
		f.dismantle(Vector2i(60 + x, 0))
	_check(f.totals.get("honey", 0) == 4, "taken down, it all comes back: %s" % [f.totals])

	for x in _failures:
		print("FAIL: ", x)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
