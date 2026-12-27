class_name TeaHouse
extends RefCounted
## The tea house in the Blooming Fields, piece by piece (see Gathering): what's left of the old one, its frame, its
## walls and roof, and what's put into it. The floor is at nought, and it looks along +Z.

const WIDE := 4.3                 # from the middle to the posts at either end
const BACK := -3.65
const WALL := 0.6                 # the room ends here, and the veranda begins
const FRONT := 3.65
const TALL := 2.75
const RIDGE := 5.05
const EAVES := 5.0
const ROWS := 14
const OAK := Color("7d563c")
const PINE := Color("b48760")
const OLD := Color("7a6857")
const SHINGLE := Color("93604e")
const PLASTER := Color("efe2d0")
const STONE := Color("b9ab98")
const PINK := [Color("ffb8d0"), Color("ff9cc4"), Color("fff0f4"), Color("ffd0a8")]


## A block from one point to another.
static func _beam(out: Array, a: Vector3, b: Vector3, thick: float, deep: float, dye: Color) -> void:
	var way := (b - a).normalized()
	var side := (Vector3.UP if absf(way.y) < 0.95 else Vector3.BACK).cross(way).normalized()
	_block(out, Vector3(thick, deep, snappedf(a.distance_to(b), 0.01)), dye, Transform3D(Basis(side, way.cross(side), way), (a + b) * 0.5))


static func _block(out: Array, size: Vector3, dye: Color, at: Transform3D) -> void:
	out.append([Palette.box(size, dye).mesh, at])


static func _put(out: Array, size: Vector3, dye: Color, at: Vector3) -> void:
	_block(out, size, dye, Transform3D(Basis(), at))


# ---- what was there ----

## The stones that the house stands on: those still lying there, or the ones that are put back.
static func stones(kept: bool) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var x := WIDE + 0.32
	for side: Array in [[Vector3(-x, 0, FRONT + 0.25), Vector3(x, 0, FRONT + 0.25)], [Vector3(x, 0, BACK - 0.25), Vector3(-x, 0, BACK - 0.25)], [Vector3(-x, 0, BACK), Vector3(-x, 0, FRONT)], [Vector3(x, 0, FRONT), Vector3(x, 0, BACK)]]:
		var long: float = side[0].distance_to(side[1])
		var way: Vector3 = (side[1] - side[0]) / long
		for row in 4:
			var s := -0.3 * (row % 2)
			while s < long:
				var wide := snappedf(rng.randf_range(0.55, 0.95), 0.05)
				var stays: bool = rng.randf() < [0.42, 0.93, 1.0, 1.0][row]
				var dye := STONE.darkened(rng.randi_range(0, 3) * 0.05)
				var lean := rng.randf_range(-0.04, 0.04) * (2.0 if row == 0 else 1.0)
				if stays == kept:
					var mid: Vector3 = side[0] + way * (s + wide * 0.5) + Vector3(0, -0.24 - row * 0.33, 0)
					_block(out, Vector3(wide - 0.02, 0.32, 0.46), dye, Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x) + lean), mid))
				s += wide
	return out


## Three posts that wouldn't fall over.
static func ruin() -> Array:
	var out := stones(true)
	for post: Array in [[Vector3(-WIDE, -0.5, FRONT), 2.1, 0.05], [Vector3(WIDE, -0.5, FRONT), 1.2, -0.10], [Vector3(-1.6, -0.5, BACK), 1.7, 0.07]]:
		_block(out, Vector3(0.2, post[1], 0.2), OLD, Transform3D(Basis(Vector3.BACK, post[2]), post[0] + Vector3(0, post[1] * 0.5, 0)))
	_block(out, Vector3(0.16, 0.18, 3.1), OLD.darkened(0.1), Transform3D(Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, 0.10), Vector3(1.4, -0.30, -0.6)))
	_block(out, Vector3(0.16, 0.18, 2.2), OLD, Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -0.06), Vector3(-1.9, -0.36, 0.9)))
	return out


# ---- the frame ----

