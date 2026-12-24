class_name SkyDragon
extends Node3D
## The old dragon on the wing: the same indigo back, cream belly and rose crest as she has lying on the
## mountain, but in joints, so that she can swim through the air. Forward is -Z; twenty-odd metres from
## nose to tail. `speed` and `lean` are told to her by whoever steers (Mount); `rest` folds her up.

const BACK := Color("5361b2")
const SIDE := Color("8391d8")
const BELLY := Color("ffe9c6")
const CREST := Color("e88aa6")
const WING := Color("a3adf0")
const NECK := 6
const TAIL := 10

signal beaten                # a wing has come down

var speed := 0.0
var lean := 0.0
var climb := 0.0
var rest := 0.0              # 0 flying, 1 lying down
var sleepy := 0.0            # 1 is with her eyes shut
var low := 0.0               # 1 is with her head right down
var starlit := 0.0           # 1 is how she was when she was a star
var _skin: ShaderMaterial
var _veil: ShaderMaterial
var _neck: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _wings: Array = []       # [arm, hand]
var _legs: Array[Node3D] = []
var _head: Node3D
var _lids: Array[Node3D] = []
var _beat := 0.0
var _down := false
var _blink := 3.0


func _ready() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = Shader.new()
	_skin.shader.code = """shader_type spatial;
render_mode diffuse_burley;
uniform float star = 0.0;
varying vec3 p;
float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { p = VERTEX; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec2 g = vec2(atan(p.x, p.y) * 5.0 + p.x * 2.0, p.z * 3.2);
	g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
	vec2 f = fract(g) - vec2(0.5, 0.15);
	float scale = 1.0 - smoothstep(0.38, 0.62, length(f * vec2(1.0, 0.8)));
	c *= 0.84 + 0.24 * scale;
	float fleck = step(0.965, hash(floor(g))) * smoothstep(0.30, 0.05, length(f + vec2(0.0, -0.2)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = mix(c, vec3(1.0, 0.80, 0.52) * (0.55 + 0.45 * c.b), star * 0.75);
	EMISSION = c * 0.10 + vec3(0.60, 0.75, 1.0) * rim * 0.42 + vec3(1.0, 0.92, 0.70) * fleck * 1.1 + vec3(1.0, 0.78, 0.46) * star * (0.10 + rim * 1.1);
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
}"""
	_veil = ShaderMaterial.new()
	_veil.shader = Shader.new()
	_veil.shader.code = """shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform float star = 0.0;
varying vec2 at;
void vertex() { at = UV; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float vein = abs(sin(at.x * 3.14159 * 4.0));
	c = mix(c * 1.12, c * 0.72, smoothstep(0.94, 1.0, vein));
	vec2 q = at * vec2(26.0, 16.0);
	float luck = fract(sin(dot(floor(q), vec2(127.1, 311.7))) * 43758.5);
	float dot_ = smoothstep(0.16, 0.05, length(fract(q) - 0.5)) * step(0.88, luck);
	ALBEDO = mix(c, mix(vec3(1.0, 0.86, 0.60), vec3(1.0, 0.56, 0.52), at.y), star * 0.75);
	EMISSION = vec3(0.85, 0.90, 1.0) * dot_ * 0.9 + mix(vec3(0.30, 0.26, 0.60), vec3(0.86, 0.36, 0.58), at.y) * 0.16 + mix(vec3(1.0, 0.8, 0.5), vec3(1.0, 0.45, 0.5), at.y) * star * 0.18;
	BACKLIGHT = c * 0.7;
	ROUGHNESS = 0.7;
}"""
	_body()
	_make_neck()
	_make_tail()
	for s: float in [-1.0, 1.0]:
		_wing(s)
	_make_legs()


func shine(k: float) -> void:
	starlit = k
	_skin.set_shader_parameter("star", k)
	_veil.set_shader_parameter("star", k)


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _show(st: SurfaceTool, on: Node3D, mat: Material = null) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat if mat else _skin
	on.add_child(mi)


