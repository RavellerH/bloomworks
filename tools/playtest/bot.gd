extends SceneTree
## Somebody to play the game while nobody is looking: walks, builds, talks, sleeps, rides and mashes keys
## with real key presses, and writes down whatever goes wrong with a picture of it.
## Run it through tools/playtest/play.py, which gives it a save folder of its own.

const SLOT := "playtest"
const PANELS := {"build_menu": KEY_TAB, "wardrobe": KEY_C, "toggle_minimap": KEY_M, "toggle_bag": KEY_I, "quest_log": KEY_J, "toggle_world_map": KEY_N, "photo": KEY_K, "toggle_help": KEY_H, "graces": KEY_G, "release_mouse": KEY_ESCAPE}
const MASH := [KEY_E, KEY_Q, KEY_TAB, KEY_C, KEY_M, KEY_I, KEY_J, KEY_N, KEY_K, KEY_H, KEY_G, KEY_F, KEY_V, KEY_R, KEY_T, KEY_P, KEY_X, KEY_B, KEY_Z, KEY_Y, KEY_SPACE, KEY_ESCAPE, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER]
const LOCKED_TOO_LONG := 45.0

var out := OS.get_environment("BLOOM_PLAYTEST")
var rng := RandomNumberGenerator.new()
var main: Node
var player: CharacterBody3D
var town: Node
var factory: Node
var found := {}              # what went wrong -> [times, picture, where, what she was doing]
var story: Array[String] = []
var doing := "starting"
var played := 0.0
var _minutes := 0.0
var _sunk := 0.0
var _falling := 0.0
var _locked := 0.0
var _shut_in := 0.0
var _look := 0.0
var _last_tick := 0
var _shape := PhysicsShapeQueryParameters3D.new()
var _asleep := false
var _weighed := 0.0
var _seen_before := {}       # what looked wrong at the last look: it has to stay wrong to count
var _seen_now := {}
var _isle: Script            # loaded when the game is there: they lean on its autoloads
var _lands: Script


func _init() -> void:
	await process_frame
	if out == "":
		print("Run tools/playtest/play.py: it keeps this away from your own saves")
		quit(1)
		return
	rng.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	var minutes := float(OS.get_environment("MINUTES")) if OS.has_environment("MINUTES") else 10.0
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(1.5)
	for n in main.get_children():
		if n.has_method("_dismiss"):
			n.queue_free()
	await wait(1.0)
	root.size = Vector2i(1280, 720)
	player = main.player
	_isle = load("res://scripts/world/island.gd")
	_lands = load("res://scripts/world/biomes.gd")
	town = root.get_node("Town")
	factory = root.get_node("Factory")
	var state: Node = root.get_node("StoryState")
	state.witch_name = "Mika"
	for flag: String in ["cloud_open", "cloud_met", "cloud_broom", "cloud_down"]:
		state.set_flag(flag)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.start_new_game(SLOT)
	await wait(1.0)
	if OS.get_environment("LATER") == "1":   # a game some way in
		state.set_flag("guide_done")
		factory.add_items("stone", 200)
		factory.add_items("moon_potion", 20)
	_shape.shape = SphereShape3D.new()
	_shape.shape.radius = 0.12
	_shape.collision_mask = 1
	_shape.exclude = [player.get_rid()]
	_minutes = town.minutes
	physics_frame.connect(_sense)
	var errands := {_visit: 5, _follow_arrow: 4, _panels: 3, _mash: 4, _build: 4, _roam: 3, _fly: 3, _spell: 2, _sit: 2, _sleep: 1, _swim: 1, _stairs: 2, _save_load: 1, _shop: 3, _cable: 1, _school: 1, _under: 1, _train: 1, _poke: 3, _mere: 1}
	var bag: Array = []
	for errand: Callable in errands:
		for i in errands[errand]:
			bag.append(errand)
	var only := OS.get_environment("ONLY")
	if only != "":
		bag = [Callable(self, "_" + only)]
	while played < minutes * 60.0:
		var errand: Callable = bag[rng.randi() % bag.size()]
		doing = String(errand.get_method()).trim_prefix("_")
		note("%s from %s, day %d %s" % [doing, _where(), town.day(), town.clock_text()])
		await errand.call()
		await _free_her()
	_report()
	quit()