## How the roof goes down from the ridge (0) to the eaves (1): steep at the top, and out over the veranda.
static func _slope(t: float) -> Vector2:
	return Vector2(EAVES * t, RIDGE - (RIDGE - 2.62) * t - 0.34 * sin(PI * t))


static func frame() -> Array:
	var out := stones(false)
	for k in 27:
		_put(out, Vector3(9.24, 0.07, 0.274), PINE.darkened([0.0, 0.07, 0.03, 0.11, 0.05][k * 3 % 5]), Vector3(0, -0.035, BACK - 0.02 + k * 0.281))
	for k in 5:
		_put(out, Vector3(2.5, 0.09, 0.40), PINE.darkened(0.06 * (k % 2)), Vector3(0, -0.24 - k * 0.2, FRONT + 0.62 + k * 0.34))
	for x: float in [-1.22, 1.22]:
		_beam(out, Vector3(x, -0.10, FRONT + 0.42), Vector3(x, -1.14, FRONT + 2.2), 0.09, 0.24, OAK)
	for x: float in [-WIDE, -1.6, 1.6, WIDE]:
		for z: float in [BACK, WALL, FRONT]:
			_put(out, Vector3(0.34, 0.14, 0.34), STONE, Vector3(x, 0.07, z))
			_put(out, Vector3(0.19, TALL, 0.19), OAK, Vector3(x, TALL * 0.5 + 0.1, z))
		_beam(out, Vector3(x, TALL, BACK - 0.5), Vector3(x, TALL, FRONT + 0.5), 0.16, 0.22, OAK)
		for s: float in [-1.0, 1.0]:
			if absf(x + s) < WIDE:
				_beam(out, Vector3(x, 2.15, FRONT), Vector3(x + s * 0.62, 2.82, FRONT), 0.10, 0.11, OAK.lightened(0.05))
	for z: float in [BACK, WALL, FRONT]:
		_beam(out, Vector3(-WIDE - 0.7, TALL + 0.21, z), Vector3(WIDE + 0.7, TALL + 0.21, z), 0.20, 0.22, OAK)
	for x: float in [-WIDE, 0.0, WIDE]:
		_beam(out, Vector3(x, TALL + 0.25, 0), Vector3(x, RIDGE - 0.16, 0), 0.16, 0.16, OAK)
	_beam(out, Vector3(-WIDE - 0.9, RIDGE - 0.14, 0), Vector3(WIDE + 0.9, RIDGE - 0.14, 0), 0.17, 0.22, OAK)
	for i in 11:
		var x := (i - 5) * 1.02
		for side: float in [-1.0, 1.0]:
			for part in 3:
				var a := _slope(part / 3.0)
				var b := _slope((part + 1) / 3.0 + 0.005)
				_beam(out, Vector3(x, a.y - 0.10, a.x * side), Vector3(x, b.y - 0.10, b.x * side), 0.09, 0.13, OAK.lightened(0.04))
	return out


# ---- walls and roof ----

