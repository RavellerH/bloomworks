class_name DragonBody
extends Node3D
## The old dragon's own body, grown back round her bones at the end of Chapter Seven: neck, flanks
## and tail along the spine, folded wings, paws and a crest. `fill` closes it from the tail to the
## nose, 0 nothing to 1 whole. One mesh, in the hide all the dragons share (DragonKit).

const AROUND := 32
const FINE := 3               # rings to every joint of the spine

var spine: Array[Vector3] = []
var ground := 0.0
var head := Transform3D()
var fill := 0.0: set = _set_fill
var _body: MeshInstance3D
var _skin: ShaderMaterial
var _whole := DragonKit.hide()
var _details: Node3D
var _bodies: Array[StaticBody3D] = []
var _st: SurfaceTool


func _ready() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_uv(Vector2.ZERO)
	_st.set_uv2(Vector2.ZERO)
	_trunk()
	_head()
	for s: float in [-1.0, 1.0]:
		_wing(s)
		_legs(s)
	_crest()
	_st.index()
	_body = MeshInstance3D.new()
	_body.mesh = Palette.with_lods(_st.commit())
	_skin = DragonKit.hide(true)
	add_child(_body)
	_details = Node3D.new()
	_details.transform = head
	add_child(_details)
	for s: float in [-1.0, 1.0]:
		var nostril := MeshInstance3D.new()
		var hole := SphereMesh.new()
		hole.radius = 0.5
		hole.height = 1.0
		hole.radial_segments = 14
		hole.rings = 7
		nostril.mesh = hole
		nostril.material_override = Palette.toon(Color("1d1a33"))
		nostril.position = Vector3(s * 0.40, 0.66, 3.98)
		nostril.rotation = Vector3(0.7, s * 0.5, s * 0.5)
		nostril.scale = Vector3(0.15, 0.12, 0.27)
		_details.add_child(nostril)
	for i in range(1, spine.size(), 3):
		var solid := StaticBody3D.new()
		solid.collision_mask = 0
		solid.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = _girth(i)
		shape.shape = ball
		solid.position = _core(i)
		solid.add_child(shape)
		add_child(solid)
		_bodies.append(solid)
	fill = 0.0


func _set_fill(value: float) -> void:
	fill = value
	if _skin == null:
		return
	visible = value > 0.001
	_skin.set_shader_parameter("fill", value)
	_body.material_override = _whole if value >= 1.0 else _skin
	_details.visible = value > 0.97
	for bone in Frostpeak._bones:
		bone.visible = value <= 0.97
	for solid in _bodies:
		solid.collision_layer = 1 if value > 0.97 else 0


func _along(f: float) -> float:
	return f / (spine.size() - 1.0)


func _bone(f: float) -> Vector3:
	var last := spine.size() - 1
	var i := clampi(int(f), 0, last - 1)
	return spine[i].cubic_interpolate(spine[i + 1], spine[maxi(i - 1, 0)], spine[mini(i + 2, last)], f - i)


## Half her width at a place along the spine.
func _girth(f: float) -> float:
	var reach := (_bone(f).y - ground + 0.4) / 1.6
	var r := maxf(reach * 1.18, 1.0) * lerpf(1.0, 0.16, smoothstep(0.62, 1.0, _along(f)))
	return r * (1.0 + 0.07 * exp(-pow((f - 6.5) / 2.2, 2.0)) + 0.07 * exp(-pow((f - 19.0) / 2.6, 2.0)))   # shoulders, haunches


func _core(f: float) -> Vector3:
	return _bone(f) - Vector3(0, _girth(f) * 0.76, 0)


## The way her tail lies from here.
func _ahead(f: float) -> Vector3:
	return (_bone(minf(f + 0.6, spine.size() - 1.0)) - _bone(maxf(f - 0.6, 0.0))).normalized()


func _across(f: float) -> Vector3:
	var d := _ahead(f)
	return Vector3(-d.z, 0, d.x).normalized()


## A point on her hide, or `lift` off it: `a` is 0 at her side and a quarter turn on her back.
func _on(f: float, a: float, s: float, lift := 0.0) -> Vector3:
	var r := _girth(f)
	var at := _core(f) + _across(f) * s * cos(a) * (r * 1.06 + lift) + Vector3.UP * sin(a) * (r + lift)
	at.y = maxf(at.y, ground + 0.12)
	return at


