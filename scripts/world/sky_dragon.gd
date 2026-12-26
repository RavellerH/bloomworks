class_name SkyDragon
extends Node3D
## What the old dragon dreams of herself, on the wing: as white as she is lying on the mountain, no larger than
## a house, and in joints, so that she can swim through the air. Forward is -Z; twenty-odd metres from
## nose to tail. `speed` and `lean` are told to her by whoever steers (Mount); `rest` folds her up.

const BACK := DragonKit.BACK
const SIDE := DragonKit.SIDE
const BELLY := DragonKit.BELLY
const CREST := DragonKit.CREST
const HORN := DragonKit.HORN
const GRAIN := 0.24
const NECK := 6
const TAIL := 10

signal beaten                # a wing has come down

var speed := 0.0
var lean := 0.0
var climb := 0.0
var rest := 0.0              # 0 flying, 1 lying down
var sleepy := 0.0            # 1 is with her eyes shut
var low := 0.0               # 1 is with her head right down
var held := 0.0              # 1 is with her wings held out level
var starlit := 0.0           # 1 is how she was when she was a star
var _skin: ShaderMaterial
var _neck: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _wings: Array = []       # [arm, hand]
var _legs: Array[Node3D] = []
var _head: Node3D
var _eyes: Array[Node3D] = []
var _beat := 0.0
var _down := false
var _blink := 3.0


func _ready() -> void:
	_skin = DragonBody.pearl()
	_body()
	_make_neck()
	_make_tail()
	for s: float in [-1.0, 1.0]:
		_wing(s)
	_make_legs()


func shine(k: float) -> void:
	starlit = k
	_skin.set_shader_parameter("star", k)


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _show(st: SurfaceTool, on: Node3D) -> void:
	var mi := MeshInstance3D.new()
	st.index()
	mi.mesh = st.commit()
	mi.material_override = _skin
	on.add_child(mi)


func _fin(st: SurfaceTool, at: Vector3, tall: float, long: float) -> void:
	DragonKit.blade(st, at, Vector3.BACK, Vector3.UP, tall, long)


func _body() -> void:
	var st := _begin()
	Loft.skin(st, [[Vector3(0, 0.05, -2.7), 0.75, 0.80, BACK, BELLY], [Vector3(0, 0.0, -1.9), 1.15, 1.20, BACK, BELLY], [Vector3(0, -0.05, -0.6), 1.45, 1.50, BACK, BELLY], [Vector3(0, -0.05, 0.9), 1.38, 1.42, BACK, BELLY],
		[Vector3(0, 0.0, 2.3), 1.10, 1.12, BACK, BELLY], [Vector3(0, 0.05, 3.2), 0.82, 0.84, BACK, BELLY]], 32, true, GRAIN)
	for i in 5:
		if i in [0, 1]:       # where she sits
			continue
		_fin(st, Vector3(0, 1.30 - absf(i - 2) * 0.10, -0.6 + i * 0.85), 0.62, 0.9)
	_show(st, self)