static func shell() -> Array:
	var out := []
	for side: float in [-1.0, 1.0]:
		for row in range(ROWS - 1, -1, -1):
			var a := _slope(row / float(ROWS))
			var b := _slope((row + 1) / float(ROWS))
			var way := Vector3(0, b.y - a.y, (b.x - a.x) * side)
			var lie := Basis(Vector3.RIGHT, atan2(-way.y, way.z)) if side > 0.0 else Basis(Vector3.RIGHT, atan2(way.y, -way.z))
			_block(out, Vector3(10.3, 0.03, snappedf(way.length() + 0.02, 0.01)), PINE.darkened(0.12), Transform3D(lie, Vector3(0, (a.y + b.y) * 0.5 - 0.02, (a.x + b.x) * 0.5 * side)))
			out.append([_shingles(row, side), Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.RIGHT, atan2(a.y - b.y, b.x - a.x)), Vector3(0, a.y + 0.015, a.x * side))])
	for k in 13:
		_block(out, Vector3(0.86, 0.09, 0.40), SHINGLE.darkened(0.12 + 0.05 * (k % 3)), Transform3D(Basis(Vector3.BACK, 0.05), Vector3((k - 6) * 0.80, RIDGE + 0.05, 0)))
	for x: float in [-5.2, 5.2]:
		for side: float in [-1.0, 1.0]:
			for part in 4:
				var a := _slope(part / 4.0)
				var b := _slope((part + 1) / 4.0 + 0.01)
				_beam(out, Vector3(x, a.y - 0.07, a.x * side), Vector3(x, b.y - 0.07, b.x * side), 0.06, 0.26, OAK.darkened(0.1))
	for x: float in [-WIDE, WIDE]:
		out.append([_gable(), Transform3D(Basis(Vector3.UP, PI / 2.0 if x > 0.0 else -PI / 2.0), Vector3(x + signf(x) * 0.02, TALL + 0.3, 0))])
	# the back, in three bays
	for bay: Array in [[-WIDE, -1.6], [-1.6, 1.6], [1.6, WIDE]]:
		_wall_bay(out, Vector3(bay[0], 0, BACK), Vector3(bay[1], 0, BACK), 0.0)
	for x: float in [-WIDE, WIDE]:
		_wall_bay(out, Vector3(x, 0, BACK), Vector3(x, 0, WALL), 0.92)
	for s: float in [-1.0, 1.0]:      # either side of the way in: boards below, and a lattice over them
		for k in 9:
			_put(out, Vector3(0.275, 0.86, 0.06), PINE.darkened(0.05 * (k % 3)), Vector3(s * (1.83 + k * 0.28), 0.50, WALL))
		_put(out, Vector3(2.55, 0.08, 0.24), OAK, Vector3(s * 2.95, 0.97, WALL))
		_put(out, Vector3(2.55, 0.08, 0.12), OAK, Vector3(s * 2.95, 2.42, WALL))
		for k in 7:
			_put(out, Vector3(0.035, 1.42, 0.045), OAK, Vector3(s * (1.95 + k * 0.335), 1.70, WALL))
		for k in 3:
			_put(out, Vector3(2.5, 0.035, 0.05), OAK, Vector3(s * 2.95, 1.34 + k * 0.36, WALL))
	_put(out, Vector3(3.1, 0.09, 0.10), OAK, Vector3(0, 2.36, WALL))
	return out