## A sheet between rows of [position, colour, uv, how far along her]. With `cores` the rows go right round.
func _sheet(rows: Array, cores: Array = []) -> void:
	var normals := []
	for i in rows.size():
		var n: int = rows[i].size()
		var line := []
		for k in n:
			var left := k - 1 if k > 0 else (n - 2 if not cores.is_empty() else 0)
			var right := k + 1 if k < n - 1 else (1 if not cores.is_empty() else n - 1)
			var out: Vector3 = (rows[i][right][0] - rows[i][left][0]).cross(rows[mini(i + 1, rows.size() - 1)][k][0] - rows[maxi(i - 1, 0)][k][0]).normalized()
			if not cores.is_empty() and out.dot(rows[i][k][0] - cores[i]) < 0.0:
				out = -out
			line.append(out)
		normals.append(line)
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			for tri: Array in [[[i, k], [i + 1, k], [i, k + 1]], [[i, k + 1], [i + 1, k], [i + 1, k + 1]]]:
				var a: Vector3 = rows[tri[0][0]][tri[0][1]][0]
				var b: Vector3 = rows[tri[1][0]][tri[1][1]][0]
				var c: Vector3 = rows[tri[2][0]][tri[2][1]][0]
				if (c - a).cross(b - a).dot(normals[tri[0][0]][tri[0][1]]) < 0.0:
					tri.reverse()
				for q: Array in tri:
					var p: Array = rows[q[0]][q[1]]
					_st.set_normal(normals[q[0]][q[1]])
					_st.set_color(p[1])
					_st.set_uv(p[2])
					_st.set_uv2(Vector2(1.0 - p[3], 0))
					_st.add_vertex(p[0])


func _trunk() -> void:
	var rows := []
	var cores := []
	var walked := 0.0
	var many := (spine.size() - 1) * FINE
	for i in many + 1:
		var f := i / float(FINE)
		if i > 0:
			walked += _bone(f).distance_to(_bone(f - 1.0 / FINE))
		var row := []
		var r := _girth(f)
		for k in AROUND + 1:
			var a := TAU * k / AROUND - PI / 2.0
			var at := _core(f) + _across(f) * cos(a) * r * 1.06 + Vector3.UP * sin(a) * r
			at.y = maxf(at.y, ground - 0.35)
			var under := smoothstep(-0.30, -0.62, sin(a))
			row.append([at, DragonKit.SIDE.lerp(DragonKit.BACK, smoothstep(-0.2, 0.75, sin(a))).lerp(DragonKit.BELLY, under), Vector2(44.0 * k / AROUND, walked * 2.3), _along(f)])
		rows.append(row)
		cores.append(_core(f))
	_sheet(rows, cores)
	_st.set_uv2(Vector2(0, 0))
	var end := _core(spine.size() - 1)
	var back := _ahead(spine.size() - 1)
	for s: float in [-1.0, 0.0, 1.0]:       # the fan her tail ends in
		DragonKit.blade(_st, end, (back + _across(spine.size() - 1) * s * 0.8).normalized(), Vector3.UP, 0.7, 2.2)


func _place(rings: Array, sides: int, grain := 0.30) -> void:
	var out := []
	var size := head.basis.get_scale().x
	for ring: Array in rings:
		out.append([head * (ring[0] as Vector3), ring[1] * size, ring[2] * size, ring[3], ring[4]])
	Loft.skin(_st, out, sides, true, grain)


