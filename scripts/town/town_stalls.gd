class_name TownStalls
extends RefCounted
## What stands on the plaza and by the cafe: market stalls with wares of their own under a cloth roof, tables under
## parasols, flower beds and the board with the requests. Where they stand, and how much room they take, is up to
## town_view.gd.

const OAK := [Color("86603f"), Color("7a5638"), Color("916a49")]
const PALE := [Color("b98f66"), Color("ae845c"), Color("c39a72")]
const CREAM := Color("efe6d2")
const DYES := [Color("c9718c"), Color("6f9fb8"), Color("d3a04f"), Color("86a86a")]
const IRON := Color("3a3740")


static func _turned(line: Array, dye: Color, kind: int, sides := 16, flutes := 0, deep := 0.0) -> ArrayMesh:
	return TownStone.turned(line, dye, sides, flutes, deep, kind)


static func _at(parts: Array, mesh: Mesh, at: Vector3, turn := Basis()) -> void:
	parts.append([mesh, Transform3D(turn, at)])


static func _round(r: float, dye: Color, kind := 5, squash := 1.0, sides := 14, flutes := 0, deep := 0.0) -> ArrayMesh:
	var line := []
	for k in 9:
		var a := PI * k / 8.0
		line.append([sin(a) * r, (1.0 - cos(a)) * r * squash])
	return _turned(line, dye, kind, sides, flutes, deep)


