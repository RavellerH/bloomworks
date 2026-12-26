extends SceneTree
## Headless test for Starshards and Golden Sprouts: where they lie, taking them, and what they do for a machine.
## Run: godot --headless --path . -s res://tests/test_finds.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _made(f: Node, cell: Vector2i, seconds: float) -> int:
	f.machines[cell + Vector2i(0, -1)].contents = {}
	for i in int(seconds * 20.0):
		if f.MACHINES[f.machines[cell].type].get("role", "") == "processor" and f.machines[cell].recipe == "" and f.machines[cell].in_items.is_empty():
			f.accept(cell, "moonpetal", cell + Vector2i(0, 1))
		f.step(0.05)
	var n := 0
	for k in f.machines[cell + Vector2i(0, -1)].contents.values():
		n += k
	return n


func _init() -> void:
	await process_frame
	var f: Node = root.get_node("Factory")
	var finds: Node = root.get_node("Finds")
	f.set_physics_process(false)
	f.totals = {}
	var spots: Dictionary = finds.spots()
	_check(finds.count("starshard") >= 30 and finds.count("golden_sprout") >= 10, "enough to look for: %d and %d" % [finds.count("starshard"), finds.count("golden_sprout")])
	for id: String in spots:
		_check((f.ITEMS.has(finds.item_of(id)) or finds.item_of(id) in ["diary_page", "old_thing"]) and not is_nan(spots[id].y) and (spots[id].y > Island.SEA_LEVEL) != (finds.item_of(id) in ["moon_pearl", "lost_goods"]), "%s lies where it should" % id)
	var one: String = spots.keys()[0]
	_check(finds.take(one) and not finds.take(one) and f.totals.starshard == 1, "taken once")
	finds.from_save(JSON.parse_string(JSON.stringify(finds.to_save())))
	_check(finds.taken.has(one) and finds.count("starshard", true) == 1, "and remembered")

	var old: GDScript = load("res://scripts/world/old_things.gd")
	_check(finds.count("old_thing") == old.ALL.size() and old.ALL.size() == old.WHO.size() * 3, "every old thing lies somewhere")
	for id: String in old.ALL:
		_check(Biomes.dominant(spots["old_thing:" + id].x, spots["old_thing:" + id].z) == old.ALL[id][2] and ResourceLoader.exists("res://assets/sites/old_%s.glb" % id) and ResourceLoader.exists("res://assets/ui/icons/old_%s.png" % id), "%s is where the journal says" % id)
	f.totals = {}
	for who: String in old.WHO:
		_check(old.mine(who).size() == 3, "three of %s's" % who)
		for id: String in old.mine(who):
			_check(not old.whole(who) and old.page(id).is_empty() and finds.take("old_thing:" + id), "%s picked up" % id)
		_check(old.whole(who) and old.page(old.mine(who)[0])[0] == old.WHO[who].name, "and then it's known whose they were")
		for item: String in old.WHO[who].gives:
			_check(int(f.totals.get(item, 0)) >= old.WHO[who].gives[item], "with %s" % item)
	_check(old.wholes() == 6 and not f.totals.has("old_thing"), "all six")

	var pot := Vector2i(0, 0)
	f.place("cauldron", pot, 0)
	f.place("big_trunk", pot + Vector2i(0, -1), 0)
	f.machines[pot + Vector2i(0, -1)].out_filter = "none"
	var slow := _made(f, pot, 60.0)
	f.totals = {"starshard": 5, "golden_sprout": 2}
	f.set_charms(pot, 3, false)
	_check(f.totals.starshard == 2, "three shards out of the bag")
	var quick := _made(f, pot, 60.0)
	_check(quick > slow * 2.1 and quick < slow * 2.7, "two and a half times as quick: %d then %d" % [slow, quick])
	f.set_charms(pot, 3, true)
	var double := _made(f, pot, 60.0)
	_check(absi(double - quick * 2) <= 3 and f.totals.golden_sprout == 1, "and twice as much: %d" % double)
	f.set_charms(pot, 9, true)
	_check(f.machines[pot].shards == 3 and f.totals.starshard == 2, "no more than three")
	var edits: Script = load("res://scripts/build/edits.gd")
	var e = edits.new()
	e.change([["machine", pot]], func(): f.dismantle(pot))
	_check(f.totals.starshard == 5 and f.totals.golden_sprout == 2, "taken down, they come back")
	e.undo()
	_check(f.machines[pot].shards == 3 and f.machines[pot].sprout and f.totals.starshard == 2, "undo puts them in again")
	f.from_save(JSON.parse_string(JSON.stringify(f.to_save())))
	_check(f.machines[pot].shards == 3 and f.machines[pot].sprout, "saved")
	f.set_charms(pot, 0, false)
	_check(f.totals.starshard == 5 and f.totals.golden_sprout == 2, "all out again")
	f.place("chest", Vector2i(9, 9), 0)
	f.set_charms(Vector2i(9, 9), 1, true)
	_check(f.totals.starshard == 5 and not f.takes_charms(Vector2i(9, 9)), "a chest has no use for them")
	f.source_nodes[Vector2i(20, 0)] = "wood"
	f.place("gatherer", Vector2i(20, 0), 0)
	f.place("chest", Vector2i(20, -1), 0)
	f.set_charms(Vector2i(20, 0), 1, true)
	_check(absi(_made(f, Vector2i(20, 0), 40.0) - 60) <= 4, "a gatherer gathers half as fast again, two at a time")

	for x in _failures:
		print("FAIL: ", x)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
