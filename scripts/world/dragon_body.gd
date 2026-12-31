class_name DragonBody
extends Node3D
## The old dragon's own body, grown back round her bones at the end of Chapter Seven: neck, flanks
## and tail along the spine, folded wings, paws and a crest. `fill` closes it from the tail to the
## nose, 0 nothing to 1 whole. One mesh, in the hide all the dragons share (DragonKit).

const AROUND := 48
## Mother-of-pearl, a mane like frost, and horns the colour of old candles.
const BACK := Color(0.945, 0.930, 0.965, 1.0)
const SIDE := Color(1.0, 0.985, 0.985, 1.0)
const BELLY := Color(1.0, 0.950, 0.875, 0.75)
const CREST := Color(0.850, 0.845, 0.940, 0.0)
const WING := Color(0.880, 0.870, 0.955, 0.5)
const HEM := Color(0.960, 0.880, 0.900, 0.5)
const HORN := Color(0.840, 0.755, 0.640, 0.25)
const TIP := Color(1.0, 0.950, 0.860, 0.25)
const ROOT := Color(0.835, 0.820, 0.905, 0.0)      # of a lock of her mane, and where it ends
const LOCK := Color(0.985, 0.975, 1.0, 0.0)
## Her skull and her jaw: [where, half its width, half its height].
const CROWN := [[Vector3(0, 0.05, -2.3), 0.92, 0.92], [Vector3(0, 0.42, -1.2), 1.18, 1.14], [Vector3(0, 0.62, -0.35), 1.42, 1.22], [Vector3(0, 0.60, 0.35), 1.38, 1.16],
	[Vector3(0, 0.44, 1.05), 1.12, 1.00], [Vector3(0, 0.24, 1.85), 0.86, 0.80], [Vector3(0, 0.10, 2.75), 0.68, 0.60], [Vector3(0, 0.02, 3.50), 0.60, 0.52],
	[Vector3(0, -0.05, 4.00), 0.52, 0.43], [Vector3(0, -0.12, 4.30), 0.37, 0.29], [Vector3(0, -0.17, 4.44), 0.16, 0.11]]
const JAW := [[Vector3(0, -0.42, -1.3), 0.92, 0.42], [Vector3(0, -0.62, -0.2), 1.22, 0.44], [Vector3(0, -0.64, 1.0), 0.94, 0.38], [Vector3(0, -0.60, 2.3), 0.66, 0.30],
	[Vector3(0, -0.56, 3.4), 0.58, 0.25], [Vector3(0, -0.52, 3.95), 0.32, 0.15]]
const FINE := 3               # rings to every joint of the spine

var spine: Array[Vector3] = []
var ground := 0.0
var head := Transform3D()
var fill := 0.0: set = _set_fill
var _body: MeshInstance3D
var _skin: ShaderMaterial
var _whole := pearl()
var _details: Node3D
var _bodies: Array[StaticBody3D] = []
var _st: SurfaceTool


static func pearl(growing := false) -> ShaderMaterial:
	var mat := DragonKit.hide(growing)
	mat.set_shader_parameter("soft", 0.80)
	return mat


func _ready() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_uv(Vector2.ZERO)
	_st.set_uv2(Vector2.ZERO)
	_trunk()
	_head()
	_legs(1.0 if _across(4.5).x < 0.0 else -1.0)      # the one by the ledge
	_crest()
	_ridge()
	_st.index()
	_body = MeshInstance3D.new()
	_body.mesh = Palette.with_lods(_st.commit())
	_st = null
	_skin = pearl(true)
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
		nostril.position = Vector3(s * 0.31, 0.32, 4.01)
		nostril.rotation = Vector3(0.7, s * 0.5, s * 0.5)
		nostril.scale = Vector3(0.11, 0.09, 0.22)
		_details.add_child(nostril)
	var balls := []
	for i in range(1, 30, 2):
		balls.append([_core(i), _girth(i)])
	for b: Array in [[Vector3(0, 0.35, -0.3), 1.35], [Vector3(0, 0.15, 1.1), 1.05], [Vector3(0, -0.05, 2.3), 0.80], [Vector3(0, -0.15, 3.3), 0.66], [Vector3(0, -0.20, 3.95), 0.50]]:
		balls.append([head * (b[0] as Vector3), b[1] * _size()])
	for i in balls.size():
		var b: Array = balls[i]
		var solid := StaticBody3D.new()
		solid.collision_mask = 0
		solid.set_meta("piece_key", "town")
		var shape := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = b[1]
		shape.shape = ball
		solid.position = b[0]
		solid.add_child(shape)
		add_child(solid)
		if i < balls.size() - 5:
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