## Cloth on frames: `at` gives where its (0..1, 0..1) is, `dye` its colour at a stripe. Seen from both sides.
static func _cloth(root: Node3D, at: Callable, across: int, down: int, dye: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in across:
		for j in down:
			var p := []
			var n := []
			var uv := []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var u := q.x / across
				var v := q.y / down
				var here: Vector3 = at.call(u, v)
				var e := 0.01
				var a: Vector3 = at.call(u + e, v) - at.call(u - e, v)
				var b: Vector3 = at.call(u, v + e) - at.call(u, v - e)
				p.append(here)
				n.append(a.cross(b).normalized())
				uv.append(Vector2(u, v) * 1.3)
			var c := Palette._tone(dye.call((i + 0.5) / across, (j + 0.5) / down), 4)
			Palette._facet(st, p, n, uv, c)
			var under := n.map(func(x: Vector3) -> Vector3: return -x)
			Palette._facet(st, [p[0] + under[0] * 0.006, p[1] + under[1] * 0.006, p[2] + under[2] * 0.006, p[3] + under[3] * 0.006], under, uv, Palette._tone(Color(c, 1.0).darkened(0.10), 4))
	TownStone._done(root, st)


static func stall(root: Node3D, kind: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + kind
	var dye: Color = DYES[kind % DYES.size()]
	var parts := []
	for x: float in [-1.0, 1.0]:                                  # its frame
		CottageKit._put(parts, Vector3(0.10, 2.46, 0.10), OAK[0], Vector3(x, 1.23, -0.42))
		CottageKit._put(parts, Vector3(0.10, 2.82, 0.10), OAK[1], Vector3(x, 1.41, 0.42))
		CottageKit._put(parts, Vector3(0.07, 0.09, 0.84), OAK[2], Vector3(x, 0.14, 0.0))
		CottageKit._beam(parts, Vector3(x, 2.02, 0.42), Vector3(x, 2.48, -0.36), 0.05, 0.05, OAK[2])
		CottageKit._tie(parts, Vector3(x, 2.46, -0.62), Vector3(x, 2.88, 0.62), 0.06, 0.07)
		CottageKit._beam(parts, Vector3(x, 2.05, -0.42), Vector3(x * 0.62, 2.42, -0.42), 0.055, 0.055, OAK[2])
	CottageKit._put(parts, Vector3(2.1, 0.08, 0.08), OAK[0], Vector3(0, 2.47, -0.42))
	CottageKit._put(parts, Vector3(2.1, 0.08, 0.08), OAK[1], Vector3(0, 2.77, 0.42))
	for k in 10:                                                  # boards down the front
		CottageKit._put(parts, Vector3(0.186, 0.70 + rng.randf_range(-0.01, 0.01), 0.035), PALE[rng.randi() % 3].darkened(rng.randf() * 0.1), Vector3(-0.85 + k * 0.189, 0.48, -0.385), Basis(Vector3.BACK, rng.randf_range(-0.008, 0.008)))
	for y: float in [0.20, 0.78]:
		CottageKit._put(parts, Vector3(1.9, 0.08, 0.05), OAK[0], Vector3(0, y, -0.42))
	CottageKit._put(parts, Vector3(1.88, 0.74, 0.60), OAK[1].darkened(0.35), Vector3(0, 0.46, 0.02))
	for k in 4:                                                   # and the counter
		CottageKit._put(parts, Vector3(2.24 + 0.02 * (k % 2), 0.055, 0.232), PALE[k % 3], Vector3(0.01 * (k % 2), 0.905, -0.40 + k * 0.236))
	CottageKit._put(parts, Vector3(1.94, 0.04, 0.26), PALE[1], Vector3(0, 1.56, 0.36))
	for x: float in [-0.7, 0.7]:
		CottageKit._beam(parts, Vector3(x, 1.36, 0.46), Vector3(x, 1.53, 0.28), 0.03, 0.04, OAK[2])
	CottageKit._put(parts, Vector3(2.0, 0.08, 0.05), OAK[0], Vector3(0, 1.53, 0.47))
	# The roof: it sinks a little between front and back, and its hem hangs in scallops.
	var stripes := 9
	var paint := func(u: float, _v: float) -> Color: return dye if int(u * stripes) % 2 == 0 else CREAM
	_cloth(root, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.32, lerpf(2.93, 2.49, v) - 0.085 * sin(v * PI) - 0.02 * sin(u * PI) * sin(v * PI), lerpf(0.66, -0.68, v)), 18, 8, paint)
	var hem := func(u: float) -> float: return 0.12 + 0.09 * sqrt(maxf(1.0 - pow(fposmod(u * stripes, 1.0) * 2.0 - 1.0, 2.0), 0.0))
	_cloth(root, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.32, 2.49 - v * hem.call(clampf(u, 0.0, 0.9999)), -0.68 - 0.03 * sin(v * 2.0) - 0.008 * sin(u * 60.0) * v), 54, 3, paint)
	for s: float in [-1.0, 1.0]:
		_cloth(root, func(u: float, v: float) -> Vector3:
			return Vector3(s * (1.16 + 0.02 * v), lerpf(2.93, 2.49, u) - 0.085 * sin(u * PI) - v * (0.07 + 0.07 * absf(sin(u * PI * 5.0))), lerpf(0.66, -0.68, u) * s) if s > 0.0 else Vector3(s * (1.16 + 0.02 * v), lerpf(2.49, 2.93, u) - 0.085 * sin(u * PI) - v * (0.07 + 0.07 * absf(sin(u * PI * 5.0))), lerpf(-0.68, 0.66, u)), 20, 2, func(_u: float, _v: float) -> Color: return dye.darkened(0.08))
	CottageKit._join(root, parts)
	parts = []
	match kind % 4:
		0:
			_greens(parts, rng)
		1:
			_bottles(parts, rng)
		2:
			_bread(parts, rng)
		3:
			_yarn(root, parts, rng)
	# What it costs, in chalk.
	CottageKit._put(parts, Vector3(0.56, 0.36, 0.03), OAK[1], Vector3(0.52, 0.50, -0.462))
	CottageKit._put(parts, Vector3(0.49, 0.29, 0.03), Color("34393a"), Vector3(0.52, 0.50, -0.470))
	for k in 3:
		CottageKit._put(parts, Vector3(0.20 + 0.06 * (k % 2), 0.014, 0.004), Color("e9e6da"), Vector3(0.46 - 0.03 * k, 0.58 - k * 0.075, -0.487))
		CottageKit._put(parts, Vector3(0.06, 0.02, 0.004), Color("e2c06a"), Vector3(0.68, 0.58 - k * 0.075, -0.487))
	CottageKit._join(root, parts).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ShopInteriors.lantern(Vector3(0.74, 2.40, -0.48), 0.8))


## An open crate leaning towards who's looking: `at` the middle of its foot. Gives where its wares lie.
static func _crate(parts: Array, at: Vector3, wide: float, deep: float) -> Basis:
	var turn := Basis(Vector3.RIGHT, -0.26)
	var put := func(size: Vector3, p: Vector3, dye: Color) -> void: CottageKit._put(parts, size, dye, at + turn * p, turn)
	put.call(Vector3(wide, 0.02, deep), Vector3(0, 0.02, 0), OAK[1])
	for y: float in [0.055, 0.125]:
		for s: float in [-1.0, 1.0]:
			put.call(Vector3(wide, 0.055, 0.018), Vector3(0, y, s * deep / 2.0), PALE[int(y * 40.0) % 3])
			put.call(Vector3(0.018, 0.055, deep), Vector3(s * wide / 2.0, y, 0), PALE[(int(y * 40.0) + 1) % 3])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			put.call(Vector3(0.03, 0.15, 0.03), Vector3(x * (wide / 2.0 - 0.02), 0.08, z * (deep / 2.0 - 0.02)), OAK[0])
	CottageKit._put(parts, Vector3(wide * 0.9, 0.09, 0.03), OAK[2], at + Vector3(0, 0.045, deep * 0.42))
	return turn