# ---- hands ----

func wait(t: float) -> void:
	await create_timer(t).timeout


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame


func tap(code: Key, after := 0.3) -> void:
	await key(code, true)
	await key(code, false)
	await wait(after)


func click(button := MOUSE_BUTTON_LEFT, at := Vector2(640, 360)) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await process_frame
	await wait(0.25)


func note(text: String) -> void:
	story.append("%5.0f s  %s" % [played, text])
	print("| ", story[-1])


func face(to: Vector3) -> void:
	var d := to - (player.global_position + Vector3(0, 1.5, 0))
	player._yaw.rotation.y = atan2(-d.x, -d.z)
	player._pitch.rotation.x = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.9, 0.5)


## Walks there as a player would, sidestepping and hopping when something is in the way.
func go(to: Vector3, near := 1.5, limit := 25.0) -> bool:
	var t := 0.0
	var still := 0.0
	var tries := 0
	await key(KEY_W, true)
	while t < limit:
		var d := to - player.global_position
		if Vector2(d.x, d.z).length() < near or player.controls_locked:
			break
		player._yaw.rotation.y = atan2(-d.x, -d.z)
		var was := player.global_position
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		still = still + 1.0 / Engine.physics_ticks_per_second if was.distance_to(player.global_position) < 0.008 else 0.0
		if still > 0.8:
			still = 0.0
			tries += 1
			if tries > 6:
				break
			var side := KEY_A if tries % 2 else KEY_D
			await key(KEY_SPACE, true)
			await key(side, true)
			await wait(0.35 * tries)
			await key(side, false)
			await key(KEY_SPACE, false)
	await key(KEY_W, false)
	var left := to - player.global_position
	return Vector2(left.x, left.z).length() < near + 0.7


func put(at: Vector3) -> void:
	player.set_flying(false)
	player.global_position = at
	player.velocity = Vector3.ZERO
	await wait(0.6)


# ---- errands ----

func _visit() -> void:
	var all := get_nodes_in_group("npc").filter(func(n: Node) -> bool: return n.visible and not town.away(n._place) and n._route.is_empty())
	if all.is_empty():
		return
	var who: Node3D = all[rng.randi() % all.size()]
	note("to %s at %s" % [who.id, who._place])
	await put(who.global_position - who._model.global_basis.z * 3.0 + Vector3(0, 0.4, 0))
	face(who.global_position + Vector3(0, 1.3, 0))
	await wait(0.4)
	var aimed := false
	for k in 12:
		player._pitch.rotation.x = 0.1 - k * 0.04
		await wait(0.1)
		if main.build.aimed_object.begins_with("npc|"):
			aimed = true
			break
	if not aimed:
		note("could not get at %s (aims at '%s')" % [who.id, main.build.aimed_object])
		await go(who.global_position, 1.6, 3.0)
	await tap(KEY_E, 0.8)
	for k in rng.randi_range(4, 16):
		if not player.controls_locked:
			break
		if rng.randf() < 0.25:
			await tap([KEY_1, KEY_2, KEY_3][rng.randi() % 3], 0.4)
		await tap(KEY_E, 0.5)


func _follow_arrow() -> void:
	var to: Vector3 = main._guide.target()
	if to == Vector3.INF:
		return
	if to.distance_to(player.global_position) > 60.0:
		await put(_ground(to + Vector3(8, 0, 8)))
	var got := await go(to, 2.0, 20.0)
	note("the arrow: %s, %s" % [main._hud._quest_text.text.left(70), "there" if got else "not reached, %.0f m off" % to.distance_to(player.global_position)])
	await tap(KEY_E, 0.8)
	for k in 8:
		if not player.controls_locked:
			break
		await tap(KEY_E, 0.5)


func _panels() -> void:
	for k in 4:
		var name: String = PANELS.keys()[rng.randi() % PANELS.size()]
		note("opens %s" % name)
		await tap(PANELS[name], 1.2)
		for j in rng.randi_range(0, 4):
			var buttons := _buttons()
			if buttons.is_empty():
				break
			var b: Button = buttons[rng.randi() % buttons.size()]
			if b.text.to_lower().contains("quit") or b.text.to_lower().contains("title"):
				continue
			b.pressed.emit()
			await wait(1.1)
		await tap(PANELS[name], 0.5)
		await _free_her()