func _size() -> float:
	return head.basis.get_scale().x


func _along(f: float) -> float:
	return f / (spine.size() - 1.0)


func _bone(f: float) -> Vector3:
	var last := spine.size() - 1
	var i := clampi(int(f), 0, last - 1)
	return spine[i].cubic_interpolate(spine[i + 1], spine[maxi(i - 1, 0)], spine[mini(i + 2, last)], f - i)


## Half her width at a place along the spine.
func _girth(f: float) -> float:
	return _size() * lerpf(1.12, 1.22, smoothstep(0.0, 10.0, f))


func _core(f: float) -> Vector3:
	var r := _girth(f)
	return _bone(f) - Vector3(0, r * 0.18 * smoothstep(0.0, 6.0, f) * (1.0 - smoothstep(16.0, 24.0, f)), 0)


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
		var up := _across(f).cross(_ahead(f)).normalized()
		for k in AROUND + 1:
			var a := TAU * k / AROUND - PI / 2.0
			var at := _core(f) + _across(f) * cos(a) * r * 1.06 + up * sin(a) * r
			var under := smoothstep(-0.30, -0.62, sin(a))
			row.append([at, SIDE.lerp(BACK, smoothstep(-0.2, 0.75, sin(a))).lerp(BELLY, under), Vector2(56.0 * k / AROUND, walked * 0.75), _along(f)])
		rows.append(row)
		cores.append(_core(f))
	_sheet(rows, cores)


func _place(rings: Array, sides: int, grain := 0.30) -> void:
	var out := []
	var size := head.basis.get_scale().x
	for ring: Array in rings:
		out.append([head * (ring[0] as Vector3), ring[1] * size, ring[2] * size, ring[3], ring[4]])
	Loft.skin(_st, out, sides, true, grain * size / 2.6, 6)


## A lock of her mane: from `root` it goes `way`, and falls by `drop` before it ends. In the space of her head.
func _lock(root: Vector3, way: Vector3, long: float, wide: float, drop: float, flick := 0.0) -> void:
	var rings := []
	var size := head.basis.get_scale().x
	var side := way.cross(Vector3.UP).normalized()
	for i in 7:
		var t := i / 6.0
		var p := root + way * long * 1.35 * (t - 0.12 * t * t) + Vector3.DOWN * (drop * 1.5) * long * t * t + side * (flick * 2.2) * long * sin(t * PI * 1.4) + Vector3.UP * 0.62 * drop * long * pow(t, 4.0)
		var w := wide * 1.45 * (0.50 + 0.65 * sin(minf(t * 1.9, 1.0) * PI * 0.5)) * pow(1.0 - t, 0.55) + 0.006
		var c := ROOT.lerp(LOCK, smoothstep(0.0, 0.7, t))
		rings.append([head * p, w * size, w * 0.26 * size, c.lightened(0.05), c.darkened(0.10)])
	Loft.skin(_st, rings, 6, true, 0.10 * size / 2.2, 2)


