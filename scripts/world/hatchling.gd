class_name Hatchling
extends Node3D
## The young dragon that hatches at the end of Chapter Eight. By day she flies a wide, untidy loop
## over the town and the meadow; from dusk she sleeps by her mother's nose. Scenes can hold her
## (`held`) and move her about themselves. Forward is +Z.

const SKIN := Color("9fd8e6")
const BELLY := Color("fff0d6")
const CREST := Color("ff9fbd")
const WING := Color("c9b8ff")
const LOOP_SECONDS := 150.0
const UP_AT := 7.5
const DOWN_AT := 18.0

var held := false
var flying := false
var _wings: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _head: Node3D
var _eyes: Array[Node3D] = []


func _ready() -> void:
	_ball(self, 0.34, SKIN, Vector3(0, 0.36, 0), Vector3(0.95, 0.95, 1.2))
	_ball(self, 0.29, BELLY, Vector3(0, 0.31, 0.08), Vector3(0.9, 0.92, 1.18))
	_head = Node3D.new()
	_head.position = Vector3(0, 0.74, 0.34)
	add_child(_head)
	_ball(_head, 0.29, SKIN, Vector3.ZERO, Vector3(1.05, 0.95, 1.0))
	_ball(_head, 0.17, SKIN, Vector3(0, -0.06, 0.23), Vector3(1.1, 0.75, 1.0))
	_ball(_head, 0.15, BELLY, Vector3(0, -0.12, 0.22), Vector3(1.1, 0.55, 1.0))
	for s: float in [-1.0, 1.0]:
		_ball(_head, 0.018, Color("4a4470"), Vector3(s * 0.05, -0.01, 0.385))
		var eye := Node3D.new()
		eye.position = Vector3(s * 0.165, 0.06, 0.18)
		_head.add_child(eye)
		_eyes.append(eye)
		_ball(eye, 0.088, Color("3b2a4a"), Vector3.ZERO, Vector3(0.8, 1.15, 0.7))
		_ball(eye, 0.024, Color.WHITE, Vector3(-s * 0.005, 0.038, 0.050), Vector3.ONE, true)
		_ball(_head, 0.045, Color("ffb3c4"), Vector3(s * 0.21, -0.07, 0.17), Vector3(1.0, 0.6, 0.6))
		var horn := Palette.cyl(0.0, 0.05, 0.17, Color("fff4d8"), Vector3(s * 0.13, 0.29, -0.06))
		horn.rotation = Vector3(-0.5, 0, -s * 0.3)
		_head.add_child(horn)
		var ear := Palette.cyl(0.0, 0.07, 0.26, CREST, Vector3(s * 0.31, 0.06, -0.08))
		ear.rotation = Vector3(-0.5, 0, -s * 1.25)
		ear.scale.z = 0.4
		_head.add_child(ear)
		for z: float in [0.2, -0.22]:
			_ball(self, 0.11, SKIN, Vector3(s * 0.21, 0.10, z), Vector3(1.0, 0.95, 1.25))
		var wing := Node3D.new()
		wing.position = Vector3(s * 0.20, 0.60, -0.02)
		add_child(wing)
		_wings.append(wing)
		wing.add_child(_membrane(s))
	for k in 3:
		_spine(self, Vector3(0, 0.70 - k * 0.05, -0.04 - k * 0.15), 0.13 - k * 0.02)
	_spine(_head, Vector3(0, 0.30, 0.02), 0.13)
	var parent: Node3D = self
	for k in 5:
		var joint := Node3D.new()
		joint.position = Vector3(0, 0.30, -0.34) if k == 0 else Vector3(0, 0, -0.17)
		parent.add_child(joint)
		_tail.append(joint)
		_ball(joint, 0.15 - k * 0.022, SKIN, Vector3(0, 0, -0.05), Vector3(1.0, 1.0, 1.3))
		parent = joint
	_ball(parent, 0.10, CREST, Vector3(0, 0, -0.16), Vector3(0.35, 1.1, 1.2))


func _ball(parent: Node3D, radius: float, color: Color, at: Vector3, squash := Vector3.ONE, glow := false) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	ball.mesh = mesh
	ball.material_override = Palette.toon(color, 1.0, glow)
	ball.position = at
	ball.scale = squash
	parent.add_child(ball)


func _spine(parent: Node3D, at: Vector3, tall: float) -> void:
	var spike := Palette.cyl(0.0, 0.045, tall, CREST, at)
	spike.rotation.x = -0.45
	parent.add_child(spike)


func _membrane(s: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root := Vector3.ZERO
	var edge := [Vector3(0.30, 0.16, 0.16), Vector3(0.78, 0.10, 0.02), Vector3(0.62, 0.02, -0.20), Vector3(0.56, 0.0, -0.36), Vector3(0.36, 0.0, -0.30), Vector3(0.24, 0.0, -0.40), Vector3(0.02, 0.0, -0.24)]
	for i in edge.size() - 1:
		for v: Vector3 in [root, edge[i], edge[i + 1]]:
			st.add_vertex(v * Vector3(s, 1, 1))
	st.generate_normals()
	var wing := MeshInstance3D.new()
	wing.mesh = st.commit()
	var skin := Palette.toon(WING).duplicate() as StandardMaterial3D
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing.material_override = skin
	return wing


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
	var shut := 0.12 if fmod(t, 4.3) < 0.14 or _asleep() else 1.0
	for eye in _eyes:
		eye.scale.y = shut


func _asleep() -> bool:
	return not held and not flying


## Where she would be now: on her loop, or curled up at home.
func _live(t: float) -> void:
	var hour := Town.hour()
	flying = hour > UP_AT and hour < DOWN_AT
	if not flying:
		var head := Frostpeak.dragon_head
		global_position = head * Vector3(2.9, 0, 2.6)
		global_position.y = Island.height(global_position.x, global_position.z)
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