func _head() -> void:
	const B := DragonKit.BACK
	const S := DragonKit.SIDE
	const C := DragonKit.BELLY
	_st.set_uv2(Vector2(1, 0))
	_place([[Vector3(0, 0.05, -2.3), 0.92, 0.88, B, S], [Vector3(0, 0.38, -1.2), 1.22, 1.12, B, S], [Vector3(0, 0.55, -0.35), 1.62, 1.30, B, S], [Vector3(0, 0.50, 0.35), 1.58, 1.24, B, S],
		[Vector3(0, 0.38, 1.05), 1.24, 1.02, B, S], [Vector3(0, 0.22, 1.85), 1.06, 0.74, B, S], [Vector3(0, 0.14, 2.75), 1.00, 0.60, B, S], [Vector3(0, 0.16, 3.60), 1.02, 0.60, B, S],
		[Vector3(0, 0.10, 4.08), 0.88, 0.50, B, S], [Vector3(0, 0.02, 4.34), 0.62, 0.34, B, S], [Vector3(0, -0.06, 4.46), 0.26, 0.14, S, S]], 28)
	_place([[Vector3(0, -0.45, -1.3), 0.95, 0.40, S, C], [Vector3(0, -0.66, -0.2), 1.34, 0.42, S, C], [Vector3(0, -0.66, 1.0), 1.10, 0.36, S, C], [Vector3(0, -0.60, 2.3), 0.88, 0.28, S, C],
		[Vector3(0, -0.52, 3.5), 0.80, 0.24, S, C], [Vector3(0, -0.46, 4.05), 0.42, 0.14, S, C]], 22)
	for s: float in [-1.0, 1.0]:
		_place([[Vector3(s * 0.80, 1.10, 1.85), 0.08, 0.06, B, B], [Vector3(s * 1.02, 1.42, 1.25), 0.22, 0.13, B, B], [Vector3(s * 1.24, 1.46, 0.55), 0.24, 0.14, B, B], [Vector3(s * 1.36, 1.18, -0.20), 0.09, 0.07, B, B]], 12)   # brow
		_place([[Vector3(s * 0.80, 0.12, 2.35), 0.10, 0.08, S, S], [Vector3(s * 1.10, 0.20, 1.35), 0.26, 0.18, S, S], [Vector3(s * 1.40, 0.12, 0.35), 0.34, 0.26, S, S], [Vector3(s * 1.44, 0.05, -0.55), 0.14, 0.12, S, S]], 12)   # cheekbone
		_place([[Vector3(s * 0.42, 0.52, 3.10), 0.10, 0.06, B, B], [Vector3(s * 0.44, 0.62, 3.62), 0.27, 0.17, B, B], [Vector3(s * 0.42, 0.50, 4.02), 0.20, 0.13, B, B], [Vector3(s * 0.34, 0.30, 4.28), 0.05, 0.04, S, S]], 12)   # nostril
		var horn := []
		var size := head.basis.get_scale().x
		var at := Vector3(s * 0.74, 1.10, -0.35)
		horn.append(head * at)
		at = Vector3(s * 0.8, 1.3, -0.6)
		for k in 7:
			horn.append(head * at)
			at += Vector3(s * 0.25, 0.45 - k * 0.12, -0.75)
		DragonKit.horn(_st, horn, [0.46, 0.43, 0.38, 0.32, 0.26, 0.19, 0.12, 0.015].map(func(r: float) -> float: return r * size), DragonKit.TIP, DragonKit.HORN, 14)
		var arm := []          # the ribs of the frill behind her jaw, and the skin between them
		for k in 4:
			var root := Vector3(s * (1.28 - 0.10 * k), 0.95 - k * 0.48, -0.75)
			var tip := Vector3(s * (2.55 - 0.18 * k), 1.75 - k * 0.92, -2.35 + absf(k - 1.2) * 0.35)
			var mid := root.lerp(tip, 0.55) + Vector3(s * 0.22, 0.10, 0.10)
			arm.append([root, mid, tip])
			_place([[root, 0.13, 0.13, S, S], [mid, 0.075, 0.075, DragonKit.CREST, DragonKit.CREST], [tip, 0.012, 0.012, DragonKit.CREST, DragonKit.CREST]], 8)
		for k in 3:
			var rows := []
			for j in 6:
				var v := j / 5.0
				var row := []
				for i in 6:
					var u := i / 5.0
					var end := v * (1.0 - 0.26 * sin(u * PI))
					var p := _bend(arm[k], end).lerp(_bend(arm[k + 1], end), u)
					row.append([head * p, DragonKit.WING.lerp(DragonKit.HEM, 0.35 + 0.65 * v), Vector2(k + u, v), 0.0])
				rows.append(row)
			_sheet(rows)
		_st.set_uv2(Vector2(1, 0))
		DragonKit.horn(_st, [Vector3(s * 0.62, -0.62, 2.9), Vector3(s * 1.12, -0.88, 2.5), Vector3(s * 1.55, -0.80, 1.7), Vector3(s * 1.95, -0.42, 1.0)].map(func(p: Vector3) -> Vector3: return head * p), [0.07 * size, 0.055 * size, 0.035 * size, 0.008 * size], DragonKit.CREST, DragonKit.CREST)
		DragonKit.horn(_st, [Vector3(s * 0.30, -0.72, 3.4), Vector3(s * 0.34, -1.02, 3.2), Vector3(s * 0.36, -1.20, 2.85)].map(func(p: Vector3) -> Vector3: return head * p), [0.10 * size, 0.06 * size, 0.01 * size], DragonKit.HORN, DragonKit.TIP)