## A flat blade of crest, standing on a point.
func _fin(st: SurfaceTool, at: Vector3, tall: float, long: float) -> void:
	for side: float in [1.0, -1.0]:
		var pts := [at + Vector3(0, 0, -long * 0.5), at + Vector3(0, tall, long * 0.55), at + Vector3(0, 0, long * 0.5)]
		if side < 0.0:
			pts.reverse()
		for p: Vector3 in pts:
			st.set_normal(Vector3(side, 0.3, 0).normalized())
			st.set_color(CREST.lightened(0.25) if p.y > at.y + 0.05 else CREST)
			st.add_vertex(p + Vector3(side * 0.01, 0, 0))


func _body() -> void:
	var st := _begin()
	Loft.skin(st, [[Vector3(0, 0.05, -2.7), 0.75, 0.80, BACK, BELLY], [Vector3(0, 0.0, -1.9), 1.15, 1.20, BACK, BELLY], [Vector3(0, -0.05, -0.6), 1.45, 1.50, BACK, BELLY], [Vector3(0, -0.05, 0.9), 1.38, 1.42, BACK, BELLY],
		[Vector3(0, 0.0, 2.3), 1.10, 1.12, BACK, BELLY], [Vector3(0, 0.05, 3.2), 0.82, 0.84, BACK, BELLY]], 24)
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
		Loft.skin(st, [[Vector3(0, 0, 0.35), r0 * 0.96, r0 * 0.98, BACK, BELLY], [Vector3(0, 0, -0.1), r0, r0 * 1.02, BACK, BELLY], [Vector3(0, 0, -0.98), r1, r1 * 1.02, BACK, BELLY], [Vector3(0, 0, -1.25), r1 * 0.9, r1 * 0.92, BACK, BELLY]], 18)
		_fin(st, Vector3(0, r0 * 0.92, -0.4), 0.50 - i * 0.03, 0.75)
		_show(st, joint)
		on = joint
	_head = Node3D.new()
	_head.position = Vector3(0, 0.05, -1.0)
	on.add_child(_head)
	var h := _begin()
	Loft.skin(h, [[Vector3(0, 0.10, 0.55), 0.30, 0.30, BACK, BELLY], [Vector3(0, 0.16, 0.15), 0.68, 0.62, BACK, SIDE], [Vector3(0, 0.16, -0.40), 0.76, 0.66, BACK, SIDE], [Vector3(0, 0.06, -0.95), 0.60, 0.48, BACK, SIDE], [Vector3(0, -0.02, -1.55), 0.46, 0.34, BACK, SIDE],
		[Vector3(0, -0.02, -2.10), 0.42, 0.30, SIDE, SIDE], [Vector3(0, -0.06, -2.42), 0.22, 0.17, SIDE, SIDE]], 22)
	Loft.skin(h, [[Vector3(0, -0.22, 0.30), 0.34, 0.20, BELLY, BELLY], [Vector3(0, -0.32, -0.50), 0.52, 0.20, BELLY, BELLY], [Vector3(0, -0.30, -1.45), 0.37, 0.15, BELLY, BELLY], [Vector3(0, -0.24, -2.15), 0.22, 0.10, BELLY, BELLY], [Vector3(0, -0.22, -2.28), 0.05, 0.04, BELLY, BELLY]], 16)
	for s: float in [-1.0, 1.0]:
		# Horns that sweep back, a frill, brows.
		Loft.skin(h, [[Vector3(0.34 * s, 0.62, 0.05), 0.17, 0.17, Color("fff1d2"), Color("e8cfa4")], [Vector3(0.52 * s, 0.98, 0.62), 0.125, 0.125, Color("fff1d2"), Color("e8cfa4")], [Vector3(0.62 * s, 1.18, 1.35), 0.075, 0.075, Color("fff6e4"), Color("f0ddb8")], [Vector3(0.58 * s, 1.36, 2.0), 0.012, 0.012, Color("fff6e4"), Color("fff6e4")]], 10)
		for k in 3:
			Loft.skin(h, [[Vector3(0.62 * s, 0.10 - k * 0.20, 0.15), 0.06, 0.14, CREST, CREST], [Vector3((1.02 + 0.08 * k) * s, 0.22 - k * 0.32, 0.62), 0.03, 0.12, CREST, CREST.lightened(0.2)], [Vector3((1.28 - 0.05 * k) * s, 0.30 - k * 0.42, 1.15), 0.004, 0.01, CREST.lightened(0.4), CREST.lightened(0.4)]], 8)
		Loft.skin(h, [[Vector3(0.44 * s, 0.52, -0.92), 0.05, 0.03, BACK, BACK], [Vector3(0.56 * s, 0.60, -0.55), 0.13, 0.07, BACK, BACK], [Vector3(0.56 * s, 0.56, -0.12), 0.05, 0.03, BACK, BACK]], 8)
	_show(h, _head)
	for s: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(0.60 * s, 0.28, -0.56)
		_head.add_child(eye)
		for part: Array in [[0.215, Color("fff8ea"), Vector3.ZERO, Vector3(0.62, 1.05, 1.0), false], [0.150, Color("e8a93c"), Vector3(0.075 * s, 0.0, -0.035), Vector3(0.62, 1.12, 1.0), true], [0.092, Color("2a1c33"), Vector3(0.115 * s, 0.0, -0.045), Vector3(0.6, 1.3, 0.9), false], [0.034, Color.WHITE, Vector3(0.165 * s, 0.065, -0.085), Vector3.ONE, true]]:
			var ball := MeshInstance3D.new()
			ball.mesh = SphereMesh.new()
			ball.mesh.radius = part[0]
			ball.mesh.height = part[0] * 2.0
			ball.mesh.radial_segments = 20
			ball.mesh.rings = 12
			ball.position = part[2]
			ball.scale = part[3]
			ball.material_override = Palette.toon(part[1], 1.0, part[4])
			eye.add_child(ball)
		var lid := MeshInstance3D.new()
		lid.mesh = SphereMesh.new()
		lid.mesh.radius = 0.245
		lid.mesh.height = 0.49
		lid.scale = Vector3(0.80, 1.0, 1.05)
		lid.material_override = Palette.toon(SIDE)
		lid.position = Vector3(-0.02 * s, 0.30, 0)
		eye.add_child(lid)
		_lids.append(lid)
		var nose := Palette.cyl(0.05, 0.065, 0.04, Color("2b2848"), Vector3(0.17 * s, 0.17, -2.22))
		nose.rotation.x = 0.8
		_head.add_child(nose)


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
		Loft.skin(st, [[Vector3(0, 0, -0.30), r0 * 0.96, r0 * 0.96, BACK, BELLY], [Vector3(0, 0, 0.1), r0, r0, BACK, BELLY], [Vector3(0, 0, 1.12), r1, r1, BACK, BELLY], [Vector3(0, 0, 1.30), r1 * 0.9, r1 * 0.9, BACK, BELLY]], 14)
		if i < 8:
			_fin(st, Vector3(0, r0 * 0.9, 0.5), 0.46 - i * 0.035, 0.8)
		else:
			for s: float in [-1.0, 1.0]:      # the fan at the end of it
				for k in 2:
					for face: float in [1.0, -1.0]:
						var tri := [Vector3(0, 0, 0.2 + k * 0.4), Vector3((1.0 - k * 0.25) * s, 0.12, 1.1 + k * 0.5), Vector3(0, 0, 1.2 + k * 0.4)]
						if face * s < 0.0:
							tri.reverse()
						for p: Vector3 in tri:
							st.set_normal(Vector3(0, face, 0))
							st.set_color(CREST.lightened(0.2) if absf(p.x) > 0.2 else CREST)
							st.add_vertex(p)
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
	Loft.skin(bones, [[Vector3(-0.3 * s, 0, 0.1), 0.34, 0.30, BACK, SIDE], [Vector3(2.4 * s, 0.25, -0.75), 0.21, 0.19, BACK, SIDE], [Vector3(5.2 * s, 0.35, -0.9), 0.17, 0.16, BACK, SIDE]], 10)
	_show(bones, arm)
	var fingers := _begin()
	var tips := [Vector3(8.6 * s, 0.1, 1.3), Vector3(7.4 * s, -0.05, 3.6), Vector3(5.0 * s, -0.12, 5.2), Vector3(2.0 * s, -0.12, 5.6)]
	for t: Vector3 in tips:
		Loft.skin(fingers, [[Vector3.ZERO, 0.13, 0.12, BACK, SIDE], [t * 0.5 + Vector3(0, 0.22, -0.2), 0.075, 0.07, BACK, SIDE], [t, 0.014, 0.014, SIDE, SIDE]], 8)
	Loft.skin(fingers, [[Vector3(0, 0.05, 0), 0.10, 0.10, Color("fff1d2"), Color("fff1d2")], [Vector3(0.1 * s, 0.45, -0.35), 0.05, 0.05, Color("fff1d2"), Color("fff1d2")], [Vector3(0.3 * s, 0.62, -0.75), 0.005, 0.005, Color("fff1d2"), Color("fff1d2")]], 7)
	_show(fingers, hand)
	# The outer sail, between the fingers.
	var sail := _begin()
	for i in tips.size() - 1:
		_web(sail, Vector3.ZERO, tips[i], tips[i + 1], i / 4.0, (i + 1) / 4.0)
	_show(sail, hand, _veil)
	# The inner one, from the hand to her flank: its outer edge is the last finger, at rest.
	var inner := _begin()
	var wrist := Vector3(5.2 * s, 0.35, -0.9)
	_web(inner, wrist, wrist + tips[3], Vector3(2.6 * s, -0.35, 4.6), 0.0, 0.3)
	_web(inner, wrist, Vector3(2.6 * s, -0.35, 4.6), Vector3(-0.1 * s, -0.5, 3.9), 0.3, 0.7)
	_web(inner, wrist, Vector3(-0.1 * s, -0.5, 3.9), Vector3(-0.2 * s, 0.0, 0.2), 0.7, 1.0)
	_show(inner, arm, _veil)
	_wings.append([arm, hand, s])