func _mash() -> void:
	var keys: Array[String] = []
	for k in 30:
		var code: Key = MASH[rng.randi() % MASH.size()]
		keys.append(OS.get_keycode_string(code))
		await tap(code, rng.randf_range(0.03, 0.5))
		if rng.randf() < 0.15:
			await click()
			keys.append("click")
	note("mashed " + " ".join(keys))


func _build() -> void:
	if main.build.menu_open:
		return
	await put(_ground(Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(0, 40))))
	var kinds: Array = factory.MACHINES.keys()
	for k in 4:
		var what: String = kinds[rng.randi() % kinds.size()]
		main.build.set_tool(what)
		player._yaw.rotation.y = rng.randf() * TAU
		player._pitch.rotation.x = -0.45
		await wait(0.4)
		for turn in rng.randi_range(0, 3):
			await tap(KEY_R, 0.1)
		var before: int = factory.machines.size()
		await click()
		note("puts up %s: %s" % [what, "done" if factory.machines.size() > before else "'%s'" % main.build.message])
		if rng.randf() < 0.3:
			await tap(KEY_Z, 0.3)
			await tap(KEY_Y, 0.3)
		await tap(KEY_Q, 0.2)
		if rng.randf() < 0.4:
			await tap(KEY_E, 0.6)
			await _free_her()
		if rng.randf() < 0.4:
			await click(MOUSE_BUTTON_RIGHT)


func _roam() -> void:
	var spots: Array = [Vector3(0, 0, 0), Vector3(-46, 0, 70), Vector3(0, 0, -86)]
	for id: String in _lands.LIST:
		var c: Variant = _lands.LIST[id].get("center", _lands.LIST[id].get("at", null))
		if c is Vector2:
			spots.append(Vector3(c.x, 0, c.y))
		elif c is Vector3:
			spots.append(c)
	var to: Vector3 = spots[rng.randi() % spots.size()]
	await put(_ground(to + Vector3(rng.randf_range(-25, 25), 0, rng.randf_range(-25, 25))))
	if rng.randf() < 0.5:
		await key(KEY_SHIFT, true)
	for k in 4:
		var a := rng.randf() * TAU
		await go(player.global_position + Vector3(cos(a), 0, sin(a)) * 18.0, 2.0, 6.0)
		await tap(KEY_E, 0.4)
		if rng.randf() < 0.4:
			await tap(KEY_SPACE, 0.5)
	await key(KEY_SHIFT, false)


func _fly() -> void:
	if not player.flying:
		await tap(KEY_F, 0.5)
	await key(KEY_SPACE, true)
	await wait(rng.randf_range(0.5, 3.0))
	await key(KEY_SPACE, false)
	await key(KEY_W, true)
	for k in 5:
		player._yaw.rotation.y += rng.randf_range(-0.8, 0.8)
		await wait(1.0)
	await key(KEY_W, false)
	if rng.randf() < 0.5:
		await tap(KEY_F, 2.5)
	else:
		await key(KEY_CTRL, true)
		await wait(6.0)
		await key(KEY_CTRL, false)


func _spell() -> void:
	await key(KEY_ALT, true)
	await wait(0.4)
	var e := InputEventMouseMotion.new()
	e.relative = Vector2.from_angle(rng.randf() * TAU) * 120.0
	Input.parse_input_event(e)
	await wait(1.2)
	await key(KEY_ALT, false)
	await wait(1.5)


func _sit() -> void:
	var seats: Array = []
	for id in town.NPCS:
		for e: Array in town.NPCS[id].schedule:
			if e[2] == "sit" and not town.away(e[1]):
				seats.append(e[1])
	if seats.is_empty():
		return
	var place: Array = town.place(seats[rng.randi() % seats.size()])
	await put(Vector3(place[0]) + Vector3(place[1]).normalized() * 1.8 + Vector3(0, 0.4, 0))
	face(Vector3(place[0]) + Vector3(0, 0.5, 0))
	await wait(0.4)
	await tap(KEY_E, 2.0)
	await _free_her()
	await key(KEY_W, true)
	await wait(0.6)
	await key(KEY_W, false)


