extends SceneTree
## Headless test for how machines show that they work: runes that follow the batch, things that hop in and out,
## rose when stuck, dark when there is nothing to do; and the factory none the wiser.
## Run: godot --headless --path . -s res://tests/test_workings.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.0).timeout
	var f: Node = root.get_node("Factory")
	f.creative = true
	f.set_physics_process(false)
	var w: Node3D = main.build.raising.machines.workings
	w.view.set_process(false)
	var at := Vector2i(30, 30)
	var eye: Vector3 = f.cell_to_world(at) + Vector3(0, 4, 6)
	f.build("ribbon", at + Vector2i(-1, 0), 1, 0.0, true)
	f.build("cauldron", at, 1, 0.0, true)
	f.build("chest", at + Vector2i(1, 0), 1, 0.0, true)
	f.select_recipe(at, "moon_potion")
	w.view._machine_nodes[at].visible = true
	w.work(1.0, 0.0, eye)
	_check(w._of.has(at) and w._of[at].state != "work", "with nothing in it, it isn't at work")
	_check(not w._of.has(at + Vector2i(1, 0)), "a chest has no runes")

	f.accept(at + Vector2i(-1, 0), "moonpetal", at + Vector2i(-2, 0))
	var went_in := false
	var came_out := false
	var worked := false
	var last := 0.0
	for i in 400:
		f.step(1.0 / 60.0)
		w.work(1.0 / 60.0, i / 60.0, eye)
		went_in = went_in or w.hopping.has("moonpetal")
		came_out = came_out or w.hopping.has("moon_potion")
		if w._of[at].state == "work":
			worked = true
			last = maxf(last, float(f.machines[at].timer) / w._of[at].long)
	_check(went_in, "the petal hops in off the ribbon")
	_check(worked and last > 0.9, "the runes follow the batch to its end")
	_check(came_out, "the potion shows itself when it's done")
	_check(int(f.machines[at + Vector2i(1, 0)].contents.get("moon_potion", 0)) == 1, "one petal, one potion, whatever was shown")
	_check(w.hopping.is_empty(), "and nothing stays in the air")

	f.remove(at + Vector2i(1, 0))
	for n in 2:
		f.accept(at + Vector2i(-1, 0), "moonpetal", at + Vector2i(-2, 0))
		for i in 260:
			f.step(1.0 / 60.0)
			w.work(1.0 / 60.0, i / 60.0, eye)
	_check(w._of[at].state == "stuck", "with nowhere to put it, it is stuck")

	w.work(1.0, 0.0, eye + Vector3(500, 0, 0))
	_check(w._dials.visible_instance_count == 0 and w._of.is_empty(), "far off nothing is drawn")
	var body: Node3D = w.view._machine_nodes[at].get_node_or_null("Joined")
	_check(body == null or body.scale == Vector3.ONE, "and it stands at its own size")
	f.remove(at)
	w.work(1.0, 0.0, eye)
	_check(not w._of.has(at), "taken away, it is forgotten")

	print("PASS test_workings" if _failures.is_empty() else "FAIL test_workings: " + ", ".join(_failures))
	quit(0 if _failures.is_empty() else 1)
