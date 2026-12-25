extends SceneTree
## Headless test for Highbloom: that it isn't there till the town has lifted it, that there's a floor wherever
## there looks to be one and a way from every terrace to the next, who's up there and when, that the tram and
## the swans get there, and the gown.
## Run: godot --headless --path . -s res://tests/test_highbloom.gd

var _failures: Array[String] = []
var _space: PhysicsDirectSpaceState3D


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _floor(p: Vector3) -> float:
	var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.4, 0), p - Vector3(0, 3, 0), 1))
	return hit.position.y if not hit.is_empty() else -INF


func _clear(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = CapsuleShape3D.new()
	q.shape.radius = 0.32
	q.shape.height = 1.3
	q.transform.origin = p + Vector3(0, 1.05, 0)
	q.collision_mask = 1
	return _space.intersect_shape(q, 4).filter(func(h: Dictionary) -> bool: return not h.collider is CharacterBody3D and not h.collider.has_meta("story")).is_empty()


func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._autosave_on = false
	await create_timer(1.5).timeout
	main.playing = true
	main.player.controls_locked = false
	var town: Node = root.get_node("Town")
	var story: Node = root.get_node("StoryState")
	var quests: Node = root.get_node("Quests")
	var factory: Node = root.get_node("Factory")
	var shops: Node = root.get_node("Shops")
	var ship: Node = root.get_node("Township")
	var sky: Node3D = main.build.skyworks
	var high: Node3D = sky.high
	_space = root.get_world_3d().direct_space_state
	town.debug_clock_frozen = true
	town.minutes = 1440.0 + 12.0 * 60.0
	for flag: String in ["chapter_8", "town_begun", "town:amabel", "town:rank2", "town:rank3", "town:rank4", "town:birds", "town:birds_told", "town:tram", "town:tram_told", "town:dock", "town:dock_told"]:
		story.set_flag(flag)
	await create_timer(0.8).timeout
	_check(not high.visible and not quests.accept("amabel_sky"), "not till the town's ready")
	for id: String in ship.WORKS:
		ship.level[id] = 3
	ship._notice()
	_check(story.has_flag("town:ready") and quests.accept("amabel_sky"), "she's unfolding it")
	while main._scene.playing():
		main._scene._skip()
		await create_timer(0.2).timeout
	for item: String in sky.WANTS.sky:
		factory.totals[item] = 60
	sky.use("table")
	_check(story.has_flag("sky:made"), "that's all of it")
	sky.use("ribbon")
	_check(not main._scene.playing() and not story.has_flag("town:high"), "after dark, she said")
	town.minutes = 1440.0 + 21.0 * 60.0
	await create_timer(0.8).timeout
	sky.use("ribbon")
	_check(main._scene.playing(), "up you come")
	await create_timer(0.5).timeout
	while main._scene.playing():
		main._scene._skip()
		await create_timer(0.3).timeout
	_check(story.has_flag("town:high") and ship.rank() == 5 and high.lift == 1.0, "a city of two skies")
	_check(get_nodes_in_group("npc").all(func(n: Node) -> bool: return not n._posed), "everybody's let go")
	await create_timer(1.0).timeout
	_check(high.visible and high.position.is_equal_approx(high.MIDDLE), "it stayed")

	var m: Vector3 = high.MIDDLE
	for name: String in high.TERRACES:
		var t: Array = high.TERRACES[name]
		var out := Vector3(cos(t[0]), 0, sin(t[0]))
		var was: float = m.y
		var r := 11.0
		while r < float(t[1]) - float(t[3]) + 2.5:         # over the bridge, a step at a time
			var y := _floor(m + out * r + Vector3(0, was - m.y, 0))
			_check(absf(y - was) < 0.36, "%s: a step of %.2f at %.1f" % [name, y - was, r])
			_check(_clear(Vector3(m.x + out.x * r, y, m.z + out.z * r)), "%s: something in the way at %.1f" % [name, r])
			was = y if y > -1000.0 else was
			r += 0.4
		_check(absf(_floor(m + high.at(name) + Vector3(2.4, 0, 2.4)) - m.y - float(t[2])) < 0.9, "%s has a floor" % name)
	for id: String in town.UP:
		for one: Array in town.UP[id]:
			var at: Vector3 = town.place(one[2])[0]
			_check(absf(_floor(at) - at.y) < 0.06 and _clear(at), "%s has room to stand: %.2f" % [one[2], _floor(at) - at.y])
			town.minutes = 1440.0 + (float(one[0]) + 0.5) * 60.0
			_check(town._timetable(id)[0] == one[2], "%s goes up" % id)
	var settlers: Node3D = main.build.settlers
	for id: String in settlers.UP:
		var at: Vector3 = settlers.UP[id][2]
		_check(absf(_floor(at) - at.y) < 0.06 and _clear(at), "%s has room to stand: %.2f" % [id, _floor(at) - at.y])
	town.minutes = 1440.0 + 16.0 * 60.0
	await create_timer(1.0).timeout
	var amabel: Node3D = get_nodes_in_group("npc").filter(func(n: Node) -> bool: return n.id == "amabel")[0]
	_check(amabel.global_position.distance_to(town.SPOTS.high_work[0]) < 1.5, "she's up there: %s" % amabel.global_position)

	var tram: Node3D = sky.tram
	tram._clock = tram.REST * 2.0 + tram._long[0] / tram.PACE[0] + tram._long[1] / tram.PACE[1] + 1.0
	await create_timer(0.3).timeout
	_check(2 in tram._at, "the tram calls: %s" % [tram._at])
	main.player.global_position = m + Vector3(11.0, 0.4, 3.0)
	await create_timer(0.9).timeout
	_check(absf(main.player.global_position.y - m.y) < 0.3 and story.has_flag("high:in"), "and so does she")
	_check(root.get_node("Memories").place_at(main.player.global_position) == "Highbloom", "a picture taken up there says where")
	var spot: Vector2 = load("res://scripts/ui/world_map.gd")._uv(high.MIDDLE)
	_check(spot.y > 0.03 and spot.x > 0.03, "and it's on the map: %s" % spot)
	var dock: Node3D = sky.dock
	dock.use("0")
	dock.swans[0].global_position = m + high.at("dock", 0.0, 2.0) + Vector3(0, 1.6, 0)
	await create_timer(0.15).timeout
	_check(dock.ashore() == "" and main.player.global_position.y > m.y - 0.5, "a swan can put her down there")
	for what: String in ["door", "sheet"]:
		high.use(what)
		_check(high.hint(what).begins_with("E"), what)
	_check(quests.can_deliver("amabel_sky") and quests.deliver("amabel_sky"), "Amabel's heard")
	_check(shops.owned.has("look:27") and main.player.wardrobe.ready_made(27).skirt[0] == "quince", "eleven pockets")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(ship.to_save()))
	ship.from_save(kept)
	_check(ship.rank() == 5, "and it's kept")

	for f in _failures.slice(0, 16):
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