func _sleep() -> void:
	var day: int = town.day()
	_asleep = true
	main._sleep()
	for k in 8:
		await tap([KEY_E, KEY_SPACE, KEY_Q][k % 3], 0.3)
	await wait(4.0)
	_asleep = false
	_minutes = town.minutes
	if town.day() != day + 1:
		trouble("one sleep took %d days" % (town.day() - day))


func _swim() -> void:
	await put(Vector3(-110, 0.5, 25))
	await wait(1.0)
	await key(KEY_W, true)
	await key(KEY_CTRL, true)
	await wait(2.5)
	await key(KEY_CTRL, false)
	await key(KEY_SPACE, true)
	await wait(3.0)
	await key(KEY_SPACE, false)
	await key(KEY_W, false)
	await tap(KEY_F, 1.5)


func _stairs() -> void:
	var k: int = rng.randi() % _isle.STAIRS.size()
	var stair: Array = _isle.stair(k)
	var ends: Array = stair.filter(func(v: Variant) -> bool: return v is Vector3 or v is Vector2)
	if ends.size() < 2:
		return
	var a: Vector3 = ends[0] if ends[0] is Vector3 else Vector3(ends[0].x, 0, ends[0].y)
	var b: Vector3 = ends[1] if ends[1] is Vector3 else Vector3(ends[1].x, 0, ends[1].y)
	await put(_ground(a))
	var got := await go(b, 1.5, 12.0)
	note("stair %d up: %s" % [k, got])


func _save_load() -> void:
	var at := player.global_position
	var bag: Dictionary = factory.totals.duplicate()
	var machines: int = factory.machines.size()
	if player.controls_locked or player.flying:
		return
	await tap(KEY_F5, 0.8)
	await go(player.global_position + Vector3(6, 0, 0), 1.0, 3.0)
	_asleep = true
	await tap(KEY_F9, 2.0)
	_asleep = false
	if factory.machines.size() != machines:
		trouble("saving and loading changed the machines: %d, then %d" % [machines, factory.machines.size()])
	if at.distance_to(player.global_position) > 3.0:
		trouble("loading put her %.0f m from where she saved" % at.distance_to(player.global_position))
	for item: String in bag:
		if factory.totals.get(item, 0) < bag[item]:
			trouble("saving and loading lost %s" % item)


## Points at something with this name on it, from wherever she can see it, and presses E.
func _use(kind: String, near := 90.0) -> bool:
	var all: Array = main.find_children("*", "CollisionObject3D", true, false).filter(func(b: CollisionObject3D) -> bool:
		return b.has_meta(kind) and b.collision_layer != 0 and b.is_visible_in_tree() and b.global_position.distance_to(player.global_position) < near)
	if all.is_empty():
		return false
	var it: CollisionObject3D = all[rng.randi() % all.size()]
	var middle := it.global_position
	for c in it.get_children():
		if c is CollisionShape3D:
			middle = c.global_position
			break
	var turn := rng.randf() * TAU
	for k in 8:
		var a := turn + k * TAU / 8.0
		var at := middle + Vector3(cos(a), 0, sin(a)) * 2.4
		var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 4.0, 0), 1))
		if hit.is_empty() or hit.normal.y < 0.6:
			continue
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = SphereShape3D.new()
		room.shape.radius = 0.32
		room.collision_mask = 1
		room.transform.origin = hit.position + Vector3(0, 0.8, 0)
		if not player.get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty():
			continue
		await put(hit.position + Vector3(0, 0.15, 0))
		for step in 12:
			var eye: Camera3D = player.camera
			var d := (middle - eye.global_position).normalized()
			var f := -eye.global_basis.z
			player._yaw.rotation.y += wrapf(atan2(-d.x, -d.z) - atan2(-f.x, -f.z), -PI, PI)
			player._pitch.rotation.x = clampf(player._pitch.rotation.x + asin(d.y) - asin(f.y), -1.4, 1.2)
			await process_frame
		await wait(0.25)
		if String(main.build.aimed_object).begins_with(kind + "|"):
			note("uses %s: %s" % [main.build.aimed_object, main.build.hint.left(60)])
			await tap(KEY_E, 1.0)
			return true
	note("could not point at %s %s at %s" % [kind, it.get_meta(kind), middle.snappedf(0.1)])
	return false