func _head() -> void:
	const B := BACK
	const S := SIDE
	const C := BELLY
	var size := head.basis.get_scale().x
	var rng := RandomNumberGenerator.new()
	rng.seed = 300
	_st.set_uv2(Vector2(1, 0))
	_place(CROWN.map(func(r: Array) -> Array: return [r[0], r[1], r[2], S if r[0].z > 4.2 else B, S]), 64, 0.22)
	_place(JAW.map(func(r: Array) -> Array: return [r[0], r[1], r[2], S, C]), 48, 0.22)
	for s: float in [-1.0, 1.0]:
		_place([[Vector3(s * 0.40, 0.66, 2.45), 0.02, 0.02, S, B], [Vector3(s * 0.48, 0.90, 2.05), 0.09, 0.06, S, B], [Vector3(s * 0.72, 1.22, 1.45), 0.20, 0.13, S, B], [Vector3(s * 1.00, 1.27, 0.80), 0.24, 0.15, S, B], [Vector3(s * 1.22, 1.02, 0.05), 0.12, 0.10, S, B], [Vector3(s * 1.22, 0.80, -0.35), 0.02, 0.02, S, B]], 14, 0.2)   # brow
		_place([[Vector3(s * 0.62, 0.02, 2.55), 0.10, 0.08, S, S], [Vector3(s * 0.94, 0.10, 1.45), 0.27, 0.20, S, S], [Vector3(s * 1.20, 0.06, 0.40), 0.36, 0.32, S, S], [Vector3(s * 1.24, 0.0, -0.55), 0.16, 0.14, S, S]], 14, 0.2)   # cheekbone
		_place([[Vector3(s * 0.26, 0.48, 3.05), 0.08, 0.05, B, B], [Vector3(s * 0.30, 0.42, 3.58), 0.18, 0.11, B, B], [Vector3(s * 0.30, 0.28, 3.96), 0.15, 0.10, B, S], [Vector3(s * 0.24, 0.10, 4.18), 0.04, 0.03, S, S]], 12, 0.2)   # nostril
		var lip := []                 # where her mouth closes, turned up a little at the end of it
		for k in 9:
			var t := k / 8.0
			lip.append([Vector3(s * lerpf(0.30, 1.02, pow(t, 0.8)), -0.42 + 0.24 * smoothstep(0.55, 1.0, t), lerpf(4.0, 0.75, t)), 0.030, 0.022, Color(0.52, 0.46, 0.58, 0.0), Color(0.52, 0.46, 0.58, 0.0)])
		_place(lip, 8, 0.2)
		var horn := []                # up, back, and up again at the very end
		var thick := []
		var line := Curve3D.new()
		for p: Array in [[Vector3(0.62, 1.30, -0.30), Vector3(0.10, 0.65, -0.35)], [Vector3(1.06, 2.75, -1.75), Vector3(0.14, 0.62, -0.85)], [Vector3(1.32, 3.70, -3.80), Vector3(-0.02, 0.50, -0.80)], [Vector3(1.10, 5.10, -5.00), Vector3(-0.10, 0.6, -0.25)]]:
			var v: Vector3 = p[1]
			line.add_point(p[0], -v, v)
		var far := line.get_baked_length()
		for k in 46:
			var t := k / 45.0
			var p := line.sample_baked(far * t, true)
			horn.append(head * Vector3(p.x * s, p.y, p.z))
			thick.append(size * (0.40 * pow(1.0 - t, 0.72) + 0.012) * (1.0 + (0.10 * (1.0 - t) if k % 3 == 0 else 0.0)))
		DragonKit.horn(_st, horn, thick, HORN, TIP, 14)
		var ear := func(u: float, v: float) -> Vector3:       # a deer's, a little open to the front
			var wide := 0.46 * sin(PI * pow(v, 0.72)) * (1.0 - 0.25 * v) + 0.05 * (1.0 - v)
			var a := (u - 0.5) * 2.3
			return head * (Vector3(s * 1.22, 0.92, -0.62) + Vector3(s * 0.80, 0.30, -0.62).normalized() * 1.75 * v + Vector3(s * -0.10, 0.80, 0.42).normalized() * sin(a) * wide + Vector3(s * 0.35, -0.10, 0.85).normalized() * (cos(a) - 1.0) * -wide * 0.55 + Vector3(0, -0.16 * v * v, 0))
		DragonKit.skin_between(_st, ear, 0, 12, Color(0.93, 0.80, 0.84, 0.0), Color(0.97, 0.95, 0.99, 0.0))
		_st.set_uv2(Vector2(1, 0))
		DragonKit.horn(_st, [Vector3(s * 0.52, -0.22, 3.75), Vector3(s * 1.15, -0.45, 3.70), Vector3(s * 1.85, -0.25, 3.00), Vector3(s * 2.30, 0.20, 1.90), Vector3(s * 2.75, 0.30, 0.60), Vector3(s * 3.20, 0.05, -0.80)].map(func(p: Vector3) -> Vector3: return head * p), [0.060 * size, 0.052 * size, 0.042 * size, 0.030 * size, 0.020 * size, 0.005 * size], LOCK, LOCK)
		for row in 3:                 # from her cheeks, over the ears and down behind the jaw
			for k in 7:
				var a := lerpf(-1.25, 1.05, (k + 0.5 * (row % 2)) / 6.5)
				var root := Vector3(s * cos(a) * (1.16 - 0.05 * row), 0.30 + sin(a) * 1.02, -0.45 - row * 0.52)
				var way := Vector3(s * (0.62 * cos(a) + 0.12), 0.34 * sin(a) + 0.05, -0.92 + 0.10 * row).normalized()
				_lock(root, way, rng.randf_range(1.35, 2.0) * (1.0 - 0.22 * absf(a) * (1.0 if a < 0.0 else 0.3)), rng.randf_range(0.17, 0.25), rng.randf_range(0.14, 0.32), rng.randf_range(-0.07, 0.07))
		for k in 5:                   # short ones along the brow and the jaw
			_lock(Vector3(s * (1.02 + 0.05 * k), 1.30 - 0.02 * k, 0.55 - k * 0.24), Vector3(s * 0.52, 0.42, -0.75).normalized(), 0.52 + 0.10 * k, 0.12, 0.2)
			_lock(Vector3(s * (0.66 + 0.11 * k), -0.72 + 0.02 * k, 1.9 - k * 0.52), Vector3(s * 0.45, -0.42, -0.80).normalized(), 0.50 + 0.12 * k, 0.12, 0.10)
	for k in 9:                       # between her horns, forward and back
		var x := (k - 4) * 0.13
		_lock(Vector3(x, 1.66 - absf(x) * 0.25, 0.10 - absf(x) * 0.4), Vector3(x * 0.9, 0.62, -0.70).normalized(), rng.randf_range(1.3, 1.9), 0.20, 0.55, x * 0.1)
	for k in 9:                       # a beard
		var a := (k - 4) / 4.0
		_lock(Vector3(a * 0.30, -0.74, 3.35 - absf(a) * 0.5 - (k % 2) * 0.35), Vector3(a * 0.30, -0.72, -0.55).normalized(), 0.95 - 0.35 * absf(a), 0.13, 0.05, a * 0.06)
	_mane(rng)


