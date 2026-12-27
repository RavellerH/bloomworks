class_name OldStubborn
extends Node3D
## The biggest of the Crustlings, asleep across the road by the still water. Three goes at it: sparks at the thin
## places while it stamps (jump, or hold a bubble), then let it roll into a wall, then light the four braziers
## round it and keep them lit till it is warm through. Nothing is lost by stopping: it only goes back to sleep.

const ROUND := 2.1
const STAMP := 3.4           # seconds between stamps
const NEXT := 1.7            # before another thin place shows
const RING := 6.5            # how fast the ring runs out
const CRACKS := [Vector3(-1.2, 2.5, 1.75), Vector3(1.3, 1.5, 1.85), Vector3(0.0, 3.5, 1.2)]

var hollow: Hollow
var works: HollowWorks
var home := Vector2.ZERO
var soft := false
var state := "asleep"        # asleep, stamp, aim, roll, dazed, cold, soft
var go := 0                  # which of the three it is at
var _turn := Node3D.new()
var _shell: Node3D
var _fluff: Node3D
var _cracks: Array[Node3D] = []
var _left := 0.0
var _way := Vector2.ZERO
var _gone := 0.0
var _hits := 0
var _ring: MeshInstance3D
var _ring_r := 0.0
var _shake := 0.0
var _show := 0.0