func _press_on(times: int) -> void:
	for k in times:
		if not player.controls_locked:
			return
		var some := _buttons()
		if not some.is_empty() and rng.randf() < 0.6:
			some[rng.randi() % some.size()].pressed.emit()
			await wait(0.8)
		else:
			await tap([KEY_E, KEY_1, KEY_2, KEY_3][rng.randi() % 4], 0.6)


func _shop() -> void:
	await put(_ground(Vector3(0, 0, -86)))
	factory.add_items("moon_potion", 5)
	root.get_node("Shops").coins += 100
	if await _use("shop", 200.0):
		await _press_on(rng.randi_range(3, 12))


func _poke() -> void:
	await _use(["secret", "cat", "bloom", "find", "gloomling", "seat", "deep", "story", "board", "caravan", "decor_id"][rng.randi() % 11], 900.0)
	await _press_on(6)


func _cable() -> void:
	await put(_ground(Vector3(80, 0, -166)))
	if await _use("cable", 60.0):
		await wait(20.0)
		await tap([KEY_E, KEY_SPACE, KEY_F][rng.randi() % 3], 1.0)
		await wait(24.0)


func _school() -> void:
	main.build.cloud.visit()
	await wait(4.0)
	for k in 8:
		if rng.randf() < 0.6:
			await _use("cloud", 260.0)
			await _press_on(8)
			await _free_her()
			await wait(2.5)
		else:
			var a := rng.randf() * TAU
			await go(player.global_position + Vector3(cos(a), 0, sin(a)) * 9.0, 1.0, 4.0)
	if player.global_position.y > 60.0:
		main.build.cloud._leave()
		await wait(4.0)


func _under() -> void:
	root.get_node("StoryState").set_flag("hollow_met")
	main.build.hollow.ride(rng.randi() % 4)
	await wait(4.0)
	for k in 10:
		if rng.randf() < 0.5:
			await _use("hollow", 120.0)
			await _press_on(5)
			await wait(2.0)
		else:
			var a := rng.randf() * TAU
			await go(player.global_position + Vector3(cos(a), 0, sin(a)) * 12.0, 1.0, 5.0)
			await click()
	if player.global_position.y > 60.0:
		main.build.hollow.ride(-1)
		await wait(4.0)


func _mere() -> void:
	var state: Node = root.get_node("StoryState")
	state.set_flag("mere:in")
	main.build.mere.arrive()
	await wait(1.0)
	for k in 10:
		if rng.randf() < 0.7:
			await _use("mere", 260.0)
			await _press_on(5)
			await wait(3.0)
			if main._scene.playing():
				await wait(20.0)
		else:
			var a := rng.randf() * TAU
			await go(player.global_position + Vector3(cos(a), 0, sin(a)) * 14.0, 1.0, 5.0)
		if player.global_position.y < 60.0:
			return
	main.build.mere.depart()
	await wait(2.0)


func _train() -> void:
	var stops: Array = [Vector2i(2, 8), Vector2i(17, 6), Vector2i(30, 14)]
	for i in 3:
		if not factory.machines.has(stops[i]):
			factory.place("moonrail_station" if i != 1 else "moonrail_post", stops[i], 1, _isle.height(stops[i].x * 2 + 1, stops[i].y * 2 + 1), false)
	await wait(1.0)
	var at: Vector3 = factory.cell_to_world(stops[0])
	await put(at + Vector3(-3.0, 0.5, 1.5))
	face(at + Vector3(0, 0.8, 0))
	await wait(0.6)
	await tap(KEY_T, 1.0)
	note("train: %s" % ("away" if main.build.driver.busy() else "'%s'" % main.build.hint))
	for k in 6:
		await tap(MASH[rng.randi() % MASH.size()], 0.5)
	await _free_her()   # with the menu open everything waits, the train too
	for k in 30:
		if not main.build.driver.busy():
			break
		await wait(1.0)
	if main.build.driver.busy():
		trouble("the train never arrives")