## Down the back of her neck, until it is the ridge of her back.
func _mane(rng: RandomNumberGenerator) -> void:
	var back := head.affine_inverse()
	var size := head.basis.get_scale().x
	var f := 0.0
	while f < 13.0:
		var r := _girth(f)
		var going := 1.0 - smoothstep(7.0, 13.0, f)
		_st.set_uv2(Vector2(1.0 - _along(f), 0))
		for k in 13:
			var a := (k - 6) / 6.0 * 1.25 + rng.randf_range(-0.08, 0.08)
			if absf(a) > 0.35 + going * 1.1:
				continue
			var out := (_across(f) * sin(a) + Vector3.UP * cos(a)).normalized()
			var root := _core(f) + _across(f) * sin(a) * r * 1.0 + Vector3.UP * cos(a) * r * 0.94
			var way := (_ahead(f) * 0.95 + out * (0.50 + 0.25 * cos(a))).normalized()
			_lock(back * root, (back.basis * way).normalized(), rng.randf_range(0.75, 1.15) * (0.6 + 0.4 * going), rng.randf_range(0.13, 0.20), rng.randf_range(0.18, 0.40), rng.randf_range(-0.08, 0.08))
		f += 0.42
	_st.set_uv2(Vector2(1, 0))


func _crest() -> void:
	var f := 11.0
	while f < 32.0:
		var r := _girth(f)
		var tall := 0.62 + r * 0.36
		_st.set_uv2(Vector2(1.0 - _along(f), 0))
		DragonKit.blade(_st, _core(f) + _across(f).cross(_ahead(f)).normalized() * r * 0.95, _ahead(f), _across(f).cross(_ahead(f)).normalized(), tall, tall * 1.05, CREST)
		f += 0.8