func _bend(line: Array, t: float) -> Vector3:
	return (line[0] as Vector3).lerp(line[1], t).lerp((line[1] as Vector3).lerp(line[2], t), t)


func _crest() -> void:
	var f := 0.4
	while f < spine.size() - 1.2:
		var r := _girth(f)
		var tall := 0.62 + r * 0.36
		_st.set_uv2(Vector2(1.0 - _along(f), 0))
		DragonKit.blade(_st, _core(f) + Vector3(0, r * 0.95, 0), _ahead(f), Vector3.UP, tall, tall * 1.05)
		f += tall * 0.72


## A wing folded along her side: upper arm back, forearm forward, and four long fingers lying toward her tail
## with the sail in soft folds between them.
func _wing(s: float) -> void:
	var tips := [[23.6, 1.12, 0.12], [24.6, 0.72, 0.42], [23.0, 0.38, 0.50], [20.6, 0.06, 0.46], [17.2, -0.24, 0.36]]   # how far back, how high, how far off
	var wrist := [7.4, 0.70, 1.15]
	var along := func(line: Array, t: float, dip: float) -> Array:
		var f := lerpf(wrist[0], line[0], t)
		return [_on(f, lerpf(wrist[1], line[1], pow(t, 0.62)), s, lerpf(wrist[2], line[2], pow(t, 0.7)) + 0.32 * sin(t * PI) - dip), f]
	for n in tips.size() - 1:
		var rows := []
		for j in 19:
			var t := j / 18.0
			var row := []
			for i in 7:
				var u := i / 6.0
				var line := [lerpf(tips[n][0], tips[n + 1][0], u), lerpf(tips[n][1], tips[n + 1][1], u), lerpf(tips[n][2], tips[n + 1][2], u)]
				var p: Array = along.call(line, t * (1.0 - 0.13 * sin(u * PI)), 0.30 * sin(u * PI) * smoothstep(0.0, 0.3, t))
				row.append([p[0], DragonKit.WING.lerp(DragonKit.HEM, smoothstep(0.5, 1.0, t) * 0.7), Vector2(n + u, t), _along(p[1])])
			rows.append(row)
		_sheet(rows)
	for n in range(1, tips.size()):
		var rings := []
		for j in 9:
			var t := j / 8.0
			var p: Array = along.call(tips[n], t, -0.05)
			rings.append([p[0], lerpf(0.20, 0.035, t), lerpf(0.20, 0.035, t), DragonKit.BACK, DragonKit.SIDE])
		_st.set_uv2(Vector2(1.0 - _along(12.0), 0))
		Loft.skin(_st, rings, 9, true, 0.26)
	_st.set_uv2(Vector2(1.0 - _along(8.0), 0))
	var hand: Vector3 = along.call(tips[1], 0.0, 0.0)[0]
	var elbow := _on(12.6, 1.08, s, 1.25)
	Loft.skin(_st, [[_on(6.2, 1.0, s, -0.6), 0.75, 0.75, DragonKit.BACK, DragonKit.SIDE], [_on(8.6, 1.10, s, 0.45), 0.56, 0.56, DragonKit.BACK, DragonKit.SIDE], [elbow, 0.36, 0.36, DragonKit.BACK, DragonKit.SIDE]], 14, true, 0.30)
	Loft.skin(_st, [[elbow, 0.37, 0.37, DragonKit.BACK, DragonKit.SIDE], [elbow.lerp(hand, 0.45) + Vector3(0, 0.45, 0), 0.34, 0.34, DragonKit.BACK, DragonKit.SIDE], [hand, 0.27, 0.27, DragonKit.BACK, DragonKit.SIDE]], 14, true, 0.30)
	var fore := -_ahead(7.4)
	DragonKit.horn(_st, [hand, hand + fore * 0.6 + Vector3(0, 0.35, 0), hand + fore * 1.25 + Vector3(0, 0.25, 0)], [0.20, 0.13, 0.015], DragonKit.HORN, DragonKit.TIP)