static func _heap(parts: Array, rng: RandomNumberGenerator, at: Vector3, wide: float, deep: float, r: float, of: Callable) -> void:
	var turn := _crate(parts, at, wide, deep)
	var cols := maxi(1, int((wide - 0.04) / (r * 1.95)))
	var rows := maxi(1, int((deep - 0.04) / (r * 1.95)))
	for layer in 2:
		for i in cols - layer:
			for j in rows - layer:
				var p := Vector3((i - (cols - layer - 1) / 2.0) * r * 1.98, 0.045 + layer * r * 1.35, (j - (rows - layer - 1) / 2.0) * r * 1.98)
				of.call(at + turn * (p + Vector3(rng.randf_range(-0.006, 0.006), rng.randf() * 0.008, 0)), Basis(Vector3(rng.randf_range(-1, 1), 0.4, rng.randf_range(-1, 1)).normalized(), rng.randf_range(-0.6, 0.6)))


static func _greens(parts: Array, rng: RandomNumberGenerator) -> void:
	var apple := func(at: Vector3, turn: Basis) -> void:
		var dye: Color = [Color("b5483f"), Color("c25a43"), Color("a8b256"), Color("b03f45")][rng.randi() % 4]
		_at(parts, _turned([[0.0, 0.012], [0.03, 0.0], [0.055, 0.03], [0.058, 0.062], [0.045, 0.095], [0.022, 0.104], [0.0, 0.088]], dye, 5, 12), at, turn)
		_at(parts, Palette.cyl_shape(0.003, 0.004, 0.035, OAK[1], Vector3.ZERO), at + turn * Vector3(0, 0.108, 0), turn)
	_heap(parts, rng, Vector3(-0.68, 0.96, -0.10), 0.56, 0.44, 0.058, apple)
	var cabbage := func(at: Vector3, turn: Basis) -> void:
		var dye: Color = [Color("7f9e5c"), Color("8caa68")][rng.randi() % 2]
		_at(parts, _round(0.085, dye.lightened(0.12), 6, 0.92), at, turn)
		for k in 6:
			var a := TAU * k / 6.0 + rng.randf()
			_at(parts, _turned([[0.0, 0.0], [0.05, 0.008], [0.075, 0.03], [0.07, 0.034], [0.045, 0.018], [0.0, 0.010]], dye, 6, 9), at + turn * Vector3(sin(a) * 0.055, 0.03, cos(a) * 0.055), turn * Basis(Vector3(cos(a), 0, -sin(a)), 1.05))
	_heap(parts, rng, Vector3(0.0, 0.96, -0.10), 0.60, 0.44, 0.095, cabbage)
	var carrot := func(at: Vector3, _turn: Basis) -> void:
		var lie := Basis(Vector3.RIGHT, 1.45) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
		_at(parts, _turned([[0.0, -0.13], [0.010, -0.10], [0.020, 0.0], [0.028, 0.08], [0.018, 0.10], [0.0, 0.10]], Color("c97a3d").darkened(rng.randf() * 0.1), 5, 10), at + Vector3(0, 0.03, 0), lie)
		for k in 3:
			CottageKit._put(parts, Vector3(0.008, 0.10, 0.008), Color("6d8f50"), at + Vector3((k - 1) * 0.012, 0.045, 0.15), lie * Basis(Vector3.BACK, (k - 1) * 0.3))
	var bed := _crate(parts, Vector3(0.68, 0.96, -0.10), 0.52, 0.44)
	for k in 14:
		carrot.call(Vector3(0.68, 0.96, -0.12) + bed * Vector3(-0.20 + (k % 7) * 0.066, 0.05 + (k / 7) * 0.045, 0.0), Basis())
	for k in 3:                                                   # pumpkins on the shelf behind
		_at(parts, _round(0.105 + 0.015 * (k % 2), [Color("c9803f"), Color("b9b06a"), Color("bf6f3a")][k], 5, 0.72, 40, 9, 0.10), Vector3(-0.6 + k * 0.42, 1.58, 0.36))
		_at(parts, Palette.cyl_shape(0.010, 0.018, 0.06, Color("7a7a48"), Vector3.ZERO), Vector3(-0.6 + k * 0.42, 1.76, 0.36), Basis(Vector3.BACK, 0.25))
	_hanging(parts, rng, Color("e6dcc6"), 0.030)