## Whatever is open is closed the way a player would, and it had better work.
func _free_her() -> void:
	for k in 14:
		if not player.controls_locked and not main.build.menu_open and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			return
		if main._scene.playing() or main._sleeping:
			await wait(2.0)
			continue
		await tap([KEY_ESCAPE, KEY_Q, KEY_E][k % 3], 0.5)
	if player.controls_locked or main.build.menu_open:
		trouble("she cannot get out: Esc, Q and E do nothing (open: %s)" % ", ".join(_open()))
		for n in main.get_children():
			if n is CanvasLayer and n.visible and n.has_method("close"):
				n.close()
		player.controls_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, _isle.height(p.x, p.z) + 0.6, p.z)


func _where() -> String:
	return str(player.global_position.snappedf(0.1))


func _open() -> Array[String]:
	var names: Array[String] = []
	for n in main.get_children():
		if (n is CanvasLayer or n is Control) and n.visible:
			names.append(String(n.name))
	return names


# ---- eyes ----

func trouble(what: String, sort := "") -> void:
	var id := sort if sort != "" else what
	if found.has(id):
		found[id][0] += 1
		return
	var shot := "%02d.jpg" % found.size()
	found[id] = [1, shot, _where(), doing, what, story.slice(-4), played]
	print("| TROUBLE ", what, " at ", _where(), " while ", doing)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(shot), 0.88)