func _legs(s: float) -> void:
	const B := DragonKit.BACK
	const S := DragonKit.SIDE
	for hind: bool in [false, true]:
		var f := 20.0 if hind else 5.0
		var r := _girth(f)
		var out := _across(f) * s
		var fore := -_ahead(f).slide(Vector3.UP).normalized()
		var foot := Vector3(_core(f).x, ground, _core(f).z)
		var at := func(o: float, up: float, z: float) -> Vector3: return foot + out * o + Vector3.UP * up + fore * z
		_st.set_uv2(Vector2(1.0 - _along(f), 0))
		var x: float
		var z: float
		if hind:
			Loft.skin(_st, [[at.call(r * 0.70, r * 0.70, -1.7), 0.7, 0.8, B, S], [at.call(r * 0.88, r * 0.62, -0.4), 1.35, 1.55, B, S], [at.call(r * 1.04, r * 0.42 + 0.3, 1.2), 1.05, 1.20, B, S], [at.call(r * 1.16, 1.0, 2.3), 0.62, 0.70, B, S], [at.call(r * 1.18, 0.75, 2.8), 0.22, 0.26, B, S]], 20, true, 0.36)
			x = r * 1.18 + 0.35
			z = 3.2
			Loft.skin(_st, [[at.call(x - 0.2, 0.52, -0.5), 0.30, 0.30, B, S], [at.call(x - 0.1, 0.55, 0.9), 0.46, 0.42, B, S], [at.call(x, 0.46, 2.1), 0.60, 0.38, B, S], [at.call(x, 0.34, z), 0.62, 0.28, B, S], [at.call(x, 0.26, z + 0.4), 0.42, 0.18, S, S]], 16, true, 0.30)
		else:
			Loft.skin(_st, [[at.call(r * 0.62, r * 0.95, -0.5), 0.8, 0.9, B, S], [at.call(r * 0.92, r * 0.66, -0.7), 0.92, 1.00, B, S], [at.call(r * 1.08, 0.95, -0.9), 0.60, 0.62, B, S], [at.call(r * 1.14, 0.62, -0.7), 0.30, 0.32, B, S]], 18, true, 0.34)
			x = r * 1.14 + 0.35
			z = 1.9
			Loft.skin(_st, [[at.call(x - 0.35, 0.68, -1.0), 0.36, 0.36, B, S], [at.call(x - 0.15, 0.58, 0.2), 0.40, 0.38, B, S], [at.call(x, 0.42, 1.2), 0.48, 0.34, B, S], [at.call(x, 0.34, z), 0.56, 0.28, B, S], [at.call(x, 0.26, z + 0.4), 0.38, 0.18, S, S]], 16, true, 0.28)
		for k in 4:
			var o := x + (k - 1.5) * 0.36
			var far := z + 0.75 - absf(k - 1.4) * 0.16
			Loft.skin(_st, [[at.call(lerpf(o, x, 0.35), 0.34, z - 0.35), 0.17, 0.17, S, S], [at.call(o, 0.40, z + 0.25), 0.19, 0.20, S, S], [at.call(o, 0.24, far), 0.15, 0.15, S, S], [at.call(o, 0.20, far + 0.12), 0.06, 0.07, S, S]], 10, true, 0.18)
			DragonKit.horn(_st, [at.call(o, 0.27, far), at.call(o, 0.27, far + 0.32), at.call(o, 0.06, far + 0.62)], [0.10, 0.07, 0.008], DragonKit.HORN, DragonKit.TIP, 8)