static func _bottles(parts: Array, rng: RandomNumberGenerator) -> void:
	var glasses := [Color("7a68a8"), Color("b46a86"), Color("5f93a3"), Color("c2985a"), Color("7d9c6a")]
	var shapes := [[[0.0, 0.0], [0.045, 0.0], [0.050, 0.02], [0.050, 0.11], [0.020, 0.15], [0.017, 0.19], [0.022, 0.20], [0.0, 0.20]],
		[[0.0, 0.0], [0.035, 0.0], [0.066, 0.045], [0.060, 0.085], [0.020, 0.115], [0.016, 0.155], [0.022, 0.165], [0.0, 0.165]],
		[[0.0, 0.0], [0.030, 0.0], [0.034, 0.02], [0.026, 0.14], [0.014, 0.17], [0.013, 0.225], [0.018, 0.235], [0.0, 0.235]]]
	var bottle := func(at: Vector3, big: float) -> void:
		var one: Array = shapes[rng.randi() % 3]
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * big)
		_at(parts, _turned(one, glasses[rng.randi() % 5], 5, 14), at, turn)
		_at(parts, Palette.cyl_shape(0.013, 0.011, 0.035, PALE[0], Vector3.ZERO), at + Vector3(0, (float(one[-1][1]) + 0.012) * big, 0), turn)
		_at(parts, _turned([[0.0515 if one[1][0] > 0.04 else 0.0, 0.035], [0.0515 if one[1][0] > 0.04 else 0.0, 0.085]], CREAM, 4, 14), at, turn)
	for step in 3:                                                # on three steps
		CottageKit._put(parts, Vector3(1.24, 0.07, 0.15), OAK[step], Vector3(-0.36, 0.965 + step * 0.07, -0.20 + step * 0.15))
		for k in 8 - step:
			bottle.call(Vector3(-0.90 + k * 0.155 + step * 0.07, 1.0 + step * 0.07, -0.20 + step * 0.15), 1.0)
	for k in 9:
		bottle.call(Vector3(-0.82 + k * 0.205, 1.58, 0.36), 0.95)
	var brew := Vector3(0.62, 0.935, -0.06)                       # a small kettle on a stand, and mortar and pestle
	_at(parts, _turned([[0.0, 0.05], [0.10, 0.05], [0.155, 0.11], [0.16, 0.17], [0.125, 0.23], [0.145, 0.25], [0.128, 0.255], [0.10, 0.215], [0.0, 0.21]], Color("8a5f45"), 2, 24), brew)
	_at(parts, _turned([[0.105, 0.222], [0.0, 0.226]], Color("7f9fc0"), 5, 20), brew)
	for k in 3:
		CottageKit._put(parts, Vector3(0.02, 0.09, 0.02), IRON, brew + Vector3(sin(k * TAU / 3.0), 0, cos(k * TAU / 3.0)) * 0.10 + Vector3(0, 0.04, 0))
	_at(parts, _turned([[0.0, 0.0], [0.05, 0.0], [0.042, 0.02], [0.065, 0.09], [0.054, 0.09], [0.034, 0.035], [0.0, 0.03]], TownStone.CREAMS[1], 3, 16), Vector3(0.92, 0.935, -0.22))
	_at(parts, Palette.cyl_shape(0.010, 0.016, 0.13, TownStone.CREAMS[0], Vector3.ZERO), Vector3(0.94, 1.02, -0.22), Basis(Vector3.BACK, -0.5))
	_hanging(parts, rng, Color("8d9a68"), 0.022)


