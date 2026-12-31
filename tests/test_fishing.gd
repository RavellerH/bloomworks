extends SceneTree
## Fishing: who comes when, nothing to lose, what becomes of them, and the whole of it from the stool on the jetty.
## Run: godot --headless --path . -s res://tests/test_fishing.gd

var _failures := 0
var _angling: Script


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	_failures += int(not ok)


func _initialize() -> void:
	await process_frame
	_angling = load("res://scripts/world/angling.gd")
	var fi: Node = root.get_node("Fishing")
	var town: Node = root.get_node("Town")
	var decor: Node = root.get_node("Decor")
	var story: Node = root.get_node("StoryState")
	fi.from_save({})
	for id: String in fi.KINDS:
		var one: Dictionary = fi.KINDS[id]
		_check(fi.WATERS.has(one.water) and town.NPCS.has(one.says[0]) and ResourceLoader.exists("res://assets/ui/icons/fish_%s.png" % id), "%s: a place, somebody's word and a picture" % id)
	var hours := range(48).map(func(k: int) -> float: return k * 0.5)
	for water: String in fi.WATERS:
		_check(hours.all(func(h: float) -> bool: return range(9).all(func(k: int) -> bool: return fi.about_now(fi.who_comes(water, h, false, k / 9.0), h))), "%s: somebody comes at any hour" % water)
		_check(fi.KINDS.values().any(func(one: Dictionary) -> bool: return one.water == water and not one.has("plain")), "%s: it has a fish of its own" % water)
	_check(fi.about_now("starscale", 23.0) and fi.about_now("starscale", 2.0) and not fi.about_now("starscale", 12.0), "the Starscale comes at night")
	var seen := {}
	for k in 40:
		seen[fi.who_comes("lake", 14.0, true, k / 40.0)] = true
	_check(seen.has("speckled_trout") and seen.has("lake_perch") and not seen.has("starscale"), "rain brings the trout")
	fi.to_kitchen("starscale")
	_check(fi.larder.is_empty(), "a magical fish is never eaten")
	fi.to_kitchen("lake_perch")
	fi.to_kitchen("lake_perch")
	_check(fi.cook() == "lake_perch" and fi.larder == {"lake_perch": 1}, "one at a time out of the basket")
	fi.met = {}
	fi.keep("starscale", "Plum")
	fi.keep("lake_perch", "  ")
	_check(fi.kept[1][1] == "Lake Perch" and fi.living_in(-1).size() == 2, "without a pond they wait by the jetty")
	var first: int = decor.place("fish_pond", Vector3(-47, 3, 74), 0.0)
	_check(fi.living_in(first).size() == 2 and fi.living_in(-1).is_empty(), "they move to the pond")
	var second: int = decor.place("fish_pond", Vector3(-43, 3, 74), 0.0)
	_check(fi.living_in(first).size() == 1 and fi.living_in(second).size() == 1, "and share two between them")
	decor.remove(second)
	var tank: int = decor.place("aquarium", Vector3(-43, 3, 74), 0.0)
	_check(fi.living_in(first).size() == 1 and fi.living_in(tank).size() == 1, "a tank indoors is as good as a pond")
	decor.remove(tank)
	decor.remove(first)
	var before: Dictionary = JSON.parse_string(JSON.stringify(fi.to_save()))
	fi.from_save(before)
	_check(fi.kept.size() == 2 and fi.kept[0] == ["starscale", "Plum"] and fi.larder.lake_perch == 1, "all kept in the save")
	fi.from_save({})

	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.start_new_game()
	for k in 6:
		await process_frame
	fi.from_save({})
	for k in 3:
		story.set_flag("place:boat:%d" % (k + 1))
	for k in 6:
		await physics_frame
	var a: Node = main.build.gathering.angling
	var player: CharacterBody3D = main.player
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_check(a != null and load("res://scripts/world/gathering.gd").hint("boat.rod").begins_with("E  "), "there's a rod at the end of the jetty")
	player.global_position = a.to_global(Vector3(-0.8, 0.1, 0.5))
	await physics_frame
	a.use()
	_run(a, 1.0)
	_check(a._spot.visible and a._spot.global_position.distance_to(a._lands(a._aimed())) < 0.1, "a ring on the water shows where the ball would land")
	_check(a.busy() and player.resting == "sit", "she sits down with it")
	a.cast(a.to_global(Vector3(-30, 0, -8)))
	_check(a.to_local(a._to).z > 0.0 and a.to_local(a._to).length() < _angling.FURTHEST + 2.0, "the line never goes behind her, or out of reach")
	_run(a, 1.6)
	_check(a.doing == "wait", "it lies on the water")
	_run(a, 14.0, "bite")
	_check(a.doing == "bite" and fi.KINDS.has(a.fish), "a fish is curious")
	_run(a, _angling.PATIENCE + 0.5, "wait")
	_check(a.doing == "wait" and fi.met.is_empty(), "too late: it only swims on")
	_run(a, 14.0, "touch")
	a._press()
	_check(a.doing == "lead", "a click while the ball only trembles is as good")
	var gains := []
	for lean: float in [0.4, 1.0, -1.0]:
		a.near = 0.2
		a._turn = 9.0
		a.lean = lean * a.dart
		a._process(1.0 / 30.0)
		gains.append(a.near)
	_check(is_equal_approx(gains[0], gains[1]) and gains[1] > gains[2] and gains[2] > 0.2, "any lean to its side is right, and the wrong side is only slower")
	_check(a._arrows.visible and (a._arrows.global_basis.x.dot(a.global_basis.x) > 0.0) == (a.dart > 0.0), "arrows show which way it swims")
	a.near = 0.0
	a.lean = 0.0
	_run(a, 30.0, "look")
	_check(a.doing == "look" and fi.met.size() == 1 and player.controls_locked, "she has a look at it, without any skill at all")
	a.choose("keep", "Dot")
	_check(fi.kept == [[a.fish, "Dot"]] and not player.controls_locked, "and keeps it")
	_run(a, 2.0, "ready")
	fi.by_itself = true
	_run(a, 60.0, "look")
	_check(a.doing == "look", "by itself: she only sits there")
	a.choose("go")
	_check(fi.kept.size() == 1, "let go")
	_run(a, 2.0, "ready")
	a.end()
	_check(player.camera.h_offset == 0.0 and not a._spot.visible, "the camera is back behind her")
	_check(not a.busy() and player.resting == "" and player._spell.work.is_empty(), "she gets up, and her hands are free")
	a.use()
	player.resting = ""
	a._process(0.02)
	_check(not a.busy(), "walking off puts the rod away")

	var land: Node = main.build.landings
	var view: Script = load("res://scripts/world/landings.gd")
	var island: Script = load("res://scripts/world/island.gd")
	for id: String in fi.WATERS:
		if not fi.WATERS[id].has("at"):
			continue
		var g: Transform3D = view.at(id)
		_check([6.5, 8.5].all(func(z: float) -> bool: return island.height((g * Vector3(0.3, 0, z)).x, (g * Vector3(0.3, 0, z)).z) < island.SEA_LEVEL - 0.8), "%s: water in front of the stool" % id)
		_check(view.bank(id) > -6.0 and view.keeps(fi.WATERS[id].at), "%s: the planks come to the bank" % id)
		var up: Node3D = land._put_up(id)
		land._up[id] = up
		player.global_position = up.global_transform * Vector3(-0.6, 0.1, 3.6)
		await physics_frame
		land.use(id)
		var rod: Node = up.get_meta("angling")
		rod.cast(rod.to_global(Vector3(0, 0, 40)))
		_check(rod.busy() and _angling.now == rod and island.height(rod._to.x, rod._to.z) < island.SEA_LEVEL - 0.5, "%s: the line lands on water" % id)
		_run(rod, 60.0, "look")
		_check(rod.doing == "look" and (fi.KINDS[rod.fish].water == id or id in fi.KINDS[rod.fish].get("also", [])), "%s: one from here (%s)" % [id, rod.fish])
		rod.choose("go")
		_run(rod, 2.0, "ready")
		rod.end()
		_check(_angling.now == null, "%s: and up again" % id)
	print("test_fishing: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(_failures)


func _run(a: Node, seconds: float, till := "") -> void:
	for k in int(seconds * 30.0):
		if till != "" and a.doing == till:
			return
		a._process(1.0 / 30.0)