func _sense() -> void:
	var delta := 1.0 / Engine.physics_ticks_per_second
	played += delta
	var p := player.global_position
	var there := p.y < 60.0 and absf(p.x) < 500.0 and absf(p.z) < 500.0
	_sunk = _sunk + delta if there and p.y < _isle.height(p.x, p.z) - 1.2 else 0.0
	if _sunk > 0.6:
		_sunk = -20.0
		trouble("under the ground by %.1f m" % (_isle.height(p.x, p.z) - p.y), "under%d,%d" % [int(p.x / 8.0), int(p.z / 8.0)])
	_falling = _falling + delta if not player.flying and not player.swimming and player.velocity.y < -12.0 else 0.0
	if _falling > 3.0:
		_falling = -20.0
		trouble("falling and falling")
	if town.minutes < _minutes - 1.0 and not _asleep:
		trouble("the clock went back %.0f minutes" % (_minutes - town.minutes))
	elif town.minutes > _minutes + 30.0 and not _asleep and not main._sleeping:
		trouble("the clock jumped %.0f minutes" % (town.minutes - _minutes), "clock jumped")
	_minutes = town.minutes
	_locked = _locked + delta if player.controls_locked else 0.0
	if _locked > LOCKED_TOO_LONG and not main._scene.playing():
		_locked = -60.0
		trouble("nothing she does counts for %d s (open: %s)" % [int(LOCKED_TOO_LONG), ", ".join(_open())])
	if not (p.is_finite() and player.velocity.is_finite()):
		trouble("she is nowhere: %s" % p)
	_weighed -= delta
	if _weighed <= 0.0:
		_weighed = 60.0
		note("carries %d MB, %d MB of pictures, %d things, %d nodes, %d of them nowhere" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	var now := Time.get_ticks_msec()
	_last_tick = now
	_shape.transform = Transform3D(Basis(), p + Vector3(0, 0.9, 0))
	var inside: bool = not player.swimming and player.resting == "" and not player.get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty()
	_shut_in = _shut_in + 0.5 if inside else 0.0
	if _shut_in >= 2.0:
		_shut_in = -30.0
		trouble("inside something solid", "inside%d,%d" % [int(p.x / 4.0), int(p.z / 4.0)])
	_read_screen()


## Writing that lies over other writing, or runs off the screen.
func _read_screen() -> void:
	var seen: Array = []
	var veil := -1000            # what is on a page's dark backing, or under it, is not being read
	for n: ColorRect in root.find_children("*", "ColorRect", true, false):
		if n.is_visible_in_tree() and n.color.a * n.modulate.a > 0.25 and n.size.x * n.size.y > root.get_visible_rect().get_area() * 0.9:
			var at := n.get_canvas_layer_node()
			veil = maxi(veil, at.layer if at else 0)
	_seen_now = {}
	for n: Control in root.find_children("*", "Label", true, false) + root.find_children("*", "Button", true, false):
		var text := String(n.text).strip_edges()
		if text == "" or not n.is_visible_in_tree():
			continue
		var clear := 1.0
		var up: Node = n
		var rect := n.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, n.size)
		var board: Control = null
		while up:
			if up is CanvasItem:
				clear *= up.modulate.a * (up.self_modulate.a if up == n else 1.0)
				if up is Control:
					if up != n and up.clip_contents:
						rect = rect.intersection(up.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, up.size))
					if board == null and (up is PanelContainer or up is Panel or up is ColorRect):
						board = up
			elif up is CanvasLayer:
				break
			up = up.get_parent()
		if clear < 0.35 or rect.size.x < 4.0 or rect.size.y < 4.0 or not up is CanvasLayer or (up as CanvasLayer).layer < veil:
			continue
		if n is Label:   # only as far as the words go
			var wide: Vector2 = n.get_minimum_size() if n.autowrap_mode == TextServer.AUTOWRAP_OFF else n.size
			var over := maxf(rect.size.x - wide.x, 0.0)
			rect.position.x += over * (0.5 if n.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 1.0 if n.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
			rect.size.x -= over
		seen.append([rect, text, board, (up as CanvasLayer).layer, n])
	var screen := root.get_visible_rect()
	for i in seen.size():
		var a: Array = seen[i]
		var whole: float = a[0].get_area()
		if screen.intersection(a[0]).get_area() < whole * 0.85 and screen.intersects(a[0]):
			_wrong("runs off the screen: '%s'" % a[1].left(50), "off " + str(a[4].get_path()).left(90))
		for j in range(i + 1, seen.size()):
			var b: Array = seen[j]
			if a[4].is_ancestor_of(b[4]) or b[4].is_ancestor_of(a[4]):
				continue
			var both: float = (a[0] as Rect2).intersection(b[0]).get_area()
			if both < minf(whole, b[0].get_area()) * 0.3:
				continue
			if a[2] != b[2] and (_covers(a[2], screen) or _covers(b[2], screen)):   # a whole page in front of it
				continue
			_wrong("'%s' lies over '%s'" % [a[1].left(40), b[1].left(40)], "over %s %s" % [a[4].get_parent().get_path(), b[4].get_parent().get_path()])
	_seen_before = _seen_now


func _wrong(what: String, sort: String) -> void:
	_seen_now[sort] = what
	if _seen_before.has(sort):
		trouble(what, sort)


func _covers(board: Control, screen: Rect2) -> bool:
	return board != null and board.size.x * board.size.y > screen.get_area() * 0.12


func _buttons() -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled)


func _report() -> void:
	var text := "# Played %.0f minutes, seed %d\n\n" % [played / 60.0, rng.seed]
	text += "Day %d, %d machines, %d kinds of trouble\n" % [town.day(), factory.machines.size(), found.size()]
	for id: String in found:
		var f: Array = found[id]
		text += "\n## %s\n%d times, first at %.0f s, at %s, while: %s\n\n![](%s)\n\n" % [f[4], f[0], f[6], f[2], f[3], f[1]]
		for line: String in f[5]:
			text += "    %s\n" % line
	text += "\n## Things nobody holds any more\n\n"
	var left := {}
	for i in Node.get_orphan_node_ids():
		var n: Node = instance_from_id(i)
		if n and n.get_parent() == null:
			var line := "%s %s %s" % [n.get_class(), n.name, n.get_script().resource_path if n.get_script() else ", ".join(n.get_children().map(func(c: Node) -> String: return String(c.name) + (" '%s'" % c.text if "text" in c else "")))]
			left[line] = left.get(line, 0) + 1
	for line: String in left:
		text += "    %d x %s\n" % [left[line], line]
	text += "\n## What she did\n\n"
	for line in story:
		text += "    %s\n" % line
	FileAccess.open(out.path_join("report.md"), FileAccess.WRITE).store_string(text)
	print("| kinds of trouble ", found.size())