static func _bread(parts: Array, rng: RandomNumberGenerator) -> void:
	var crust := [Color("b5834f"), Color("a87443"), Color("c0925e")]
	var loaf := func(at: Vector3, long: float, wide: float, turn: Basis) -> void:
		var dye: Color = crust[rng.randi() % 3]
		_at(parts, _round(0.5, dye, 0, 1.0, 14), at, turn * Basis.from_scale(Vector3(long, wide * 0.72, wide)))
		for k in 3:                                               # where it was cut before the oven
			_at(parts, _round(0.5, Color("dcc096"), 0, 1.0, 8), at + turn * Vector3((k - 1) * long * 0.24, wide * 0.62, 0), turn * Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(wide * 0.12, wide * 0.12, wide * 0.62)))
	var bed := _crate(parts, Vector3(-0.62, 0.96, -0.08), 0.68, 0.46)
	for k in 7:
		loaf.call(Vector3(-0.62, 0.96, -0.08) + bed * Vector3(-0.25 + (k % 4) * 0.165 + (0.08 if k > 3 else 0.0), 0.04 + (0.075 if k > 3 else 0.0), 0.0), 0.34, 0.125, Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.1, 0.1)))
	for k in 3:
		loaf.call(Vector3(-0.72 + k * 0.40, 1.58, 0.36), 0.27, 0.20, Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)))
	var board := Vector3(0.06, 0.935, -0.12)                      # cheeses, one with a wedge out of it
	_at(parts, _turned([[0.0, 0.0], [0.20, 0.0], [0.205, 0.012], [0.20, 0.024], [0.0, 0.024]], PALE[0], 1, 26), board)
	for k in 13:
		var a := TAU * k / 16.0
		var b := TAU * (k + 1) / 16.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var o := Vector3(0, 0.025, 0)
		var p := Vector3(sin(a), 0, cos(a)) * 0.145 + o
		var q := Vector3(sin(b), 0, cos(b)) * 0.145 + o
		var up := Vector3(0, 0.095, 0)
		var out := (p + q - o * 2.0).normalized()
		var rind := Palette._tone(Color("c99a48"), 0)
		var paste := Palette._tone(Color("ead29a"), 0)
		Palette._facet(st, [p, q, q + up, p + up], [out, out, out, out], [Vector2.ZERO, Vector2(0.05, 0), Vector2(0.05, 0.1), Vector2(0, 0.1)], rind)
		Palette._facet(st, [o + up, p + up, q + up], [Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.05)], rind)
		for side: Vector3 in ([p] if k == 0 else [q] if k == 12 else []):
			var n: Vector3 = (side - o).cross(Vector3.UP).normalized() * (1.0 if k == 0 else -1.0)
			Palette._facet(st, [o, side, side + up, o + up], [-n, -n, -n, -n], [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], paste)
			Palette._facet(st, [o, side, side + up, o + up], [n, n, n, n], [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], paste)
		st.index()
		_at(parts, st.commit(), board)
	var tart := func(at: Vector3) -> void:
		_at(parts, _turned([[0.0, 0.0], [0.045, 0.0], [0.062, 0.028], [0.055, 0.030], [0.0, 0.024]], crust[2], 0, 18, 9, 0.06), at)
		_at(parts, _turned([[0.050, 0.025], [0.0, 0.031]], [Color("9c3f52"), Color("c98a3c"), Color("5f4a7c")][rng.randi() % 3], 5, 16), at)
	CottageKit._put(parts, Vector3(0.56, 0.02, 0.44), OAK[2], Vector3(0.66, 0.95, -0.12))
	for k in 12:
		tart.call(Vector3(0.45 + (k % 4) * 0.14, 0.96, -0.26 + (k / 4) * 0.14))
	for k in 3:                                                   # jars of honey
		_at(parts, _turned([[0.0, 0.0], [0.05, 0.0], [0.058, 0.02], [0.056, 0.11], [0.044, 0.125], [0.0, 0.125]], Color("c98f3a"), 5, 16), Vector3(0.52 + k * 0.15, 1.58, 0.36))
		_at(parts, _turned([[0.068, 0.108], [0.050, 0.138], [0.0, 0.142]], DYES[(k + 1) % 4], 4, 20, 8, 0.12), Vector3(0.52 + k * 0.15, 1.58, 0.36))
	_hanging(parts, rng, Color("c7a566"), 0.018)