func _ready() -> void:
	soft = StoryState.has_flag("hollow_stubborn")
	add_child(_turn)
	_shell = _model("crust_stubborn")
	_fluff = _model("fluff_stubborn")
	Fur.grow(_fluff, 0.26, 14.0, 45.0)
	for i in CRACKS.size():
		var c := _model("stub_crack")
		var out: Vector3 = (CRACKS[i] - Vector3(0, 1.9, 0)).normalized()
		c.transform = Transform3D(Basis.looking_at(-out), Vector3(0, 1.9, 0) + out * (ROUND + 0.16))
		_cracks.append(c)
	var touch := StaticBody3D.new()
	touch.collision_layer = 3
	touch.set_meta("hollow", "stubborn")
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = ROUND
	shape.position.y = 1.9
	touch.add_child(shape)
	_turn.add_child(touch)
	_ring = MeshInstance3D.new()
	_ring.mesh = TorusMesh.new()
	_ring.mesh.inner_radius = 0.93
	_ring.mesh.outer_radius = 1.0
	_ring.mesh.rings = 48
	_ring.mesh.ring_segments = 6
	_ring.material_override = Palette.toon(Color("ffb060"), 0.85, true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	reset()


func _model(what: String) -> Node3D:
	var node := ShopInteriors.furnish((load("res://assets/sites/%s.glb" % what) as PackedScene).instantiate(), Transform3D(), 1, true)
	for body in node.find_children("*", "StaticBody3D", true, false):
		body.queue_free()
	_turn.add_child(node)
	return node


func reset() -> void:
	soft = soft or StoryState.has_flag("hollow_stubborn") or Settings.values.quiet_caves
	state = "soft" if soft else "asleep"
	go = 0
	_hits = 0
	_ring.visible = false
	_ring_r = 0.0
	_shell.visible = not soft
	_fluff.visible = soft
	_turn.rotation = Vector3.ZERO
	_turn.position = Vector3.ZERO
	for c in _cracks:
		c.visible = false
	var p := home + (Vector2(7.2, -1.0) if soft else Vector2.ZERO)   # out of the road, once it's up
	position = Vector3(p.x, hollow.cave.floor_at(p), p.y)


func at() -> Vector2:
	return Vector2(position.x, position.z)


func cross() -> bool:
	return state not in ["asleep", "soft"]


func hint() -> String:
	return "E  Say hello" if soft else ("It has been asleep across the road for a very long time" if state == "asleep" else "")


func greet() -> void:
	Sound.at("purr", global_position, 0.0, 0.05)
	hollow.puff(global_position + Vector3(0, 3.6, 0), Color("ff8fb3"), 12)


func words() -> String:
	return ["Sparks, at the thin places that glow. When it stamps: jump, or hold a bubble", "Let it roll into the wall. Then, a spark while it's seeing stars", "It's only cold. Light all four braziers"][clampi(go, 0, 2)]


func struck(point: Vector3) -> void:
	if soft:
		return
	if state == "asleep":
		wake()
		return
	if go == 0:
		for c in _cracks:
			if c.visible and c.global_position.distance_to(point) < 1.0:
				c.visible = false
				_hit()
				_show = NEXT
				if _hits >= CRACKS.size():
					_next()
				return
	elif state == "dazed":
		_hit()
		state = "watch"
		_left = 1.4
		if _hits >= 3:
			_next()
		return
	Sound.at("tap", point, -4.0, 0.2)


func _hit() -> void:
	_hits += 1
	_shake = 0.4
	Sound.at("crack", global_position, 0.0, 0.1)
	hollow.puff(global_position + Vector3(0, 2.2, 0), Color("9d96a8"), 26)


func _next() -> void:
	go += 1
	_hits = 0
	_turn.rotation = Vector3(0, _turn.rotation.y, 0)
	state = "watch" if go == 1 else "cold"
	_left = 2.0
	for c in _cracks:
		c.visible = false
	hollow.said.emit(["", "It shakes itself. It's coming to see who's knocking", "It sits down. It's shivering. It was never cross at all, it's only cold"][go])
	if go == 2:
		position = Vector3(home.x, hollow.cave.floor_at(home), home.y)
		Sound.at("groan", global_position, 0.0, 0.05)
		works.braziers_out()


func wake() -> void:
	state = "stamp"
	_left = 1.6
	_show = 0.5
	Sound.at("groan", global_position, 2.0, 0.03)
	hollow.shudder(0.4)
	hollow.said.emit("The Old Stubborn opens one eye. " + words())


func warmed() -> void:
	soft = true
	StoryState.set_flag("hollow_stubborn")
	Sound.at("crack", global_position, 2.0, 0.05)
	hollow.shudder(0.6)
	hollow.puff(global_position + Vector3(0, 2.0, 0), Color("9d96a8"), 80)
	hollow.puff(global_position + Vector3(0, 2.4, 0), Color("ffb878"), 40)
	state = "soft"
	_ring.visible = false
	_shell.visible = false
	_fluff.visible = true
	_turn.scale = Vector3.ONE * 0.6
	var tw := create_tween()
	tw.tween_property(_turn, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(self, "position", Vector3(home.x + 7.2, hollow.cave.floor_at(home + Vector2(7.2, -1.0)), home.y - 1.0), 2.4).set_trans(Tween.TRANS_SINE)
	Sound.at("squeak", global_position, 0.0, 0.0)
	hollow.said.emit("The whole of the stone goes at once. Underneath is the largest, softest, most embarrassed face you've ever seen")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var off: Vector2 = hollow.her() - at()
	_shake = maxf(_shake - delta, 0.0)
	_turn.position.x = sin(Time.get_ticks_msec() * 0.07) * 0.10 * float(_shake > 0.0 or state in ["aim", "cold"])
	_left -= delta
	_run_ring(delta, off)
	if state == "soft":
		_turn.position.y = 0.06 * sin(Time.get_ticks_msec() * 0.0014)
		if off.length() < 14.0:
			_turn.rotation.y = lerp_angle(_turn.rotation.y, atan2(off.x, off.y), 1.0 - exp(-1.5 * delta))
		return
	if cross() and (not hollow.fighting() or off.length() > 24.0):
		reset()
		return
	match state:
		"asleep":
			_turn.scale = Vector3.ONE * (1.0 + 0.015 * sin(Time.get_ticks_msec() * 0.0011))
			if off.length() < 7.0 and hollow.fighting():
				wake()
		"stamp":
			_show -= delta
			_cracks[_hits].visible = _show <= 0.0
			_turn.rotation.y = lerp_angle(_turn.rotation.y, atan2(off.x, off.y), 1.0 - exp(-1.3 * delta))
			_turn.position.y = maxf(0.9 - absf(_left - 0.35) * 2.4, 0.0) if _left < 0.75 else 0.0
			if _left <= 0.0:
				_left = STAMP
				_stamp()
		"watch":
			_turn.rotation.y = lerp_angle(_turn.rotation.y, atan2(off.x, off.y), 1.0 - exp(-3.0 * delta))
			if _left <= 0.0:
				state = "aim"
				_left = 1.3
		"aim":
			if _left > 0.4:
				_way = off.normalized()
				_turn.rotation.y = atan2(_way.x, _way.y)
			if _left <= 0.0:
				state = "roll"
				_gone = 0.0
				Sound.at("roll", global_position, 2.0, 0.02)
		"roll":
			_gone += 8.0 * delta
			_turn.basis = Basis(Vector3(_way.y, 0, -_way.x).normalized(), _gone / ROUND)
			_turn.position.y = ROUND * (1.0 - _turn.basis.y.y) * 0.9
			var next := at() + _way * 8.0 * delta
			if hollow.cave.edge(next) > -ROUND * 0.9 or _gone > 26.0:
				Sound.at("land", global_position, 4.0, 0.05)
				hollow.shudder(0.55)
				state = "dazed"
				_left = 3.6
				_turn.position.y = 0.0
				_turn.rotation = Vector3(0, atan2(-_way.x, -_way.y), 0)
				return
			position = Vector3(next.x, hollow.cave.floor_at(next), next.y)
			if off.length() < ROUND + 0.5:
				if hollow.guarded():
					hollow.rang(hollow.player.global_position)
				else:
					hollow.hurt(global_position)
		"dazed":
			_turn.rotation.z = sin(Time.get_ticks_msec() * 0.006) * 0.12
			if _left <= 0.0:
				_turn.rotation.z = 0.0
				state = "watch"
				_left = 0.8
		"cold":
			_turn.rotation.y = lerp_angle(_turn.rotation.y, atan2(off.x, off.y), 1.0 - exp(-1.0 * delta))
			if works.braziers_lit() == 4:
				warmed()
			elif _left <= 0.0:   # a sneeze: one of them goes out again
				_left = 8.0
				works.sneeze()


func _stamp() -> void:
	Sound.at("land", global_position, 3.0, 0.05)
	hollow.shudder(0.3)
	_ring_r = 1.8
	_ring.visible = true


## The ring that runs out from its foot: over it, or in a bubble.
func _run_ring(delta: float, off: Vector2) -> void:
	if not _ring.visible:
		return
	var before := _ring_r
	_ring_r += RING * delta
	_ring.scale = Vector3(_ring_r, 2.4, _ring_r)
	_ring.position = Vector3(0, 0.15, 0)
	if before < off.length() and _ring_r >= off.length() and hollow.low(0.3):
		if hollow.guarded():
			hollow.rang(hollow.player.global_position)
		else:
			hollow.hurt(global_position)
	if _ring_r > 15.0:
		_ring.visible = false