## One row of shingles, each a little different, hanging from its upper edge at nought.
static func _shingles(row: int, side: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = row * 13 + int(side * 5.0) + 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := -5.25 - 0.2 * (row % 2)
	while x < 5.25:
		var w := rng.randf_range(0.30, 0.46)
		var long := (_slope((row + 1) / float(ROWS)) - _slope(row / float(ROWS))).length() + 0.16 + rng.randf_range(-0.035, 0.035)
		var up := 0.075 + rng.randf_range(0.0, 0.018)
		var dye := Palette._tone(SHINGLE.darkened(rng.randf_range(0.0, 0.26)).lerp(Color("a97a8a"), rng.randf() * 0.30), 1)
		var a := maxf(x, -5.25) + 0.008
		var b := minf(x + w, 5.25) - 0.008
		var o := rng.randf() * 3.0
		var n := Vector3(rng.randf_range(-0.05, 0.05), 1, 0.12).normalized()
		_sheet(st, [Vector3(a, 0.005, -0.03), Vector3(b, 0.005, -0.03), Vector3(b, up, long), Vector3(a, up, long)], n, dye, o)
		_sheet(st, [Vector3(a, up, long), Vector3(b, up, long), Vector3(b, up - 0.034, long), Vector3(a, up - 0.034, long)], Vector3.BACK, dye.darkened(0.12), o)
		for s: Array in [[a, Vector3.LEFT], [b, Vector3.RIGHT]]:
			_sheet(st, [Vector3(s[0], 0.0, 0.0), Vector3(s[0], up, long), Vector3(s[0], up - 0.034, long), Vector3(s[0], -0.03, 0.0)], s[1], dye.darkened(0.16), o)
		x += w
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


static func _sheet(st: SurfaceTool, points: Array, n: Vector3, dye: Color, shift := 0.0) -> void:
	var uvs := points.map(func(p: Vector3) -> Vector2: return Vector2(p.x + shift, p.z + p.y) if absf(n.x) < 0.7 else Vector2(p.y + shift, p.z))
	Palette._facet(st, points, points.map(func(_p: Vector3) -> Vector3: return n), uvs, dye)


## Under the end of the roof: boards, standing up.
static func _gable() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := -4.2
	var k := 0
	while z < 4.2:
		var b := z + 0.262
		var tops := [z, b].map(func(at: float) -> float: return _slope(absf(at) / EAVES).y - 0.12 - TALL - 0.3)
		if maxf(tops[0], tops[1]) > 0.02:
			var dye := Palette._tone(PINE.darkened([0.10, 0.17, 0.13, 0.21][k % 4]), 1)
			for face: float in [0.03, -0.03]:
				_sheet(st, [Vector3(z, -0.2, face), Vector3(b, -0.2, face), Vector3(b, maxf(tops[1], 0.0), face), Vector3(z, maxf(tops[0], 0.0), face)], Vector3(0, 0, signf(face)), dye, k * 0.37)
		z += 0.27
		k += 1
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


## A wall between two posts: boards to the knee, plaster over them, and a round window in it, if there's one.
static func _wall_bay(out: Array, a: Vector3, b: Vector3, r: float) -> void:
	var long := a.distance_to(b) - 0.17
	var turn := Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x))
	var mid := (a + b) * 0.5
	var many := int(long / 0.3)
	for k in many:
		_block(out, Vector3(snappedf(long / many, 0.005) - 0.006, 0.60, 0.13), PINE.darkened(0.05 * (k * 2 % 3)), Transform3D(turn, mid + turn * Vector3((k + 0.5) * long / many - long * 0.5, 0.36, 0)))
	_block(out, Vector3(long, 0.07, 0.18), OAK, Transform3D(turn, mid + Vector3(0, 0.69, 0)))
	var tall := TALL - 0.73 - 0.05
	out.append([_plaster(long, tall, r), Transform3D(turn, mid + Vector3(0, 0.73 + tall * 0.5, 0))])
	if r <= 0.0:
		return
	var eye := mid + Vector3(0, 0.73 + tall * 0.5, 0)
	for k in 22:
		var t := TAU * (k + 0.5) / 22.0
		_block(out, Vector3(0.10, r * TAU / 22.0 + 0.045, 0.24), OAK, Transform3D(turn * Basis(Vector3.BACK, t), eye + turn * (Vector3(cos(t), sin(t), 0) * (r + 0.02))))
	for k: float in [-0.36, 0.0, 0.36]:
		var h := sqrt(r * r - k * k) * 2.0
		_block(out, Vector3(0.04, snappedf(h, 0.01), 0.05), OAK, Transform3D(turn, eye + turn * Vector3(k, 0, 0)))
		_block(out, Vector3(snappedf(h, 0.01), 0.04, 0.045), OAK, Transform3D(turn, eye + Vector3(0, k, 0)))


static func _plaster(w: float, h: float, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dye := Palette._tone(PLASTER, 3)
	var turns := []
	for k in 36:
		turns.append(TAU * k / 36.0)
	for x: float in [-w * 0.5, w * 0.5]:
		for y: float in [-h * 0.5, h * 0.5]:
			turns.append(fposmod(atan2(y, x), TAU))
	turns.sort()
	var edge := func(t: float) -> Vector2:
		var d := Vector2(cos(t), sin(t))
		return d * minf(w * 0.5 / maxf(absf(d.x), 0.0001), h * 0.5 / maxf(absf(d.y), 0.0001))
	for i in turns.size():
		var p: float = turns[i]
		var q: float = turns[(i + 1) % turns.size()] + (TAU if i == turns.size() - 1 else 0.0)
		if q - p < 0.0005:
			continue
		var a := Vector2(cos(p), sin(p)) * r
		var b := Vector2(cos(q), sin(q)) * r
		var c: Vector2 = edge.call(q)
		var d: Vector2 = edge.call(p)
		for z: float in [0.055, -0.055]:
			var points := [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), Vector3(d.x, d.y, z)]
			if r <= 0.0:
				points.remove_at(0)
			Palette._facet(st, points, points.map(func(_v: Vector3) -> Vector3: return Vector3(0, 0, signf(z))), points.map(func(v: Vector3) -> Vector2: return Vector2(v.x, v.y)), dye)
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


