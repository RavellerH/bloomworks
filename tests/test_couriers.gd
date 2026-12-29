extends SceneTree
## Headless test for carriages, rafts and moonrail trains: ways, loads, coming back full, rails and saves.
## Run: godot --headless --path . -s res://tests/test_couriers.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run(f: Node, seconds: float) -> void:
	for i in int(seconds * 10.0):
		f.step(0.1)


func _init() -> void:
	await process_frame
	var f: Node = root.get_node("Factory")
	f.set_physics_process(false)
	var a := Vector2i(0, 0)
	var b := Vector2i(50, 0)

	# --- a carriage only goes where it has been driven ---
	f.place("carriage_stop", a, 0)
	f.place("carriage_stop", b, 0)
	f.machines[a].contents = {"wood": 200}
	_check(not f.set_link(a, b), "no way there yet")
	f.add_road(a, b, PackedVector3Array([f.cell_to_world(a), Vector3(50, 0, 40), f.cell_to_world(b)]))
	_check(f.set_link(a, b), "a way once driven")
	var long: float = f.way(a, b)[1]
	_check(long > 120.0 and f.way(b, a)[0][0] == f.cell_to_world(b) and is_equal_approx(f.way(b, a)[1], long), "the way goes round, and back again")
	_run(f, 1.0)
	_check(f.machines[a].cargo.get("wood", 0) == 120 and f.machines[a].contents.wood == 80, "it takes a load of 120")
	_run(f, long / 10.0)
	_check(f.machines[b].contents.get("wood", 0) == 120 and f.machines[a].cargo.is_empty(), "and sets it down")
	_check(f.machines[a].trip > 1.0 and f.machines[a].contents.wood == 80, "then has to come home first")
	_run(f, long / 5.0 + 2.0)
	_check(f.machines[b].contents.wood == 200, "and takes the rest")

	# --- two stops that send to each other share one carriage ---
	f.machines[a].contents = {"stone": 30}
	f.machines[b].contents = {"clay": 50}
	_run(f, long / 10.0 + 2.0)
	_check(f.set_link(b, a) and f.shares(a) and f.shares(b), "they share")
	_run(f, long / 5.0 + 6.0)
	_check(f.machines[b].contents.get("stone", 0) == 30 and f.machines[a].contents.get("clay", 0) + f.machines[a].cargo.get("clay", 0) == 50, "it comes back full: %s %s" % [f.machines[a], f.machines[b]])
	_check(f.machines[b].trip < 0.0, "the other one's carriage stays in")

	# --- nothing is lost on the road ---
	f.set_link(b, b)
	f.machines[a].contents = {"wood": 10}
	f.machines[a].trip = -1.0
	f.machines[a].cargo = {}
	f.machines[b].contents = {}
	_run(f, 1.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(f.to_save()))
	f.from_save(kept)
	_check(f.machines[a].cargo.get("wood", 0) == 10 and f.link_of(a) == b and is_equal_approx(snappedf(f.way(a, b)[1], 0.1), snappedf(long, 0.1)), "a save keeps the load, the link and the way")
	f.remove(b)
	_run(f, 0.2)
	_check(f.machines[a].contents.get("wood", 0) == 10 and f.machines[a].trip < 0.0, "with the stop gone it brings its load back")
	var room: int = int(f.MACHINES[f.machines[a].type].slots) * f.STACK
	f.machines[a].contents = {"wood": room}
	f.machines[a].cargo = {"plank": 7}
	f.machines[a].trip = 0.5
	_run(f, 0.2)
	_check(f.slots_used(a) <= int(f.MACHINES[f.machines[a].type].slots) and f.machines[a].cargo.get("plank", 0) == 7, "a full stop isn't filled over the brim")
	f.machines[a].contents = {"wood": 10}
	_run(f, 0.2)
	_check(f.machines[a].contents.get("plank", 0) == 7 and f.machines[a].cargo.is_empty(), "and what waited comes in when there's room")
	f.creative = true
	f.dismantle(a)

	# --- moonrail ---
	var s1 := Vector2i(0, 0)
	var s2 := Vector2i(60, 6)
	f.place("moonrail_station", s1, 0)
	for x: int in [15, 30, 45]:
		f.place("moonrail_post", Vector2i(x, x / 15), 0)
	_check(f.rails_of(Vector2i(30, 2)).size() == 2 and f.rails_of(s1).size() == 1, "posts join up in a line")
	_check(f.way(s1, s2).is_empty(), "no far station yet")
	f.place("moonrail_station", s2, 0)
	_check(not f.way(s1, s2).is_empty() and absf(f.way(s1, s2)[1] - 121.0) < 4.0, "the line is whole: %s" % [f.way(s1, s2).slice(1)])
	_check(f.set_link(s1, s2), "stations link")
	f.machines[s1].contents = {"plank": 350}
	_run(f, 1.0)
	_check(f.machines[s1].cargo.get("plank", 0) == 300, "a train takes 300")
	_run(f, 6.0)
	_check(f.machines[s2].contents.get("plank", 0) == 300, "and is quick about it")
	var edits: Script = load("res://scripts/build/edits.gd")
	var e = edits.new()
	var mid := Vector2i(30, 2)
	e.change([["machine", mid]], func(): f.dismantle(mid))
	_check(f.way(s1, s2).is_empty() and f.rails_of(Vector2i(15, 1)).size() == 1, "a post gone breaks the line")
	_check(f.link_of(s1) == s2, "but not the wish to go there")
	e.undo()
	_check(f.rails_of(mid).size() == 2 and not f.way(s1, s2).is_empty(), "undo mends it")
	f.from_save(JSON.parse_string(JSON.stringify(f.to_save())))
	_check(not f.way(s1, s2).is_empty(), "rails survive a save")
	f.place("moonrail_post", Vector2i(60, 60), 0)
	_check(f.rails_of(Vector2i(60, 60)).is_empty(), "too far away to join")

	for x in _failures:
		print("FAIL: ", x)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
