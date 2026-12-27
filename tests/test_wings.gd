extends SceneTree
## Headless test for birds and other flying things: who is out when, birds on the ground, going up, coming down somewhere dry.
## Run: godot --headless --path . -s res://tests/test_wings.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var town: Node = root.get_node("Town")
	town.debug_clock_frozen = true
	town.minutes = 600.0
	var W: GDScript = load("res://scripts/world/wild_wings.gd")
	var witch := CharacterBody3D.new()
	root.add_child(witch)
	var wings: Node3D = W.new()
	wings.player = witch
	root.add_child(wings)
	for kind: String in W.KINDS:
		var box: AABB = W.bird(kind).get_aabb()
		_check(absf(box.size.x - W.KINDS[kind][1]) < W.KINDS[kind][1] * 0.25, "%s is as wide as it should be (%.2f)" % [kind, box.size.x])
	for r: Array in W.ROUNDS:
		var top := -INF
		for i in 24:
			for wide: float in [0.7, 1.0, 1.3]:
				var p: Vector2 = Vector2(r[1].x, r[1].z) + Vector2.from_angle(TAU * i / 24.0) * r[3] * wide
				top = maxf(top, Island.height(p.x, p.y))
		_check(r[1].y - r[5].y * 0.72 > top + 1.0, "the %ss at %s keep clear of the ground (%.1f)" % [r[0], r[1], r[1].y - r[5].y * 0.72 - top])
	for d: Array in W.DUCKS:
		for i in 12:
			var p: Vector2 = d[0] + Vector2.from_angle(TAU * i / 12.0) * d[2]
			_check(Island.height(p.x, p.y) < Island.SEA_LEVEL - 0.1, "the ducks at %s have water" % d[0])

	var out := func(list: Array) -> bool: return list.all(func(n: Node3D) -> bool: return n.visible)
	wings._look()
	_check(out.call(wings._day) and not wings._night[0].visible, "birds by day")
	town.minutes = 22.0 * 60.0
	wings._look()
	_check(out.call(wings._night) and not wings._day[0].visible, "fireflies by night")
	town.minutes = 600.0
	wings._look()

	for g: Node3D in wings.groups:
		var far: Vector2 = g.home + Vector2(30, 0)
		witch.global_position = Vector3(far.x, Island.height(far.x, far.y), far.y)
		g._process(0.1)
		_check(g.visible and not g.away and g._at.size() == g.count, "the %ss at %s are there" % [g.kind, g.home])
		for i in 60:
			g._process(0.1)
		var before: Vector3 = g._middle
		witch.global_position = before + Vector3(1, 0, 0)
		for i in 3:
			g._process(0.1)
		_check(g.away, "%s: up they go" % g.kind)
		for i in 80:
			if g.away:
				g._process(0.1)
		_check(not g.away and g._middle.distance_to(before) > 5.0, "%s: down again, somewhere else" % g.kind)
		for p: Vector3 in g._at:
			_check(p.y > Island.SEA_LEVEL, "%s: on dry land" % g.kind)
		witch.global_position += Vector3(500, 0, 0)
		g._process(0.1)
		_check(not g.visible, "%s: nobody to see them" % g.kind)

	for f in _failures:
		printerr("FAIL: ", f)
	print("wings: ", "ok" if _failures.is_empty() else "%d failed" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