## The panes: [middle, how it's turned, size, round].
static func panes() -> Array:
	var y := 0.73 + (TALL - 0.78) * 0.5
	var z := (BACK + WALL) * 0.5
	return [[Vector3(-WIDE, y, z), PI / 2.0, Vector2(1.84, 1.84), true], [Vector3(WIDE, y, z), PI / 2.0, Vector2(1.84, 1.84), true],
		[Vector3(-2.95, 1.70, WALL - 0.03), 0.0, Vector2(2.4, 1.4), false], [Vector3(2.95, 1.70, WALL - 0.03), 0.0, Vector2(2.4, 1.4), false]]


# ---- what's put into it ----

## [thing, where, how it's turned]. The ones with a seat are for her to sit on, and for the others.
const INSIDE := [
	["counter", Vector3(-1.1, 0, -1.55), 0.0], ["counter", Vector3(0.1, 0, -1.55), 0.0], ["potion_shelf", Vector3(-0.6, 0, -3.35), 0.0], ["shelf", Vector3(1.0, 1.55, -3.5), 0.0],
	["wood_stove", Vector3(3.1, 0, -3.0), 0.0], ["barrel", Vector3(-3.7, 0, -3.1), 0.0], ["barrel", Vector3(-3.05, 0, -3.2), 0.8], ["sack", Vector3(-3.7, 0, -2.3), 0.5],
	["coffee_table", Vector3(-3.0, 0, 2.2), 0.0], ["coffee_table", Vector3(3.0, 0, 2.2), 0.0], ["tea_set", Vector3(-3.0, 0.45, 2.2), 0.2], ["tea_set", Vector3(3.0, 0.45, 2.2), -0.3],
	["bench", Vector3(-3.0, 0, 1.22), 0.0], ["bench", Vector3(3.0, 0, 1.22), 0.0], ["stool", Vector3(-2.2, 0, 3.0), PI], ["stool", Vector3(3.8, 0, 3.0), PI],
	["tea_set", Vector3(-1.2, 0.92, -1.5), 0.4], ["plant", Vector3(-1.45, 0, 3.35), 0.0], ["plant", Vector3(1.45, 0, 3.35), 1.0], ["cake_stand", Vector3(0.2, 0.92, -1.55), 0.0],
	["hanging_plant", Vector3(-WIDE + 0.45, 2.62, FRONT), 0.0], ["hanging_plant", Vector3(WIDE - 0.45, 2.62, FRONT), 0.7],
]
const LANTERNS := [Vector3(-2.95, 2.62, 3.1), Vector3(2.95, 2.62, 3.1), Vector3(0, 2.70, -0.9)]
## Outside, on the ground: the rows that are picked, the racks to dry them on, and the tree with a cloth under it.
const ROWS_AT := Vector2(9.4, 0.5)
const RACKS := [Vector3(-6.7, 0, 1.9), Vector3(-6.7, 0, -0.1)]
const TREE := Vector2(-8.6, 7.4)