static func _yarn(root: Node3D, parts: Array, rng: RandomNumberGenerator) -> void:
	var wools := [Color("b9657c"), Color("6f8fae"), Color("d2b266"), Color("7f9a6c"), Color("9a7fb0"), Color("d8cbb4")]
	for k in 5:                                                   # bolts of cloth, standing in a row on the counter
		var dye: Color = wools[k]
		var x := -0.86 + k * 0.17
		_at(parts, _turned([[0.0, 0.0], [0.062, 0.0], [0.070, 0.015], [0.070, 0.44], [0.062, 0.455], [0.012, 0.455], [0.012, 0.50], [0.0, 0.50]], dye, 4, 18, 6, 0.02), Vector3(x, 0.935, 0.08 + 0.03 * (k % 2)), Basis(Vector3.RIGHT, 0.05))
	for k in 3:                                                   # and folded ones
		for j in 4 - k % 2:
			CottageKit._put(parts, Vector3(0.30 + 0.01 * (j % 2), 0.045, 0.22), wools[(k * 2 + j) % 6], Vector3(0.14 + k * 0.34, 0.958 + j * 0.046, 0.10), Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)))
	var basket := Vector3(0.62, 0.935, -0.24)
	_at(parts, _turned([[0.0, 0.0], [0.13, 0.0], [0.17, 0.10], [0.185, 0.105], [0.18, 0.12], [0.155, 0.10], [0.115, 0.02], [0.0, 0.02]], PALE[1], 4, 30, 15, 0.03), basket)
	for k in 7:
		var a := TAU * k / 6.0
		_at(parts, _round(0.062, wools[(k * 5 + 1) % 6], 4, 1.0, 20, 5, 0.05), basket + Vector3(sin(a) * 0.09 * float(k < 6), 0.05 + 0.055 * float(k == 6), cos(a) * 0.09 * float(k < 6)), Basis(Vector3(1, 0.3, k).normalized(), k * 1.1))
	for k in 6:
		_at(parts, _round(0.075, wools[k], 4, 0.9, 20, 5, 0.05), Vector3(-0.78 + k * 0.30, 1.58, 0.36), Basis(Vector3.UP, k * 0.9))
	for k in 6:                                                   # ribbons from the front rail
		var dye: Color = wools[(k + 2) % 6]
		var x := -0.62 + k * 0.19
		_cloth(root, func(u: float, v: float) -> Vector3: return Vector3(x + (u - 0.5) * 0.055 + 0.012 * sin(v * 9.0 + k), 2.44 - v * (0.52 + 0.10 * (k % 3)), -0.47 + 0.02 * sin(v * 7.0 + k * 2.0)), 1, 10, func(_u: float, _v: float) -> Color: return dye)


## Bunches on strings from the rail at the front: herbs, onions or wheat.
static func _hanging(parts: Array, rng: RandomNumberGenerator, dye: Color, r: float) -> void:
	for k in 4:
		var x := -0.72 + k * 0.33
		_at(parts, Palette.cyl_shape(0.004, 0.004, 0.14, Color("b9a27c"), Vector3.ZERO), Vector3(x, 2.37, -0.42))
		for j in 7:
			var a := TAU * j / 5.0
			_at(parts, _turned([[0.0, -0.06], [r * 0.7, -0.045], [r, -0.015], [r * 0.7, 0.015], [r * 0.2, 0.05], [0.0, 0.07]], dye.darkened(rng.randf() * 0.15), 6 if dye.g > dye.r else 5, 9), Vector3(x + sin(a) * r * 0.9, 2.25 - j * 0.027, -0.42 + cos(a) * r * 0.9), Basis(Vector3(cos(a), 0, -sin(a)), 0.35))


