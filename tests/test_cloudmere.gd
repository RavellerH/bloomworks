extends SceneTree
## Headless test for the school above the clouds: the steps of the last day, rings that can be flown
## through in a row, a clear way over every bridge, and flags that a save keeps.
## Run: godot --headless --path . -s res://tests/test_cloudmere.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	await process_frame
	var state: Node = root.get_node("StoryState")
	var script: GDScript = load("res://scripts/world/cloudmere.gd")
	var cloud: Node3D = script.new()
	var player: Node3D = load("res://scripts/player/player.gd").new()
	root.add_child(player)
	cloud.player = player
	_check(not cloud.on(), "an old save doesn't start at school")
	state.set_flag("cloud_open")
	for part: Array in [["meet", "cloud_met"], ["broom", "cloud_broom"], ["fly", "cloud_down"]]:
		_check(cloud.on() and cloud.step() == part[0] and cloud.words() != "" and not cloud.keys().is_empty(), "%s: a step with words and keys" % part[0])
		_check(cloud.target().distance_to(script.AT) < 80.0, "%s: somewhere to go" % part[0])
		if part[0] == "fly":
			player.flying = true
			_check(cloud.step() == "rings" and cloud.target().distance_to(script.AT + script.ring_at(0)) < 3.0, "then the first ring")
			player.flying = false
		state.set_flag(part[1])
	_check(not cloud.on(), "and that is the end of school")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.to_save()))
	state.from_save({})
	_check(not state.has_flag("cloud_down"), "a new game goes to school again")
	state.from_save(saved)
	_check(state.has_flag("cloud_down") and not cloud.on(), "a save remembers")

	# No ring needs a steeper climb or dive than the broom has.
	var before: Vector3 = script.ISLES.terrace[0] + Vector3(0, 1, 0)
	for i: int in script.RINGS.size():
		var step: Vector3 = script.ring_at(i) - before
		_check(absf(step.y) / Vector2(step.x, step.z).length() < player.BROOM_LIFT / player.BROOM_SPEED, "ring %d can be reached" % i)
		before = script.ring_at(i)
	_check(before.y > script.CLOUDS + 7.0, "the last ring is over the cloud")

	# Nothing stands on the way over any bridge.
	root.add_child(cloud)
	cloud._raise()
	for i in 3:
		await physics_frame
	var space := cloud.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = CapsuleShape3D.new()
	q.shape.radius = 0.35
	q.shape.height = 1.2
	for id: String in ["terrace", "cherry", "garden", "tower"]:
		var from := Vector3(0, 0, 11)
		var to: Vector3 = script.ISLES[id][0]
		var flat := (to - from).slide(Vector3.UP)
		var far: float = flat.length() - {"terrace": 2.0, "cherry": 6.0, "garden": 8.0, "tower": 6.6}[id]
		var y := 0.0
		for k in int(far / 0.5):
			var p: Vector3 = script.AT + from + flat.normalized() * k * 0.5
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, y + 1.6, 0), p + Vector3(0, y - 1.6, 0), 1))
			_check(not down.is_empty(), "%s: ground at %.1f m" % [id, k * 0.5])
			if down.is_empty():
				break
			_check(absf(down.position.y - script.AT.y - y) < 0.55, "%s: no step at %.1f m" % [id, k * 0.5])
			y = down.position.y - script.AT.y
			q.transform = Transform3D(Basis(), Vector3(p.x, down.position.y + 1.15, p.z))
			_check(space.intersect_shape(q, 1).is_empty(), "%s: clear at %.1f m" % [id, k * 0.5])

	for f in _failures:
		printerr("FAIL: ", f)
	print("PASS" if _failures.is_empty() else "FAILED %d" % _failures.size())
	quit(1 if _failures else 0)