func _make_neck() -> void:
	var on: Node3D = self
	for i in NECK:
		var joint := Node3D.new()
		joint.position = Vector3(0, 0.20, -2.45) if i == 0 else Vector3(0, 0, -0.98)
		on.add_child(joint)
		_neck.append(joint)
		var r0 := lerpf(0.82, 0.46, i / float(NECK))
		var r1 := lerpf(0.82, 0.46, (i + 1) / float(NECK))
		var st := _begin()
		Loft.skin(st, [[Vector3(0, 0, 0.35), r0 * 0.96, r0 * 0.98, BACK, BELLY], [Vector3(0, 0, -0.1), r0, r0 * 1.02, BACK, BELLY], [Vector3(0, 0, -0.98), r1, r1 * 1.02, BACK, BELLY], [Vector3(0, 0, -1.25), r1 * 0.9, r1 * 0.92, BACK, BELLY]], 24, true, GRAIN)
		for k in 2:
			_fin(st, Vector3(0, r0 * 0.92, -0.12 - k * 0.5), 0.50 - i * 0.03, 0.56)
		_show(st, joint)
		on = joint
	_head = Node3D.new()
	_head.position = Vector3(0, 0.05, -1.0)
	on.add_child(_head)
	var h := _begin()
	Loft.skin(h, [[Vector3(0, 0.10, 0.60), 0.34, 0.34, BACK, SIDE], [Vector3(0, 0.17, 0.20), 0.66, 0.60, BACK, SIDE], [Vector3(0, 0.17, -0.30), 0.72, 0.64, BACK, SIDE], [Vector3(0, 0.10, -0.75), 0.58, 0.50, BACK, SIDE], [Vector3(0, 0.02, -1.15), 0.47, 0.35, BACK, SIDE],
		[Vector3(0, -0.02, -1.60), 0.42, 0.28, BACK, SIDE], [Vector3(0, 0.0, -2.05), 0.43, 0.28, BACK, SIDE], [Vector3(0, -0.04, -2.32), 0.33, 0.21, BACK, SIDE], [Vector3(0, -0.08, -2.46), 0.13, 0.09, SIDE, SIDE]], 30, true, 0.15)
	Loft.skin(h, [[Vector3(0, -0.22, 0.30), 0.40, 0.20, SIDE, BELLY], [Vector3(0, -0.32, -0.40), 0.56, 0.20, SIDE, BELLY], [Vector3(0, -0.31, -1.30), 0.39, 0.14, SIDE, BELLY], [Vector3(0, -0.27, -1.95), 0.35, 0.12, SIDE, BELLY], [Vector3(0, -0.24, -2.24), 0.17, 0.07, SIDE, BELLY]], 22, true, 0.15)
	for s: float in [-1.0, 1.0]:
		DragonKit.horn(h, [Vector3(0.32 * s, 0.56, 0.0), Vector3(0.44 * s, 0.88, 0.42), Vector3(0.58 * s, 1.08, 1.05), Vector3(0.62 * s, 1.22, 1.62), Vector3(0.54 * s, 1.44, 2.1)], [0.19, 0.155, 0.11, 0.065, 0.01], DragonKit.TIP, HORN, 14)
		DragonKit.horn(h, [Vector3(0.56 * s, 0.36, 0.15), Vector3(0.78 * s, 0.46, 0.50), Vector3(0.88 * s, 0.44, 0.92)], [0.085, 0.055, 0.008], DragonKit.TIP, HORN)
		Loft.skin(h, [[Vector3(0.33 * s, 0.50, -1.12), 0.03, 0.03, BACK, BACK], [Vector3(0.46 * s, 0.63, -0.82), 0.10, 0.06, BACK, BACK], [Vector3(0.57 * s, 0.645, -0.45), 0.11, 0.065, BACK, BACK], [Vector3(0.63 * s, 0.52, -0.08), 0.04, 0.035, BACK, BACK]], 12, true, 0.13)   # brow
		Loft.skin(h, [[Vector3(0.36 * s, 0.0, -1.42), 0.04, 0.04, SIDE, SIDE], [Vector3(0.50 * s, 0.03, -0.92), 0.12, 0.09, SIDE, SIDE], [Vector3(0.63 * s, 0.0, -0.40), 0.15, 0.13, SIDE, SIDE], [Vector3(0.64 * s, -0.02, 0.05), 0.06, 0.06, SIDE, SIDE]], 12, true, 0.13)   # cheekbone
		Loft.skin(h, [[Vector3(0.18 * s, 0.18, -1.80), 0.04, 0.03, BACK, BACK], [Vector3(0.19 * s, 0.22, -2.04), 0.12, 0.08, BACK, BACK], [Vector3(0.18 * s, 0.16, -2.24), 0.08, 0.06, BACK, BACK], [Vector3(0.14 * s, 0.07, -2.36), 0.02, 0.02, SIDE, SIDE]], 12, true, 0.13)   # nostril
		DragonKit.horn(h, [Vector3(0.27 * s, -0.26, -1.65), Vector3(0.52 * s, -0.38, -1.45), Vector3(0.70 * s, -0.34, -1.05), Vector3(0.86 * s, -0.18, -0.70)], [0.030, 0.024, 0.015, 0.003], CREST, CREST)
		var ribs := []
		for k in 4:
			var root := Vector3(s * (0.60 - 0.04 * k), 0.30 - k * 0.20, 0.22)
			var tip := Vector3(s * (1.22 - 0.09 * k), 0.70 - k * 0.42, 0.98 - absf(k - 1.2) * 0.14)
			var mid := root.lerp(tip, 0.55) + Vector3(s * 0.10, 0.05, -0.05)
			ribs.append([root, mid, tip])
			DragonKit.horn(h, [root, mid, tip], [0.055, 0.032, 0.005], SIDE, SIDE, 8)
		for k in 3:
			DragonKit.skin_between(h, func(u: float, v: float) -> Vector3:
				var end := v * (1.0 - 0.26 * sin(u * PI))
				return _bend(ribs[k], end).lerp(_bend(ribs[k + 1], end), u), k, 5)
	_show(h, _head)
	for s: float in [-1.0, 1.0]:
		var eye := DragonKit.socket(0.215, Vector3(0.84 * s, 0.06, -0.54), Color("ffb63c"), BACK, _skin)
		eye.position = Vector3(0.50 * s, 0.30, -0.60)
		_head.add_child(eye)
		_eyes.append(eye)
		var nose := MeshInstance3D.new()
		var hole := SphereMesh.new()
		hole.radius = 0.5
		hole.height = 1.0
		hole.radial_segments = 12
		hole.rings = 6
		nose.mesh = hole
		nose.material_override = Palette.toon(Color("1d1a33"))
		nose.position = Vector3(0.20 * s, 0.235, -2.17)
		nose.rotation = Vector3(-0.6, -0.5 * s, 0.5 * s)
		nose.scale = Vector3(0.075, 0.06, 0.13)
		_head.add_child(nose)