## A round table on an iron foot, two chairs, and a parasol over them. `at` is the floor under its middle.
static func table(root: Node3D, luck: int) -> void:
	var dye: Color = DYES[luck % 4]
	var parts := []
	_at(parts, _turned([[0.0, 0.0], [0.56, 0.0], [0.585, 0.02], [0.575, 0.045], [0.0, 0.05]], PALE[0], 1, 32), Vector3(0, 0.74, 0))
	_at(parts, _turned([[0.555, 0.0], [0.555, 0.03]], IRON, 2, 32), Vector3(0, 0.715, 0))
	_at(parts, _turned([[0.24, 0.0], [0.22, 0.03], [0.07, 0.06], [0.04, 0.12], [0.045, 0.30], [0.06, 0.34], [0.04, 0.38], [0.035, 0.62], [0.12, 0.72], [0.0, 0.72]], IRON, 2, 18), Vector3.ZERO)
	_at(parts, _turned([[0.026, 0.0], [0.026, 1.95], [0.05, 1.98], [0.055, 2.03], [0.0, 2.12]], PALE[2], 1, 12), Vector3(0, 0.78, 0))
	for k in 8:                                                   # its ribs
		var a := TAU * k / 8.0
		CottageKit._tie(parts, Vector3(0, 2.68, 0), Vector3(sin(a) * 1.33, 2.29, cos(a) * 1.33), 0.018, 0.018)
		CottageKit._tie(parts, Vector3(0, 2.30, 0), Vector3(sin(a) * 0.70, 2.46, cos(a) * 0.70), 0.014, 0.014)
	var stripe := func(u: float, _v: float) -> Color: return dye if int(u * 8.0) % 2 == 0 else CREAM
	var reach := func(u: float) -> float:
		var c := fposmod(u * 8.0, 1.0) - 0.5
		return cos(PI / 8.0) / cos(c * TAU / 8.0)
	_cloth(root, func(u: float, v: float) -> Vector3:
		var r: float = maxf(v, 0.001) * 1.38 * lerpf(1.0, reach.call(u), v)
		return Vector3(sin(u * TAU) * r, 2.75 - v * 0.44 - 0.05 * sin(v * PI) * absf(sin(u * TAU * 4.0)), cos(u * TAU) * r), 32, 7, stripe)
	_cloth(root, func(u: float, v: float) -> Vector3:
		var r: float = 1.38 * reach.call(u) + 0.015 * v
		return Vector3(sin(u * TAU) * r, 2.31 - v * (0.08 + 0.07 * absf(sin(u * TAU * 8.0))), cos(u * TAU) * r), 80, 2, stripe)
	var pot := Vector3(0.20, 0.79, 0.12)                          # tea for two
	_at(parts, _turned([[0.0, 0.0], [0.05, 0.0], [0.085, 0.04], [0.085, 0.08], [0.05, 0.12], [0.052, 0.126], [0.03, 0.14], [0.010, 0.145], [0.016, 0.16], [0.0, 0.17]], CREAM, 5, 20), pot)
	CottageKit._beam(parts, pot + Vector3(0.07, 0.05, 0), pot + Vector3(0.14, 0.11, 0), 0.02, 0.02, CREAM)
	for k in 7:
		var a := lerpf(-1.3, 1.3, k / 6.0)
		CottageKit._put(parts, Vector3(0.012, 0.028, 0.014), CREAM, pot + Vector3(-0.08 - cos(a) * 0.042, 0.065 + sin(a) * 0.042, 0), Basis(Vector3.BACK, -a))
	for p: Vector3 in [Vector3(-0.26, 0.79, -0.16), Vector3(0.10, 0.79, -0.30)]:
		_at(parts, _turned([[0.0, 0.0], [0.04, 0.0], [0.075, 0.012], [0.0, 0.010]], CREAM, 5, 18), p)
		_at(parts, _turned([[0.0, 0.01], [0.022, 0.012], [0.040, 0.04], [0.044, 0.065], [0.039, 0.064], [0.036, 0.052], [0.0, 0.052]], CREAM if p.x < 0.0 else dye, 5, 16), p)
		_at(parts, _turned([[0.036, 0.054], [0.0, 0.055]], Color("7b4a2c"), 5, 14), p)
	for side: float in [-1.0, 1.0]:
		var seat := Vector3(side * 0.95, 0, 0)
		_at(parts, _turned([[0.0, 0.0], [0.20, 0.0], [0.225, 0.02], [0.215, 0.045], [0.0, 0.040]], PALE[1], 1, 24), seat + Vector3(0, 0.43, 0))
		for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			CottageKit._beam(parts, seat + Vector3(leg.x * 0.19, 0.0, leg.y * 0.19), seat + Vector3(leg.x * 0.13, 0.44, leg.y * 0.13), 0.034, 0.034, OAK[0])
		for k in 4:
			var a := PI / 2.0 * k
			CottageKit._put(parts, Vector3(0.022, 0.022, 0.31) if k % 2 == 0 else Vector3(0.31, 0.022, 0.022), OAK[2], seat + Vector3(cos(a), 0, sin(a)) * 0.165 + Vector3(0, 0.20, 0))
		var last := Vector3.INF
		for k in 13:                                              # its back is one bent rod, with spindles in it
			var a := PI * k / 12.0
			var p := seat + Vector3(side * (0.18 + 0.06 * sin(a)), 0.46 + sin(a) * 0.46, cos(a) * 0.19)
			if last != Vector3.INF:
				CottageKit._tie(parts, last, p, 0.028, 0.028)
			last = p
		for k in 5:
			var z := (k - 2) * 0.062
			CottageKit._beam(parts, seat + Vector3(side * 0.18, 0.45, z * 0.8), seat + Vector3(side * 0.235, 0.46 + 0.46 * sqrt(1.0 - pow(z / 0.19, 2.0)), z), 0.014, 0.014, OAK[2])
	CottageKit._join(root, parts)