## A sail between three points, its far edge drawn in a little, like cloth on a line.
func _web(st: SurfaceTool, root: Vector3, a: Vector3, b: Vector3, u0: float, u1: float) -> void:
	var n := 5
	var grid := []
	for i in n + 1:
		var row := []
		var k := i / float(n)
		for j in n + 1:
			var t := j / float(n)
			var out := a.lerp(b, t)
			out = out.lerp(root, 0.16 * sin(t * PI))
			var p := root.lerp(out, k)
			p.y -= 0.35 * sin(t * PI) * sin(k * PI * 0.8)
			row.append([p, lerpf(u0, u1, t), k])
		grid.append(row)
	for i in n:
		for j in n:
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i, j + 1), Vector2i(i + 1, j), Vector2i(i + 1, j + 1)]:
				var g: Array = grid[q.x][q.y]
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(g[1] * 4.0, g[2]))
				st.set_color(SIDE.lerp(WING, g[2]).lerp(CREST, smoothstep(0.55, 1.0, g[2]) * 0.65))
				st.add_vertex(g[0])


func _make_legs() -> void:
	for i in 4:
		var s := 1.0 if i % 2 == 0 else -1.0
		var leg := Node3D.new()
		leg.position = Vector3(0.95 * s, -0.75, -1.5 if i < 2 else 1.9)
		add_child(leg)
		var st := _begin()
		Loft.skin(st, [[Vector3(0, 0.3, 0), 0.30, 0.34, SIDE, SIDE], [Vector3(0.1 * s, -0.2, 0.1), 0.40, 0.46, BACK, SIDE], [Vector3(0.12 * s, -0.85, 0.5), 0.24, 0.26, BACK, SIDE], [Vector3(0.1 * s, -1.25, 0.25), 0.20, 0.20, SIDE, BELLY], [Vector3(0.1 * s, -1.5, -0.15), 0.30, 0.18, SIDE, BELLY], [Vector3(0.1 * s, -1.55, -0.45), 0.20, 0.10, SIDE, BELLY]], 12)
		for k in 3:
			var x := (0.1 + (k - 1) * 0.16) * s
			Loft.skin(st, [[Vector3(x, -1.55, -0.42), 0.07, 0.07, Color("fff1d2"), Color("fff1d2")], [Vector3(x, -1.62, -0.68), 0.008, 0.008, Color("fff1d2"), Color("fff1d2")]], 7)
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
	for lid in _lids:
		lid.visible = _blink < 0.0 or sleepy > 0.0
		lid.position.y = lerpf(0.30, 0.02, maxf(sleepy, sin(clampf(-_blink / 0.18, 0.0, 1.0) * PI) if _blink < 0.0 else 0.0))
