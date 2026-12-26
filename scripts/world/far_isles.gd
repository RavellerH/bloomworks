class_name FarIsles
## The other islands of Aurelune, as they're seen from Moonwell: small towns with rock hanging under them,
## and the capital, which is as large as all of the others together. One mesh, for all of it.

## Where it is (the height of its grass), how wide from the middle, and what stands on it.
const LIST := [
	[Vector3(2150, 235, 330), 250.0, "capital"],
	[Vector3(1330, 120, 860), 105.0, "terraces"],
	[Vector3(1420, 165, -470), 98.0, "bells"],
	[Vector3(1150, 215, -1500), 92.0, "town"],
	[Vector3(-150, 190, -2050), 62.0, "tower"],
]
const CREAM := Color("efe3cd")
const GOLD := Color("e0b04c")
const RED := Color("bf6448")
const GRASS := Color("7fa95a")
const LAMP := Color(0.36, 0.30, 0.34, 0.0)

static var _rng := RandomNumberGenerator.new()


static func mesh() -> ArrayMesh:
	_rng.seed = 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Array in LIST:
		var at: Vector3 = one[0]
		var r: float = one[1]
		_rock(st, at, r)
		match one[2]:
			"capital":
				_capital(st, at, r)
			"terraces":
				_terraces(st, at, r)
			"bells":
				_houses(st, at, r * 0.3, r * 0.78, 34)
				_tower(st, at + Vector3(0, 0, 0), 9.0, 74.0, RED)
				for k in 4:
					var a := TAU * k / 4.0 + 0.5
					_tower(st, at + Vector3(cos(a), 0, sin(a)) * r * 0.55, 5.0, 34.0 + 8.0 * k, RED)
			"town":
				_houses(st, at, r * 0.2, r * 0.75, 30)
				_tower(st, at + Vector3(12, 0, 6), 8.0, 46.0, Color("6f86b4"))
				_tower(st, at + Vector3(-22, 0, -10), 6.0, 34.0, Color("6f86b4"))
			"tower":
				_houses(st, at, r * 0.35, r * 0.7, 9)
				_tower(st, at, 9.0, 62.0, GOLD)
		_trees(st, at, r, int(r * 0.5))
	return st.commit()


static func _rock(st: SurfaceTool, at: Vector3, r: float) -> void:
	var rows := []
	for ring: Array in [[0.0, 0.0], [0.6, 0.0], [0.96, -0.01], [1.0, -0.05], [0.93, -0.16], [0.76, -0.38], [0.52, -0.66], [0.30, -0.92], [0.10, -1.16], [0.0, -1.24]]:
		var row := []
		for j in 40:
			var a := TAU * j / 40.0
			var rough: float = 1.0 + 0.09 * sin(3.0 * a + at.x) + 0.05 * sin(7.0 * a + at.z)
			if ring[1] < -0.1:
				rough *= _rng.randf_range(0.78, 1.14)
			row.append(at + Vector3(cos(a) * ring[0] * r * rough, ring[1] * r * (_rng.randf_range(0.85, 1.15) if ring[1] < -0.1 and ring[0] > 0.0 else 1.0), sin(a) * ring[0] * r * rough))
		rows.append(row)
	for i in rows.size() - 1:
		var colour := GRASS if i < 2 else Color("8d6f55") if i < 3 else Color("9a8a94").lerp(Color("6f6788"), i / 9.0)
		for j in 40:
			var k := (j + 1) % 40
			var tint := colour.darkened(_rng.randf() * 0.12)
			_face(st, rows[i][j], rows[i][k], rows[i + 1][j], tint, at - Vector3(0, r * 0.4, 0))
			_face(st, rows[i][k], rows[i + 1][k], rows[i + 1][j], tint, at - Vector3(0, r * 0.4, 0))
	for k in 7:
		var a := _rng.randf() * TAU
		var small := _rng.randf_range(0.03, 0.075) * r
		Masonry.lathe(st, at + Vector3(cos(a) * r * 0.9, -r * _rng.randf_range(0.7, 1.15), sin(a) * r * 0.9), [[-1.6 * small, 0.0], [-0.3 * small, 0.7 * small], [0.4 * small, 0.8 * small], [0.6 * small, 0.0]], Color("857892"), 6)


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color, core: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.001:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - core) < 0.0:
		n = -n
	else:
		var swap := b
		b = c
		c = swap
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_color(colour)
		st.add_vertex(p)


