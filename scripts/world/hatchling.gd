class_name Hatchling
extends Node3D
## The young dragon that hatches at the end of Chapter Eight. By day she flies a wide, untidy loop
## over the town and the meadow; from dusk she sleeps on the ledge, by her mother's paw. Scenes can hold her
## (`held`) and move her about themselves. Forward is +Z.

const SKIN := Color("d9d3f2")
const UNDER := Color(0.95, 0.93, 0.99, 1.0)
const BELLY := Color(1.0, 0.945, 0.845, 0.75)
const CREST := Color(1.0, 0.624, 0.741, 0.0)
const WING := Color(0.788, 0.722, 1.0, 0.5)
const HEM := Color(1.0, 0.68, 0.80, 0.5)
const LOOP_SECONDS := 150.0
const UP_AT := 7.5
const DOWN_AT := 18.0

var held := false
var flying := false
var _wings: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _head: Node3D
var _eyes: Array[Node3D] = []
var _skin: ShaderMaterial


func _ready() -> void:
	_skin = DragonKit.hide()
	_skin.set_shader_parameter("soft", 0.75)
	var body := _begin()
	Loft.skin(body, [[Vector3(0, 0.30, -0.42), 0.13, 0.13, SKIN, UNDER], [Vector3(0, 0.33, -0.28), 0.25, 0.23, SKIN, BELLY], [Vector3(0, 0.36, -0.06), 0.335, 0.31, SKIN, BELLY], [Vector3(0, 0.39, 0.12), 0.325, 0.30, SKIN, BELLY],
		[Vector3(0, 0.49, 0.25), 0.235, 0.21, SKIN, BELLY], [Vector3(0, 0.62, 0.31), 0.165, 0.155, SKIN, BELLY], [Vector3(0, 0.74, 0.33), 0.14, 0.13, SKIN, BELLY]], 28, true, 0.062)
	for k in 4:
		DragonKit.blade(body, Vector3(0, 0.62 + 0.035 * sin(k * 1.0 + 0.6), 0.10 - k * 0.135), Vector3.FORWARD, Vector3.UP, 0.15 - k * 0.018, 0.15, CREST)
	for s: float in [-1.0, 1.0]:
		for z: float in [0.17, -0.20]:
			var fat := 1.0 if z > 0.0 else 1.18
			Loft.skin(body, [[Vector3(s * 0.17, 0.33, z - 0.02), 0.10 * fat, 0.12 * fat, SKIN, UNDER], [Vector3(s * 0.225, 0.22, z), 0.105 * fat, 0.12 * fat, SKIN, UNDER], [Vector3(s * 0.235, 0.115, z + 0.01), 0.082 * fat, 0.085 * fat, SKIN, UNDER], [Vector3(s * 0.235, 0.065, z + 0.05), 0.095, 0.065, SKIN, UNDER], [Vector3(s * 0.235, 0.055, z + 0.13), 0.085, 0.05, UNDER, UNDER], [Vector3(s * 0.235, 0.05, z + 0.17), 0.03, 0.02, UNDER, UNDER]], 16, true, 0.05)
			for k in 3:
				var x := s * 0.235 + (k - 1) * 0.052
				DragonKit.horn(body, [Vector3(x, 0.05, z + 0.135), Vector3(x, 0.05, z + 0.175), Vector3(x, 0.015, z + 0.205)], [0.022, 0.017, 0.003], DragonKit.HORN, DragonKit.HORN, 8)
	_show(body, self)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.74, 0.34)
	add_child(_head)
	var h := _begin()
	Loft.skin(h, [[Vector3(0, 0.02, -0.29), 0.09, 0.09, SKIN, SKIN], [Vector3(0, 0.05, -0.20), 0.24, 0.22, SKIN, UNDER], [Vector3(0, 0.06, -0.05), 0.31, 0.275, SKIN, UNDER], [Vector3(0, 0.03, 0.11), 0.27, 0.22, SKIN, UNDER], [Vector3(0, -0.03, 0.23), 0.19, 0.135, SKIN, BELLY],
		[Vector3(0, -0.04, 0.33), 0.165, 0.11, SKIN, BELLY], [Vector3(0, -0.045, 0.395), 0.115, 0.078, SKIN, BELLY], [Vector3(0, -0.05, 0.42), 0.04, 0.03, SKIN, BELLY]], 30, true, 0.055)
	var smile := []
	for k in 9:
		var a := (k - 4) / 4.0
		smile.append([Vector3(sin(a * 1.25) * 0.170, -0.088 + 0.036 * a * a, 0.255 + cos(a * 1.25) * 0.150), 0.0055, 0.0055, Color(0.42, 0.26, 0.42, 0.0), Color(0.42, 0.26, 0.42, 0.0)])
	Loft.skin(h, smile, 6, true, 0.02)
	DragonKit.blade(h, Vector3(0, 0.315, -0.02), Vector3.FORWARD, Vector3.UP, 0.15, 0.17, CREST)
	DragonKit.blade(h, Vector3(0, 0.25, -0.17), Vector3(0, -0.45, -0.9).normalized(), Vector3(0, 0.9, -0.45).normalized(), 0.13, 0.15, CREST)
	for s: float in [-1.0, 1.0]:
		DragonKit.horn(h, [Vector3(s * 0.13, 0.27, -0.05), Vector3(s * 0.165, 0.36, -0.09), Vector3(s * 0.175, 0.43, -0.165)], [0.048, 0.033, 0.006], DragonKit.TIP, DragonKit.HORN)
		for k in 3:
			DragonKit.blade(h, Vector3(s * 0.285, 0.10 - k * 0.075, -0.10), Vector3(s * 0.25, 0.30 - k * 0.30, -0.9).normalized(), Vector3(s * 0.95, 0.30 - k * 0.32, 0.15).normalized(), 0.21 - k * 0.04, 0.13, CREST)
		Loft.skin(h, [[Vector3(s * 0.055, 0.045, 0.30), 0.012, 0.01, SKIN, SKIN], [Vector3(s * 0.058, 0.052, 0.355), 0.034, 0.022, SKIN, SKIN], [Vector3(s * 0.052, 0.025, 0.398), 0.012, 0.01, SKIN, SKIN]], 10, true, 0.05)
	_show(h, _head)
	for s: float in [-1.0, 1.0]:
		_ball(_head, 0.013, Color("4a4470"), Vector3(s * 0.058, 0.036, 0.386), Vector3(1.0, 0.8, 0.8))
		_ball(_head, 0.045, Color("ffb3c4"), Vector3(s * 0.205, -0.045, 0.165), Vector3(0.7, 0.62, 0.9))
		var eye := DragonKit.socket(0.112, Vector3(s * 0.60, 0.02, 0.80), Color("8d5fd6"), SKIN, _skin, 0.12, 0.80)
		eye.position = Vector3(s * 0.172, 0.085, 0.132)
		eye.scale = Vector3(1.0, 1.12, 1.0)
		_head.add_child(eye)
		_eyes.append(eye)
		var wing := Node3D.new()
		wing.position = Vector3(s * 0.20, 0.58, -0.02)
		add_child(wing)
		_wings.append(wing)
		_membrane(s, wing)
	var parent: Node3D = self
	for k in 5:
		var joint := Node3D.new()
		joint.position = Vector3(0, 0.30, -0.34) if k == 0 else Vector3(0, 0, -0.17)
		parent.add_child(joint)
		_tail.append(joint)
		var r0 := 0.150 - k * 0.026
		var r1 := 0.150 - (k + 1) * 0.026
		var st := _begin()
		Loft.skin(st, [[Vector3(0, 0, 0.05), r0, r0, SKIN, BELLY], [Vector3(0, 0, -0.03), r0 * 0.98, r0 * 0.98, SKIN, BELLY], [Vector3(0, 0, -0.17), r1, r1, SKIN, BELLY], [Vector3(0, 0, -0.21), r1 * 0.92, r1 * 0.92, SKIN, BELLY]], 18, true, 0.055)
		if k < 4:
			DragonKit.blade(st, Vector3(0, r0 * 0.9, -0.07), Vector3.FORWARD, Vector3.UP, 0.095 - k * 0.012, 0.12, CREST)
		else:
			for turn: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN]:
				DragonKit.blade(st, Vector3(0, 0, -0.17), (Vector3.FORWARD + turn * 0.35).normalized(), turn, 0.13, 0.17, CREST)
		_show(st, joint)
		parent = joint


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _show(st: SurfaceTool, on: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Palette.with_lods(st.commit())
	mi.material_override = _skin
	on.add_child(mi)


func _ball(parent: Node3D, radius: float, color: Color, at: Vector3, squash: Vector3) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	ball.mesh = mesh
	ball.material_override = Palette.toon(color)
	ball.position = at
	ball.scale = squash
	parent.add_child(ball)


## An arm, three fingers, and the sail between them.
func _membrane(s: float, on: Node3D) -> void:
	var st := _begin()
	var wrist := Vector3(0.30 * s, 0.15, 0.13)
	var tips := [Vector3(0.80 * s, 0.10, 0.0), Vector3(0.68 * s, 0.03, -0.30), Vector3(0.40 * s, 0.0, -0.44)]
	Loft.skin(st, [[Vector3.ZERO, 0.045, 0.045, SKIN, UNDER], [wrist * 0.55 + Vector3(0, 0.015, 0), 0.032, 0.032, SKIN, UNDER], [wrist, 0.026, 0.026, SKIN, UNDER]], 10, true, 0.04)
	DragonKit.horn(st, [wrist, wrist + Vector3(0.01 * s, 0.05, 0.03), wrist + Vector3(0.03 * s, 0.07, 0.07)], [0.018, 0.012, 0.002], DragonKit.HORN, DragonKit.HORN, 8)
	for tip: Vector3 in tips:
		Loft.skin(st, [[wrist, 0.022, 0.022, SKIN, UNDER], [wrist.lerp(tip, 0.5) + Vector3(0, 0.025, 0), 0.014, 0.014, SKIN, UNDER], [tip, 0.004, 0.004, SKIN, SKIN]], 8, true, 0.04)
	DragonKit.sail(st, wrist, tips[0], tips[1], 0, 0.05, 7, WING, HEM)
	DragonKit.sail(st, wrist, tips[1], tips[2], 1, 0.05, 7, WING, HEM)
	DragonKit.sail(st, wrist, tips[2], Vector3(0.02 * s, -0.02, -0.28), 2, 0.05, 7, WING, HEM)
	DragonKit.sail(st, wrist, Vector3(0.02 * s, -0.02, -0.28), Vector3(0, 0, 0), 3, 0.02, 7, WING, HEM)
	_show(st, on)


func _process(_delta: float) -> void:
	if not visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	if not held:
		_live(t)
	var beat := sin(t * (13.0 if flying else 2.0))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = s * (beat * 0.75 + 0.1 if flying else 0.65 + beat * 0.05)
		_wings[i].rotation.y = 0.0 if flying else -s * 0.75
	for k in _tail.size():
		_tail[k].rotation = Vector3(0.10 if flying else 0.02, sin(t * 2.6 - k * 0.7) * 0.22, 0)
	_head.rotation = Vector3(sin(t * 1.3) * 0.06, sin(t * 0.7) * 0.18, sin(t * 0.9) * 0.08)
	var open := 0.0 if _asleep() else 1.0 - sin(clampf(fmod(t, 4.3) / 0.2, 0.0, 1.0) * PI)
	for eye in _eyes:
		DragonKit.look(eye, open)


func _asleep() -> bool:
	return not held and not flying


## Where she would be now: on her loop, or curled up at home.
func _live(t: float) -> void:
	var hour := Town.hour()
	flying = hour > UP_AT and hour < DOWN_AT and Town.day() >= StoryState.little_day + 3      # it takes her a few days
	if not flying:
		var head := Frostpeak.dragon_head
		var s: Array = Island.PEAK_SITES.dragon
		global_position = Vector3(s[0].x + 12.0, s[2], s[0].y + 6.0)      # on the ledge, by her mother's paw
		rotation = Vector3(0, atan2(head.basis.z.x, head.basis.z.z) - 0.9, 0)
		scale = Vector3.ONE * 1.5
		return
	scale = Vector3.ONE * 1.5
	var here := _loop(t)
	var next := _loop(t + 0.2)
	global_position = here
	look_at(here + here - next, Vector3.UP)
	rotation.z = clampf(angle_difference(atan2(next.x - here.x, next.z - here.z), atan2(_loop(t + 1.2).x - next.x, _loop(t + 1.2).z - next.z)) * -1.2, -0.7, 0.7)


func _loop(t: float) -> Vector3:
	var a := TAU * t / LOOP_SECONDS
	return Vector3(sin(a) * 74.0 + sin(a * 5.0) * 9.0, 30.0 + sin(a * 3.0) * 8.0 + sin(a * 11.0) * 1.8, -70.0 + cos(a) * 88.0 + cos(a * 4.0) * 8.0)


## Points her nose along a direction, for scenes.
func face(direction: Vector3) -> void:
	rotation = Vector3(0, atan2(direction.x, direction.z), 0)