func _bend(line: Array, t: float) -> Vector3:
	return (line[0] as Vector3).lerp(line[1], t).lerp((line[1] as Vector3).lerp(line[2], t), t)


func _make_tail() -> void:
	var on: Node3D = self
	for i in TAIL:
		var joint := Node3D.new()
		joint.position = Vector3(0, 0.05, 2.95) if i == 0 else Vector3(0, 0, 1.12)
		on.add_child(joint)
		_tail.append(joint)
		var r0 := lerpf(0.82, 0.10, i / float(TAIL))
		var r1 := lerpf(0.82, 0.10, (i + 1) / float(TAIL))
		var st := _begin()
		Loft.skin(st, [[Vector3(0, 0, -0.30), r0 * 0.96, r0 * 0.96, BACK, BELLY], [Vector3(0, 0, 0.1), r0, r0, BACK, BELLY], [Vector3(0, 0, 1.12), r1, r1, BACK, BELLY], [Vector3(0, 0, 1.30), r1 * 0.9, r1 * 0.9, BACK, BELLY]], 20, true, GRAIN * lerpf(1.0, 0.6, i / float(TAIL)))
		if i < 8:
			for k in 2:
				_fin(st, Vector3(0, lerpf(r0, r1, 0.2 + k * 0.5) * 0.92, 0.24 + k * 0.56), 0.46 - i * 0.035, 0.6)
		else:
			for s: float in [-1.0, 1.0]:      # the fan at the end of it
				for k in 3:
					DragonKit.blade(st, Vector3(0, 0, 0.35 + k * 0.32), Vector3(0.35 * s, 0, 1).normalized(), Vector3(s, 0.10, 0).normalized(), 0.95 - k * 0.22, 0.7)
		_show(st, joint)
		on = joint


## An arm, a hand, and the sail between their fingers and her side.
func _wing(s: float) -> void:
	var arm := Node3D.new()
	arm.position = Vector3(1.05 * s, 0.75, -1.1)
	add_child(arm)
	var hand := Node3D.new()
	hand.position = Vector3(5.2 * s, 0.35, -0.9)
	arm.add_child(hand)
	var bones := _begin()
	Loft.skin(bones, [[Vector3(-0.3 * s, 0, 0.1), 0.34, 0.30, BACK, SIDE], [Vector3(2.4 * s, 0.25, -0.75), 0.21, 0.19, BACK, SIDE], [Vector3(5.2 * s, 0.35, -0.9), 0.17, 0.16, BACK, SIDE]], 16, true, 0.17)
	_show(bones, arm)
	var fingers := _begin()
	var tips := [Vector3(8.6 * s, 0.1, 1.3), Vector3(7.4 * s, -0.05, 3.6), Vector3(5.0 * s, -0.12, 5.2), Vector3(2.0 * s, -0.12, 5.6)]
	for t: Vector3 in tips:
		Loft.skin(fingers, [[Vector3.ZERO, 0.13, 0.12, BACK, SIDE], [t * 0.5 + Vector3(0, 0.22, -0.2), 0.075, 0.07, BACK, SIDE], [t, 0.014, 0.014, SIDE, SIDE]], 10, true, 0.12)
	DragonKit.horn(fingers, [Vector3(0, 0.05, 0), Vector3(0.1 * s, 0.45, -0.35), Vector3(0.3 * s, 0.62, -0.75)], [0.10, 0.06, 0.006], DragonKit.TIP, HORN)
	_show(fingers, hand)
	# The outer sail, between the fingers.
	var sail := _begin()
	for i in tips.size() - 1:
		DragonKit.sail(sail, Vector3.ZERO, tips[i], tips[i + 1], i)
	_show(sail, hand)
	# The inner one, from the hand to her flank: its outer edge is the last finger, at rest.
	var inner := _begin()
	var wrist := Vector3(5.2 * s, 0.35, -0.9)
	DragonKit.sail(inner, wrist, wrist + tips[3], Vector3(2.6 * s, -0.35, 4.6), 0)
	DragonKit.sail(inner, wrist, Vector3(2.6 * s, -0.35, 4.6), Vector3(-0.1 * s, -0.5, 3.9), 1)
	DragonKit.sail(inner, wrist, Vector3(-0.1 * s, -0.5, 3.9), Vector3(-0.2 * s, 0.0, 0.2), 2)
	_show(inner, arm)
	_wings.append([arm, hand, s])