static func _box(st: SurfaceTool, at: Vector3, turn: float, size: Vector3, colour: Color) -> void:
	Masonry.box(st, Transform3D(Basis(Vector3.UP, turn), at + Vector3(0, size.y / 2.0, 0)), size, colour)


static func _house(st: SurfaceTool, at: Vector3, turn: float, size: Vector3, roof: Color) -> void:
	_box(st, at - Vector3(0, 1, 0), turn, size + Vector3(0, 1, 0), CREAM.darkened(_rng.randf() * 0.08))
	var b := Basis(Vector3.UP, turn)
	var w := size.x * 0.58
	var d := size.z * 0.58
	var y := size.y
	var top := y + size.x * 0.52
	var p := func(x: float, h: float, z: float) -> Vector3: return at + b * Vector3(x, h, z)
	var core := at + Vector3(0, y, 0)
	for s: float in [-1.0, 1.0]:
		_face(st, p.call(s * w, y - 0.3, -d), p.call(s * w, y - 0.3, d), p.call(0, top, d), roof, core)
		_face(st, p.call(s * w, y - 0.3, -d), p.call(0, top, d), p.call(0, top, -d), roof, core)
		_face(st, p.call(-w, y - 0.3, s * d), p.call(w, y - 0.3, s * d), p.call(0, top, s * d), CREAM, core)
		for k: float in [-0.25, 0.25]:
			Masonry.box(st, Transform3D(b, at + b * Vector3(k * size.x, size.y * 0.5, s * size.z * 0.5)), Vector3(size.x * 0.17, size.y * 0.3, 0.5), LAMP)
			Masonry.box(st, Transform3D(b, at + b * Vector3(s * size.x * 0.5, size.y * 0.5, k * size.z)), Vector3(0.5, size.y * 0.3, size.z * 0.15), LAMP)


static func _houses(st: SurfaceTool, at: Vector3, near: float, far: float, count: int) -> void:
	for k in count:
		var a := TAU * k * 0.618
		var r := lerpf(near, far, sqrt((k + 0.5) / count))
		var big := _rng.randf_range(0.8, 1.25)
		_house(st, at + Vector3(cos(a) * r, 0, sin(a) * r), a + _rng.randf_range(-0.3, 0.3), Vector3(8, 7, 11) * big, RED.lerp(Color("d08a5c"), _rng.randf()))


static func _tower(st: SurfaceTool, foot: Vector3, r: float, tall: float, roof: Color) -> void:
	Masonry.lathe(st, foot, [[-2.0, r * 1.12], [tall * 0.1, r], [tall * 0.84, r * 0.9], [tall * 0.86, r * 1.15], [tall, r * 1.15], [tall + 0.01, 0.0]], CREAM, 14)
	Masonry.lathe(st, foot + Vector3(0, tall, 0), [[-0.4, r * 1.32], [r * 0.9, r * 0.72], [r * 2.7, 0.0]], roof, 14)
	for row in int(tall / 13.0):
		for k in 5:
			var a := TAU * (k + row * 0.5) / 5.0
			Masonry.box(st, Transform3D(Basis(Vector3.UP, -a), foot + Vector3(cos(a) * r * 0.96, 8.0 + row * 12.0, sin(a) * r * 0.96)), Vector3(1.0, 3.6, 1.8), LAMP)


static func _dome(st: SurfaceTool, foot: Vector3, r: float, drum: float) -> void:
	Masonry.lathe(st, foot, [[-2.0, r * 1.08], [drum * 0.08, r], [drum * 0.92, r], [drum * 0.93, r * 1.1], [drum, r * 1.1], [drum + 0.01, 0.0]], CREAM, 22)
	var rings := []
	for i in 9:
		var a := PI / 2.0 * i / 8.0
		rings.append([sin(a) * r * 1.05, cos(a) * r])
	rings.append_array([[r * 1.06, r * 0.05], [r * 1.45, 0.0]])
	Masonry.lathe(st, foot + Vector3(0, drum, 0), rings, GOLD, 22)
	for k in 12:
		var a := TAU * k / 12.0
		Masonry.box(st, Transform3D(Basis(Vector3.UP, -a), foot + Vector3(cos(a) * r, drum * 0.55, sin(a) * r)), Vector3(1.0, drum * 0.42, r * 0.17), LAMP)