## The rest of her is in the sea behind the mountain, and comes up out of it twice more, and then the end of her tail.
func _ridge() -> void:
	const B := BACK
	const S := SIDE
	_st.set_uv2(Vector2(0.0, 0))
	for arch: Array in [[Vector3(180, 0, -560), Vector3(330, 0, -520), 74.0, 1.12], [Vector3(395, 0, -470), Vector3(490, 0, -380), 50.0, 0.82]]:
		var a: Vector3 = arch[0]
		var b: Vector3 = arch[1]
		var wide: float = _size() * float(arch[3])
		var rings := []
		for k in 11:
			var t := k / 10.0
			var at := a.lerp(b, 0.5 - 0.5 * cos(PI * t)) + Vector3.UP * (float(arch[2]) * sin(PI * t) - 34.0)
			rings.append([at, wide, wide, B, S])
		Loft.skin(_st, rings, 40, true, 0.9, 6)
		for k in range(2, 17):
			var t := k / 18.0
			var out := ((b - a).normalized() * -cos(PI * t) * 0.6 + Vector3.UP * sin(PI * t)).normalized()
			var at := a.lerp(b, 0.5 - 0.5 * cos(PI * t)) + Vector3.UP * (float(arch[2]) * sin(PI * t) - 34.0) + out * wide * 0.9
			_fin(at, (b - a).normalized(), wide * 0.75)
	var tail := []
	for k in 8:
		var t := k / 7.0
		tail.append([Vector3(530, -20, -300) + Vector3(20.0 * t, 90.0 * t, 34.0 * t * t), _size() * 0.52 * (1.0 - t) + 0.4, _size() * 0.52 * (1.0 - t) + 0.4, B, S])
	Loft.skin(_st, tail, 28, true, 0.9, 6)
	for k in 5:
		_fin(Vector3(546 + k, 50 + k * 6.0, -280 + k * 5.0), Vector3(0.7 - k * 0.3, 0.5, 0.6).normalized(), 20.0)


## A fin as thick as a house wall at the foot.
func _fin(at: Vector3, back: Vector3, tall: float) -> void:
	var rings := []
	for i in 7:
		var t := i / 6.0
		var c := BACK.lerp(LOCK, t)
		c.a = 0.0
		rings.append([at + Vector3.UP * tall * sin(t * PI * 0.5) + back * tall * 0.62 * t * t, tall * 0.055 * (1.0 - t) + 0.02, tall * 0.44 * pow(1.0 - t, 0.75) + 0.02, c, c])
	Loft.skin(_st, rings, 12, true, 0.5, 3)


## One paw, laid along the ledge.
func _legs(s: float) -> void:
	const B := BACK
	const S := SIDE
	var f := 4.5
	var r := _girth(f)
	var big := _size() * 0.19
	var out := _across(f) * s
	var fore := -_ahead(f).slide(Vector3.UP).normalized()
	var foot := Vector3(_core(f).x, ground, _core(f).z) + out * r * 0.80
	var at := func(o: float, up: float, z: float) -> Vector3: return foot + (out * o + Vector3.UP * up + fore * z) * big
	var grain := 0.34 * big
	_st.set_uv2(Vector2(1.0 - _along(f), 0))
	Loft.skin(_st, [[at.call(-1.6, 2.6, -2.6), 1.0 * big, 1.1 * big, B, S], [at.call(-0.7, 1.7, -2.5), 1.05 * big, 1.15 * big, B, S], [at.call(-0.1, 0.9, -1.6), 0.80 * big, 0.80 * big, B, S], [at.call(0.1, 0.55, -0.4), 0.58 * big, 0.52 * big, B, S],
		[at.call(0.1, 0.42, 0.7), 0.62 * big, 0.42 * big, B, S], [at.call(0.1, 0.32, 1.4), 0.70 * big, 0.32 * big, B, S], [at.call(0.1, 0.26, 1.8), 0.45 * big, 0.20 * big, S, S]], 28, true, grain)
	for k in 4:
		var o := 0.1 + (k - 1.5) * 0.38
		var far := 2.25 - absf(k - 1.4) * 0.16
		Loft.skin(_st, [[at.call(lerpf(o, 0.1, 0.35), 0.34, 1.1), 0.18 * big, 0.18 * big, S, S], [at.call(o, 0.38, 1.65), 0.20 * big, 0.21 * big, S, S], [at.call(o, 0.22, far), 0.16 * big, 0.16 * big, S, S], [at.call(o, 0.18, far + 0.12), 0.06 * big, 0.07 * big, S, S]], 14, true, grain * 0.6)
		DragonKit.horn(_st, [at.call(o, 0.27, far), at.call(o, 0.27, far + 0.32), at.call(o, 0.04, far + 0.62)], [0.10 * big, 0.07 * big, 0.008 * big], HORN, TIP, 10)
