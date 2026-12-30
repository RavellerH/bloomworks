extends SceneTree
## Chests on chests: how high a pile goes, what may stand on what, how it fills and empties, saves, and what is
## left as it was: ribbons beside it, lifts, floors above.
## Run: godot --headless --path . -s res://tests/test_piles.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	var Sim = load("res://scripts/factory/factory_sim.gd")
	var sim = Sim.new()
	var at := Vector2i(10, 10)
	sim.place("chest", at, 0)
	var those: Array = [at]
	for k in 3:
		var on: Dictionary = sim.stack_on("chest", those[0])
		_check(on.has("cell") and absf(on.h - 1.17 * (k + 1)) < 0.01, "there's room for one more, on top of the highest: %s" % on)
		_check(sim.place("chest", on.cell, k, on.h, false), "it's placed")
		those.append(on.cell)
	_check(sim.stack_on("chest", at) == {"full": true}, "four is as high as it goes")
	for one: Vector2i in those:
		_check(sim.pile(one) == those, "each knows the whole pile, lowest first")
	_check(sim.stack_on("rain_barrel", at).is_empty(), "a barrel doesn't go on a chest")
	# in at the bottom, out at the front of the bottom
	sim.place("ribbon", at + Vector2i(0, 1), 0)
	sim.place("ribbon", at + Vector2i(0, -1), 0)
	_check(sim.beside(at + Vector2i(0, 1), 0) == at, "a ribbon on the ground leads to the lowest")
	sim.machines[at].out_filter = sim.FILTER_NONE
	sim.machines[at].contents = {"stone": 2400}
	_check(sim.accept(at, "wood", at + Vector2i(0, 1)), "a full one passes it up")
	_check(int(sim.machines[those[1]].contents.get("wood", 0)) == 1, "to the next one up")
	sim.machines[those[1]].contents = {}
	sim.machines[those[3]].contents = {"wood": 5}
	for i in 60:
		sim.step(0.1)
	_check(int(sim.machines[those[3]].contents.get("wood", 0)) == 5, "nothing leaves while the lowest keeps things in")
	sim.machines[at].out_filter = "wood"
	for i in 60:
		sim.step(0.1)
	_check(sim.machines[at + Vector2i(0, -1)].item == "wood" and int(sim.machines[those[3]].contents.get("wood", 0)) == 4, "what is on top leaves by the front of the lowest")
	sim.machines[at].contents = {}
	sim.place("ribbon", at + Vector2i(1, 0), 3, 3.0, false)
	_check(sim.beside(at + Vector2i(1, 0), 3) == those[3], "a ribbon on the floor above leads to the one at its height")
	_check(sim.accept(those[3], "honey", at + Vector2i(1, 0)), "led to the top it goes")
	_check(int(sim.machines[at].contents.get("honey", 0)) == 1, "to the bottom as long as there's room")
	# saves
	var kept = Sim.new()
	kept.from_save(JSON.parse_string(JSON.stringify(sim.to_save())))
	_check(kept.pile(at).size() == 4 and int(kept.machines[those[3]].contents.get("wood", 0)) == 4, "a pile is saved as it stands")
	# different kinds and heights
	var mix = Sim.new()
	mix.place("big_trunk", at, 0)
	var on: Dictionary = mix.stack_on("chest", at)
	mix.place("chest", on.cell, 0, on.h, false)
	_check(mix.pile(at).size() == 2 and absf(on.h - 1.38) < 0.01, "a chest stands on a trunk")
	mix.place("alchemy_table", at, 0, 3.0, false)
	_check(mix.can_place("chest", mix.slot_for(at, 0.0)) == false, "its square is taken")
	mix = Sim.new()
	mix.place("cistern", at, 0)
	_check(mix.stack_on("rain_barrel", at).has("cell") and mix.stack_on("chest", at).is_empty(), "liquids go on liquids")
	mix = Sim.new()
	mix.place("chest", at, 0)
	mix.place("cauldron", mix.slot_for(at, 3.0), 0, 3.0, false)
	on = mix.stack_on("chest", at)
	mix.place("chest", on.cell, 0, on.h, false)
	_check(mix.stack_on("chest", at) == {"full": true}, "not into what stands on the floor above")
	# a lift beside it still goes to the floor above
	mix = Sim.new()
	mix.place("chest", at, 0)
	on = mix.stack_on("chest", at)
	mix.place("chest", on.cell, 0, on.h, false)
	mix.place("ribbon_lift", at + Vector2i(0, 1), 0)
	_check(mix.beside(at + Vector2i(0, 1), 0) == at, "a lift leads to the lowest, not halfway up")
	for one in [sim, kept, mix]:
		one.free()
	if _failures.is_empty():
		print("PILES TESTS PASSED")
	for f in _failures:
		printerr("FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)