## Three terraces of town, one above the other, with walls round them, and the palace on the top.
static func _capital(st: SurfaceTool, at: Vector3, r: float) -> void:
	var y := 0.0
	for tier: Array in [[0.82, 26.0, 16], [0.56, 34.0, 12], [0.33, 30.0, 8]]:
		var wide: float = tier[0] * r
		Masonry.lathe(st, at + Vector3(0, y, 0), [[-3.0, wide], [tier[1], wide * 0.985], [tier[1] + 4.0, wide * 0.985], [tier[1] + 4.01, wide * 0.965], [tier[1], wide * 0.96], [tier[1] - 0.01, 0.0]], CREAM.darkened(0.05), 48)
		for k: int in tier[2]:
			var a: float = TAU * (k + 0.5) / tier[2]
			_tower(st, at + Vector3(cos(a) * wide * 0.99, y, sin(a) * wide * 0.99), 7.0, tier[1] + 20.0, RED if k % 2 else GOLD)
		y += tier[1]
	var steps := [0.0, 26.0, 60.0, 90.0]
	for ring: Array in [[0.60, 0.79, 1, 80], [0.37, 0.53, 2, 44]]:
		for k: int in ring[3]:
			var a := TAU * k * 0.618
			var out: float = lerpf(ring[0], ring[1], _rng.randf()) * r
			_house(st, at + Vector3(cos(a) * out, steps[ring[2]], sin(a) * out), a, Vector3(9, _rng.randf_range(8, 15), 12), RED.lerp(Color("d08a5c"), _rng.randf()))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		_dome(st, at + Vector3(cos(a) * r * 0.45, steps[2], sin(a) * r * 0.45), 11.0, 24.0)
	var top := at + Vector3(0, steps[3], 0)
	_box(st, top, 0.0, Vector3(92, 34, 64), CREAM)
	for x in 9:
		for s: float in [-1.0, 1.0]:
			Masonry.box(st, Transform3D(Basis(), top + Vector3((x - 4) * 9.6, 17, s * 32.0)), Vector3(3.4, 15, 1.0), LAMP)
			if x < 6:
				Masonry.box(st, Transform3D(Basis(), top + Vector3(s * 46.0, 17, (x - 2.5) * 9.6)), Vector3(1.0, 15, 3.4), LAMP)
	_dome(st, top + Vector3(0, 34, 0), 28.0, 22.0)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_tower(st, top + Vector3(s * 50, 0, t * 36), 7.0, 84.0, GOLD)
		_dome(st, top + Vector3(s * 52, 0, 0), 15.0, 36.0)


## Fields in steps down one side, with a stream that runs down them and off the end.
static func _terraces(st: SurfaceTool, at: Vector3, r: float) -> void:
	for k in 6:
		Masonry.lathe(st, at + Vector3(r * 0.18, k * 6.0, 0), [[-1.0, r * (0.72 - k * 0.1)], [6.0, r * (0.70 - k * 0.1)], [6.01, 0.0]], Color("a9bd62").lerp(GRASS, k % 2), 30)
	_tower(st, at + Vector3(r * 0.18, 36, 0), 7.0, 38.0, RED)
	for k in 8:
		var a := TAU * k / 8.0
		_house(st, at + Vector3(cos(a) * r * 0.85, 0, sin(a) * r * 0.85) * 0.98, a, Vector3(8, 7, 11), RED)
	_box(st, at + Vector3(-r * 0.99, -r * 0.95, 8), 0.0, Vector3(2.0, r * 0.95, 7.0), Color("eef6fa"))


static func _trees(st: SurfaceTool, at: Vector3, r: float, count: int) -> void:
	for k in count:
		var a := _rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * r * _rng.randf_range(0.84, 0.93)
		var big := _rng.randf_range(4.0, 7.5)
		Masonry.lathe(st, p, [[0.0, big * 0.5], [big * 0.5, big], [big * 1.3, big * 0.8], [big * 2.1, 0.0]], Color("5c8a48").darkened(_rng.randf() * 0.2), 7)