func _make_legs() -> void:
	for i in 4:
		var s := 1.0 if i % 2 == 0 else -1.0
		var leg := Node3D.new()
		leg.position = Vector3(0.95 * s, -0.75, -1.5 if i < 2 else 1.9)
		add_child(leg)
		var st := _begin()
		Loft.skin(st, [[Vector3(0, 0.3, 0), 0.30, 0.34, SIDE, SIDE], [Vector3(0.1 * s, -0.2, 0.1), 0.40, 0.46, BACK, SIDE], [Vector3(0.12 * s, -0.85, 0.5), 0.24, 0.26, BACK, SIDE], [Vector3(0.1 * s, -1.25, 0.25), 0.20, 0.20, SIDE, BELLY], [Vector3(0.1 * s, -1.5, -0.15), 0.30, 0.18, SIDE, BELLY], [Vector3(0.1 * s, -1.55, -0.45), 0.20, 0.10, SIDE, BELLY]], 18, true, 0.17)
		for k in 3:
			var x := (0.1 + (k - 1) * 0.16) * s
			Loft.skin(st, [[Vector3(x, -1.50, -0.22), 0.08, 0.08, SIDE, SIDE], [Vector3(x, -1.52, -0.46), 0.085, 0.09, SIDE, SIDE], [Vector3(x, -1.56, -0.58), 0.05, 0.06, SIDE, SIDE]], 10, true, 0.11)
			DragonKit.horn(st, [Vector3(x, -1.54, -0.55), Vector3(x, -1.56, -0.72), Vector3(x, -1.68, -0.86)], [0.055, 0.040, 0.005], HORN, DragonKit.TIP, 8)
		_show(st, leg)
		_legs.append(leg)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var t := Time.get_ticks_msec() * 0.001
	var work := clampf(0.55 + climb * 1.6 - speed * 0.012, 0.08, 1.0) * (1.0 - rest)
	_beat += delta * lerpf(1.1, 4.2, work)
	var up := sin(_beat)
	if cos(_beat) < 0.0 and not _down and rest < 0.5:
		beaten.emit()
	_down = cos(_beat) < 0.0
	for w: Array in _wings:
		var s: float = w[2]
		w[0].rotation = Vector3(0.10 * cos(_beat) * work, lerpf(0.0, -s * 1.30, rest), s * lerpf(0.16 + up * lerpf(0.10, 0.62, work), 0.95, rest))
		w[1].rotation = Vector3(0, lerpf(0.0, -s * 2.3, rest), s * lerpf(-0.10 + sin(_beat - 0.9) * lerpf(0.08, 0.50, work), -0.55, rest))
		if held > 0.0:
			w[0].rotation = w[0].rotation.lerp(Vector3(0, 0, s * (0.02 + up * 0.012)), held)
			w[1].rotation = w[1].rotation.lerp(Vector3(0, 0, s * (-0.06 + up * 0.02)), held)
	for i in NECK:
		var k := i / float(NECK - 1)
		var wave := sin(t * 0.9 - i * 0.5) * 0.025
		var arch: float = (0.13 if i < 3 else -0.15) * (1.0 - rest) + rest * lerpf([0.10, 0.16, 0.14, -0.06, -0.20, -0.22][i], [-0.31, -0.15, 0.04, 0.14, 0.15, 0.13][i], low)
		_neck[i].rotation = Vector3(arch + wave + climb * 0.06, lean * -0.10 + sin(t * 0.6 - k) * 0.03 + rest * 0.16, 0)
	_head.rotation = Vector3(climb * 0.10 + sin(t * 0.8) * 0.03 - rest * 0.02, lean * -0.18, lean * 0.12)
	for i in TAIL:
		_tail[i].rotation = Vector3(sin(t * 1.4 - i * 0.55) * (0.05 + 0.004 * i) - climb * 0.05 + rest * (0.05 if i < 2 else 0.0), lean * 0.09 + sin(t * 1.0 - i * 0.5) * 0.05 - rest * 0.20, 0)
	for i in 4:
		_legs[i].rotation.x = lerpf(1.15 if i < 2 else 1.35, 0.95 if i < 2 else 1.25, rest)
	position.y = move_toward(position.y, 0.0, delta) if rest > 0.5 else up * -0.12 * work
	_blink -= delta
	if _blink < -0.18:
		_blink = randf_range(2.5, 6.0)
	for eye in _eyes:
		DragonKit.look(eye, 1.0 - maxf(sleepy, sin(clampf(-_blink / 0.18, 0.0, 1.0) * PI) if _blink < 0.0 else 0.0))