## A bed of flowers behind boards, three metres long.
static func bed(root: Node3D, luck: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var parts := []
	for row in 2:
		for s: float in [-1.0, 1.0]:
			CottageKit._put(parts, Vector3(3.0, 0.145, 0.05), PALE[(row + int(s) + 1) % 3], Vector3(0, 0.075 + row * 0.15, s * 0.58))
			CottageKit._put(parts, Vector3(0.05, 0.145, 1.2), PALE[(row + int(s) + 2) % 3], Vector3(s * 1.49, 0.075 + row * 0.15, 0))
	for x: float in [-1.47, 0.0, 1.47]:
		for s: float in [-1.0, 1.0]:
			CottageKit._put(parts, Vector3(0.09, 0.38, 0.09), OAK[0], Vector3(x, 0.19, s * 0.60))
	CottageKit._put(parts, Vector3(2.92, 0.06, 1.12), Color("4a3428"), Vector3(0, 0.26, 0))
	CottageKit._join(root, parts)
	for row in 5:
		CottageKit._blooms(root, 1.38, 0.28, -0.42 + row * 0.21, 1.0 if row % 2 == 0 else -1.0, rng, 1.5)


## The board with the requests on it, under a little roof of tiles.
static func board(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var parts := []
	for x: float in [-1.06, 1.06]:
		CottageKit._put(parts, Vector3(0.26, 0.22, 0.26), CottageKit.STONES[1], Vector3(x, 0.10, 0))
		CottageKit._put(parts, Vector3(0.13, 2.30, 0.13), OAK[0], Vector3(x, 1.25, 0))
		CottageKit._tie(parts, Vector3(x, 2.02, 0.05), Vector3(x, 2.33, 0.34), 0.07, 0.07)
	for k in 6:
		CottageKit._put(parts, Vector3(2.02, 0.195, 0.05), PALE[rng.randi() % 3], Vector3(0, 1.13 + k * 0.20, 0))
	for y: float in [1.0, 2.26]:
		CottageKit._put(parts, Vector3(2.16, 0.09, 0.12), OAK[1], Vector3(0, y, 0))
	var papers := [[-0.66, 1.70, 0.36, 0.46], [-0.16, 1.62, 0.30, 0.40], [0.30, 1.72, 0.34, 0.34], [0.72, 1.60, 0.30, 0.44], [-0.42, 1.24, 0.30, 0.24], [0.28, 1.25, 0.36, 0.26]]
	for i in papers.size():
		var one: Array = papers[i]
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06))
		var at := Vector3(one[0], one[1], 0.032)
		var tint: Color = [Color("eadfc4"), Color("e6d3b8"), Color("ead9d4"), Color("dfe0cc")][i % 4]
		_cloth(root, func(u: float, v: float) -> Vector3: return at + lean * Vector3((u - 0.5) * one[2], (0.5 - v) * one[3], 0.004 + 0.05 * v * v * v), 4, 6, func(_u: float, _v: float) -> Color: return tint)
		for k in int(one[3] / 0.075) - 2:
			CottageKit._put(parts, Vector3(one[2] * (0.74 if k % 3 != 2 else 0.45), 0.010, 0.003), Color("6a5a55"), at + lean * Vector3(-0.0 if k % 3 != 2 else -one[2] * 0.14, one[3] * 0.5 - 0.09 - k * 0.06, 0.013 + 0.02 * k * k * 0.05), lean)
		_at(parts, _round(0.018, DYES[i % 4], 5, 1.0, 10), at + lean * Vector3(0, one[3] * 0.5 - 0.03, 0.0), lean * Basis(Vector3.RIGHT, PI / 2.0))
	var st := TownStone.Faces.new()
	for s: float in [-1.0, 1.0]:
		TownHouse._lay(st, Vector3(-1.36 * s, 2.34, 0.44 * s), Vector3(1.36 * s, 2.34, 0.44 * s), Vector3(-1.36 * s, 2.66, 0), Vector3(1.36 * s, 2.66, 0), TownHouse.ROOFS.timber, rng, 0.14, 0.17)
		CottageKit._put(parts, Vector3(2.68, 0.03, 0.54), OAK[1], Vector3(0, 2.488, 0.21 * s), Basis(Vector3.RIGHT, s * atan2(0.32, 0.44)))
	st.put(root)
	TownHouse._caps(parts, Vector3(-1.38, 2.68, 0), Vector3(1.38, 2.68, 0), TownHouse.ROOFS.timber, rng, 0.09)
	CottageKit._put(parts, Vector3(0.86, 0.22, 0.05), OAK[2], Vector3(0, 2.15, 0.075))
	CottageKit._join(root, parts)
