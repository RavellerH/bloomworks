extends SceneTree
## Headless test for cooking at home: every dish can be made by hand or all at once, what goes in is taken only when
## it's done, leaving half-way costs nothing, it's eaten or kept, furniture in the way comes back, and a stove with a
## wall before it says so.
## Run: godot --headless --path . -s res://tests/test_home_kitchen.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	for i in 30:
		await process_frame
	var F: Node = root.get_node("Factory")
	var decor: Node = root.get_node("Decor")
	var K: Node = main.build.home_kitchen
	var home: Script = load("res://scripts/build/home_kitchen.gd")
	var at := Vector3(6, 0, 14)
	at.y = load("res://scripts/world/island.gd").height(at.x, at.z)
	var stove: int = decor.place("wood_stove", at, 0.0)
	var chair: int = decor.place("chair", at + Vector3(0.2, 0, 1.3), 0.0)
	main.player.global_position = at + Vector3(0, 0.1, 1.0)
	await physics_frame
	await physics_frame
	for id: String in K.MEALS:
		_check(F.ITEMS[id].kind == "treat" and ResourceLoader.exists("res://assets/ui/icons/item_%s.png" % id) and load("res://scripts/town/shops.gd").WORTH.has(id), "%s is a thing" % id)
		_check(K.MEALS[id].card.size() == K.MEALS[id].steps.size() + 1, "%s has a line for each step" % id)
		_check("Wood Stove" in load("res://scripts/ui/ui_kit.gd").how_to_get(id), "it says how %s is come by" % id)
		for item: String in K.MEALS[id]["in"]:
			F.totals[item] = 0
	main._home.use(stove)
	_check(K._menu != null and main.player.controls_locked, "it asks what it shall be")
	K._shut()
	_check(not main.player.controls_locked, "or nothing today")
	K._at = stove
	K.begin("moonroot_soup")
	_check(not K.busy(), "not without roots")

	var by_hand := 0
	for id: String in K.MEALS:
		for item: String in K.MEALS[id]["in"]:
			F.totals[item] = int(K.MEALS[id]["in"][item])
		F.totals[id] = 0
		K._at = stove
		K.begin(id)
		_check(K.busy() and main.player.controls_locked and not main.build.get_parent().find_children("*", "DecorView", true, false)[0]._nodes[chair].visible, "%s: at the table, and the chair makes room" % id)
		if by_hand == 0:
			K.end()
			_check(not K.busy() and home.can(id) and F.totals[id] == 0, "walking off costs nothing")
			K.begin(id)
		by_hand += 1
		if id in ["roast_pumpkin", "cheese_omelette"]:
			var t := 0.0
			while K.busy() and K.steps[K._step] != "served" and t < 30.0:
				await create_timer(0.05).timeout
				t += 0.05
				K._held = K.steps[K._step] == "glow"
				if K.steps[K._step] == "mix":
					K._point = K._cam.unproject_position(K.to_global(K.PAN + Vector3(cos(t * 9.0), 0, sin(t * 9.0)) * 0.08))
				elif K.steps[K._step] != "glow":
					K._press()
			K._held = false
			_check(t < 30.0, "%s can be made by hand: %.1f seconds" % [id, t])
			print("%s: %.1f seconds" % [id, t])
		else:
			K._go(K.steps.size() - 1)
		_check(F.totals[id] == 1 and K.MEALS[id]["in"].keys().all(func(item: String) -> bool: return F.totals[item] == 0), "%s is in the bag, and what went into it isn't" % id)
		if by_hand % 2:
			K._eat()
			_check(F.totals[id] == 0, "eaten")
		else:
			K._keep()
			_check(F.totals[id] == 1, "kept")
		_check(not K.busy() and not main.player.controls_locked and main.player._spell.work.is_empty() and main.build.get_parent().find_children("*", "DecorView", true, false)[0]._nodes[chair].visible, "and away from it again")
		await process_frame

	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4, 4, 0.2)
	wall.add_child(shape)
	main.add_child(wall)
	wall.global_position = at + Vector3(0, 1, 1.3)
	await physics_frame
	await physics_frame
	F.totals.moonroot = 2
	F.totals.milk = 1
	K.begin("moonroot_soup")
	_check(not K.busy() and not main.player.controls_locked and F.totals.moonroot == 2, "no room before a wall")

	print("PASS" if _failures.is_empty() else "FAIL")
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)