## Cloth, flowers, brass: what's drawn with TownKit's paint.
static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	TownKit.garland(st, Vector3(-WIDE, 2.70, FRONT + 0.16), Vector3(-1.6, 2.70, FRONT + 0.16), 0.16, Vector3.BACK, PINK, rng, 0.16)
	TownKit.garland(st, Vector3(1.6, 2.70, FRONT + 0.16), Vector3(WIDE, 2.70, FRONT + 0.16), 0.16, Vector3.BACK, PINK, rng, 0.16)
	TownKit.climber(st, Vector3(WIDE + 0.10, -0.6, BACK + 0.35), 3.6, Vector3.BACK, Vector3.RIGHT, PINK, rng, 0.9)
	TownKit.climber(st, Vector3(-WIDE - 0.10, -0.6, WALL - 0.3), 3.2, Vector3.BACK, Vector3.LEFT, PINK, rng, 0.8)
	TownKit.kind(st, TownKit.BRASS)        # a teapot on the ridge
	var top := Vector3(0, RIDGE + 0.08, 0)
	Masonry.lathe(st, top, [[0.0, 0.16], [0.05, 0.10], [0.12, 0.05], [0.20, 0.13], [0.27, 0.23], [0.38, 0.27], [0.49, 0.22], [0.56, 0.12], [0.58, 0.14], [0.62, 0.10], [0.66, 0.02], [0.69, 0.04], [0.73, 0.0]], Color("c98d62"), 18)
	TownKit.tube(st, top + Vector3(0.22, 0.32, 0), top + Vector3(0.37, 0.42, 0), 0.055, 0.035, Color("c98d62"))
	TownKit.tube(st, top + Vector3(0.37, 0.42, 0), top + Vector3(0.44, 0.56, 0), 0.035, 0.026, Color("c98d62"))
	var last := top + Vector3(-0.19, 0.46, 0)
	for k in 7:
		var a := lerpf(1.2, 5.1, (k + 1) / 7.0)
		var on := top + Vector3(-0.28 - 0.13 * sin(a * 0.5 + 0.6), 0.36 + 0.13 * cos(a), 0) if k < 6 else top + Vector3(-0.21, 0.26, 0)
		TownKit.tube(st, last, on, 0.022, 0.022, Color("c98d62"))
		last = on
	return st.commit()


## The curtain in the way in: five lengths of cloth with a flower across them, moved by the air (LaneView._wash).
static func curtain() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := 0.585
	for k in 5:
		var x := (k - 2) * 0.60
		for i in 6:
			for j in 20:
				for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var u := (i + q.x) / 6.0
					var v := (j + q.y) / 20.0
					var at := Vector2(x + (u - 0.5) * wide, -v * 0.92)
					st.set_color(Color("e9dcc8") if v > 0.92 else Color("8a8fae"))
					st.set_uv(Vector2(u + k * 1.7, v))
					st.set_normal(Vector3.BACK)
					st.add_vertex(Vector3(at.x, at.y, 0.02 * sin(u * TAU)))
	for part in 2:   # the flower on the middle one, on both sides of the cloth
		for side: float in [-1.0, 1.0]:
			for i in 80:
				for ring in 4:
					for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
						var a := (i + q.x) / 80.0 * TAU
						var far := (ring + q.y) / 4.0 * (0.26 * (0.62 + 0.38 * absf(cos(a * 2.5 + 0.8))) if part == 0 else 0.07)
						var at := Vector2.from_angle(a) * far
						var u := at.x / wide + 0.5
						st.set_color(Color("ffd9e4") if part == 0 else Color("f2c46a"))
						st.set_uv(Vector2(u + 3.4, (0.46 - at.y) / 0.92))
						st.set_normal(Vector3.BACK)
						st.add_vertex(Vector3(at.x, at.y - 0.46, 0.02 * sin(u * TAU) + side * (0.004 + part * 0.003)))
	return st.commit()


## A tray on legs with petals spread over it, in the sun.
static func rack() -> Array:
	var out := []
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.42, 0.42]:
			_put(out, Vector3(0.06, 1.0, 0.06), OAK, Vector3(x, 0.40, z))
	for y: float in [0.42, 0.86]:
		_put(out, Vector3(1.62, 0.03, 0.94), PINE.lightened(0.05), Vector3(0, y, 0))
		for z: float in [-0.46, 0.46]:
			_put(out, Vector3(1.66, 0.09, 0.035), OAK, Vector3(0, y + 0.03, z))
		for x: float in [-0.82, 0.82]:
			_put(out, Vector3(0.035, 0.09, 0.94), OAK, Vector3(x, y + 0.03, 0))
	return out


static func petals() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for y: float in [0.44, 0.88]:
		for k in 150:
			var at := Vector3(rng.randf_range(-0.76, 0.76), y + rng.randf_range(0.0, 0.03), rng.randf_range(-0.41, 0.41))
			var way := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
			TownKit.leaf(st, at, way, (Vector3.UP + way.cross(Vector3.UP) * rng.randf_range(-0.4, 0.4)).normalized(), rng.randf_range(0.07, 0.12), PINK[rng.randi() % 4])
	return st.commit()


## A basket, heaped.
static func basket() -> Array:
	var out := []
	for k in 5:
		out.append([Palette.cyl(0.21 + k * 0.014, 0.20 + k * 0.014, 0.062, Color("b98a55").darkened(0.10 * (k % 2))).mesh, Transform3D(Basis(), Vector3(0, 0.031 + k * 0.06, 0))])
	return out


static func heap() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 60:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.24
		var n := Vector3(cos(a) * r, 0.24, sin(a) * r).normalized()
		TownKit.flower(st, Vector3(cos(a) * r, 0.36 - r * r * 1.6, sin(a) * r), n, rng.randf_range(0.05, 0.08), PINK[rng.randi() % 4])
	return st.commit()


## One bush of the rows: round, clipped, and in flower.
static func bush() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := TreeKit.begin()
	for x: float in [-0.34, 0.0, 0.34]:
		TreeKit.puff(st, rng, Vector3(x, 0.42, rng.randf_range(-0.05, 0.05)), 0.40, Vector3(0, 0.3, 0), Color(0.30, 0.46, 0.27), Color(0.55, 0.74, 0.38), 9, Vector3(1, 0.86, 1))
	return TreeKit.finish(st)


static func blooms() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 34:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1)).normalized()
		TownKit.flower(st, Vector3(rng.randf_range(-0.34, 0.34), 0.42, 0) + n * Vector3(0.44, 0.40, 0.44), n, rng.randf_range(0.055, 0.085), PINK[k % 3])
	return st.commit()


# ---- how one walks there ----

## Where somebody at p goes next on the way to t (both on the floor plan): up the steps, in at the door, round the
## counter, and round the ends of the rows.
static func way(p: Vector2, t: Vector2) -> Vector2:
	var here := _room(p)
	var there := _room(t)
	if here == 2:
		if there == 2 and t.y < -1.0:
			if p.y > -0.95:
				return Vector2(1.6, -0.6) if p.x < 1.3 else Vector2(1.6, -2.3)
			return Vector2(1.6, -2.4) if p.y > -2.1 and t.x < 1.2 else t
		if p.y < -0.95:
			return Vector2(1.6, -2.4) if p.x < 1.3 else Vector2(1.6, -0.6)
		return t if there == 2 else Vector2(0, 1.4)
	if here == 1:
		if there == 1:
			return t
		if absf(p.x) > 1.0:
			return Vector2(0, 1.6)
		return Vector2(0, 0.1) if there == 2 else Vector2(0, 6.9)
	if absf(p.x) < 1.2 and p.y > 3.5 and p.y < 6.6:
		if there > 0:
			return Vector2(0, 3.0)
		if p.y < 6.0:
			return Vector2(0, 6.9)
	var to := t if there == 0 else Vector2(0, 6.3)
	var rows := Rect2(ROWS_AT.x - 2.8, -5.0, 5.0, 9.9)
	if absf(p.x - to.x) > 0.5:
		if rows.has_point(p):
			return Vector2(p.x, 5.3)
		if rows.has_point(to) and p.y > 4.5:
			return Vector2(to.x, 5.3)
	var walls := Rect2(-5.3, -4.5, 10.6, 8.7)
	var board := Rect2(1.6, 4.2, 1.8, 1.4)
	for k in 24:
		if walls.has_point(p.lerp(to, k / 23.0)) or board.has_point(p.lerp(to, k / 23.0)):
			return Vector2(signf(p.x) * 6.0, 6.2) if p.y < 5.8 else Vector2(signf(to.x) * 6.0, 6.2)
	return to


## 2 in the room, 1 on the veranda, 0 outside.
static func _room(p: Vector2) -> int:
	if absf(p.x) > 4.65 or p.y < BACK - 0.2 or p.y > FRONT + 0.2:
		return 0
	return 2 if p.y < WALL else 1
