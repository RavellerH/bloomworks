class_name MushroomHouse
extends RefCounted
## The house in Moonlight Grove, as Gathering builds it: round, under a roof like the cap of a mushroom, with the
## logs beside it that mushrooms are grown on. The people who pick them come when it's dark, with a lantern each.
## The floor is y = 0, and the door is ahead, at +Z.

const R := 3.0                    # from the middle to the wall
const WALL := 2.35
const SIDE := 1.608               # one of the twelve sides, corner to corner
const WIDE := 3.2
const BACK := -3.2
const FRONT := 3.3
const CAP := 4.65                 # how far out the roof comes
const HIGH := 3.05
const ROWS := 13
const PLUM := Color("8f4f56")
const CREAM := Color("ecdfcb")
const OAK := Color("7d563c")
const BARK := Color("6f4e3a")
const DOOR := Color("5f7f78")
const LIT := [Color("8ff0cf"), Color("b9a6ff"), Color("9fdcff")]
const GATE := Vector2(1.5, 14.5)
const TOWN := "Mushrooms\nfrom the Grove"
const LOGS := [Vector3(6.3, 0, 1.2), Vector3(6.3, 0, 4.4)]
const CLUMPS := [Vector2(-7.6, 2.4), Vector2(-6.4, -5.6), Vector2(0.8, -8.4), Vector2(7.2, -5.2), Vector2(8.8, 8.6), Vector2(-5.2, 9.0)]
const THINGS := [Rect2(-3.75, -3.75, 7.5, 7.9), Rect2(-3.1, 3.7, 1.5, 0.75), Rect2(1.75, 4.6, 1.5, 1.0), Rect2(5.2, -0.2, 2.2, 6.0), Rect2(-6.0, 4.0, 2.2, 1.5), Rect2(-8.1, 1.9, 1.0, 1.0), Rect2(-6.9, -6.1, 1.0, 1.0), Rect2(0.3, -8.9, 1.0, 1.0), Rect2(6.7, -5.7, 1.0, 1.0), Rect2(8.3, 8.1, 1.0, 1.0), Rect2(-5.7, 8.5, 1.0, 1.0)]
const TURNS := [Vector2(0, 5.0), Vector2(-3.35, 4.7), Vector2(-4.4, 3.4), Vector2(-4.4, -4.4), Vector2(4.4, -4.4), Vector2(4.5, 3.8), Vector2(4.6, 6.3), Vector2(0.8, 6.4), Vector2(7.9, -0.8), Vector2(7.9, 6.4), Vector2(-3.3, 6.2), Vector2(-6.6, 6.2), Vector2(-6.6, 3.4), Vector2(-8.6, -4.6), Vector2(-5.2, -6.8), Vector2(2.0, -7.2), Vector2(-0.6, -7.2), Vector2(-4.2, 7.8)]
const WHO := [
	[18.8, 4.6, "pick", "a"], [19.4, 5.0, "pick", "a"], [9.0, 23.2, "keep", "o"], [9.5, 18.0, "sort", "a"],
	[14.5, 18.6, "play", "c"], [16.5, 0.8, "rest", "a"],
]
const TALK := [
	["“Were they out all night again?” “Look at the baskets”", "“These want a day on the rack.” “And these?” “These want a frying pan”", "It smells of butter and rain in here"],
	["“You don't pull it. You turn it, like a doorknob”", "“Can I eat the shiny ones?” “No.” “Can I look at them?” “As long as you like”", "“Leave the small ones. They're for next week”"],
	["“Bring the light over here. Look at that!” “Oh, he's a big one”", "“Aren't you scared, out here at night?” “Of what? It's the best-lit wood I know”", "Somebody's humming, out between the trees"],
]
const INSIDE := [
	["wood_stove", Vector3(-1.75, 0, -1.7), 0.75], ["table", Vector3(1.2, 0, -1.55), -0.35], ["stool", Vector3(0.6, 0, -0.75), 0.0], ["stool", Vector3(1.75, 0, -0.45), 0.4], ["rug", Vector3(-0.1, 0.005, 0.35), 0.0],
	["potion_shelf", Vector3(-2.60, 0, 0.0), PI / 2.0], ["barrel", Vector3(-2.05, 0, 1.45), 0.0], ["candle", Vector3(1.75, 0.78, -1.55), 0.0],
]
const LANTERNS := [Vector3(0.3, 3.3, 0.1), Vector3(0.72, 2.32, 3.55)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := ring(true)
	for post: Array in [[1.5, 1.6, 0.1], [4.5, 2.2, -0.06], [6.5, 1.1, 0.12]]:
		var at := _round(post[0] * TAU / 12.0, 3.1)
		TeaHouse._block(out, Vector3(0.19, post[1], 0.19), TeaHouse.OLD, Transform3D(Basis(Vector3.BACK, post[2]), at + Vector3(0, post[1] * 0.5 - 0.15, 0)))
	for k in 3:
		TeaHouse._beam(out, Vector3(-1.4 + k * 0.5, -0.12, -1.2 + k * 0.6), Vector3(0.9 + k * 0.2, -0.10, -0.5 + k * 0.7), 0.13, 0.11, TeaHouse.OLD.darkened(0.1 * (k % 2)))
	return out


static func parts(k: int, _sea: float) -> Array:
	return ring(false) + _frame() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 0.6) / 6.6, 0.0, 1.0)


static func _round(a: float, r: float) -> Vector3:
	return Vector3(sin(a) * r, 0, cos(a) * r)


## The ring of stones under it: those still lying there, or the ones that are put back.
static func ring(kept: bool) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for row in 5:
		for k in 26:
			var a := TAU * (k + 0.5 * (row % 2)) / 26.0
			var stays: bool = rng.randf() < [0.45, 0.94, 1.0, 1.0, 1.0][row]
			var dye := TeaHouse.STONE.darkened(rng.randi_range(0, 3) * 0.06).lerp(Color("9a92b0"), 0.18)
			var turn := rng.randf_range(-0.05, 0.05)
			if stays == kept:
				TeaHouse._block(out, Vector3(0.79, 0.32, 0.44), dye, Transform3D(Basis(Vector3.UP, a + turn), _round(a, 3.22) + Vector3(0, -0.23 - row * 0.32, 0)))
	return out


static func base() -> Array:
	return ring(true)


## Where the roof goes at `t` (0 the top, 1 the edge) and round to `a`: a cap, leaning a little, with a wave in its edge.
static func _cap(t: float, a: float, inside := 0.0) -> Vector3:
	var s := t * 1.70
	var r := (CAP - inside) * sin(s) * (1.0 + (0.022 * sin(a * 3.0 + 0.6) + 0.014 * sin(a * 7.0)) * t)
	return Vector3(sin(a) * r + 0.38 * pow(maxf(cos(s), 0.0), 2.0), 2.52 + (HIGH - inside) * cos(s), cos(a) * r - 0.14 * maxf(cos(s), 0.0))


static func _out(t: float, a: float) -> Vector3:
	return (_cap(t, a + 0.02) - _cap(t, a - 0.02)).cross(_cap(t - 0.01, a) - _cap(t + 0.01, a)).normalized()


## The floor, the posts, and the ribs that the roof lies on.
static func _frame() -> Array:
	var out := []
	for k in 21:
		var z := -2.9 + k * 0.29
		var half := sqrt(maxf(3.06 * 3.06 - z * z, 0.2))
		TeaHouse._put(out, Vector3(snappedf(half * 2.0, 0.02), 0.07, 0.285), TeaHouse.PINE.darkened([0.10, 0.2, 0.14, 0.24][k * 3 % 4]), Vector3(0, -0.035, z))
	TeaHouse._put(out, Vector3(1.5, 0.14, 0.55), TeaHouse.STONE.darkened(0.1), Vector3(0, -0.20, 3.72))
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0
		var foot := _round(a, 3.1)
		TeaHouse._block(out, Vector3(0.20, WALL, 0.22), OAK.darkened(0.05 * (k % 3)), Transform3D(Basis(Vector3.UP, a), foot + Vector3(0, WALL * 0.5, 0)))
		TeaHouse._beam(out, _round(a - TAU / 24.0 - 0.27, 3.1) + Vector3(0, WALL + 0.06, 0), _round(a - TAU / 24.0 + 0.27, 3.1) + Vector3(0, WALL + 0.06, 0), 0.20, 0.17, OAK)
		var last := _cap(1.0, a, 0.24)
		for j in 7:
			var next := _cap(1.0 - (j + 1) * 0.135, a, 0.24)
			TeaHouse._beam(out, last, next, 0.09, 0.12, OAK.lightened(0.03))
			last = next
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.13, 2.05, 0.26), OAK.darkened(0.1), Vector3(s * 0.56, 1.025, R - 0.02))
	TeaHouse._put(out, Vector3(1.3, 0.13, 0.28), OAK.darkened(0.1), Vector3(0, 2.11, R - 0.02))
	return out


static func _shell() -> Array:
	var out := []
	for k in 12:
		var a := k * TAU / 12.0
		var turn := Basis(Vector3.UP, a)
		var at := func(x: float, y: float, z: float) -> Vector3: return turn * Vector3(x, y, R + z)
		if k == 0:
			for s: float in [-1.0, 1.0]:
				TeaHouse._put(out, Vector3(0.17, 2.3, 0.13), CREAM, Vector3(s * 0.70, 1.15, R))
			TeaHouse._put(out, Vector3(1.3, 0.16, 0.13), CREAM, Vector3(0, 2.24, R))
			continue
		TeaHouse._block(out, Vector3(1.46, 1.62, 0.14), CREAM.darkened(0.02 * (k % 3)), Transform3D(turn, at.call(0, 1.52, 0)))
		for j in 5:                                                             # boards below, where it gets splashed
			TeaHouse._block(out, Vector3(0.285, 0.72 + 0.03 * ((j * 3 + k) % 3), 0.19), OAK.lightened(0.06).darkened(0.06 * ((j + k) % 3)), Transform3D(turn, at.call((j - 2) * 0.291, 0.36, 0)))
		TeaHouse._block(out, Vector3(1.46, 0.07, 0.25), OAK, Transform3D(turn, at.call(0, 0.79, 0)))
		if k in WINDOWS:
			for face: float in [-0.10, 0.10]:
				for j in 14:
					var b := TAU * j / 14.0
					TeaHouse._block(out, Vector3(0.10, 0.175, 0.07), OAK.lightened(0.08).darkened(0.05 * (j % 3)), Transform3D(turn * Basis(Vector3.BACK, b), at.call(cos(b) * 0.38, 1.56 + sin(b) * 0.38, face)))
				TeaHouse._block(out, Vector3(0.04, 0.70, 0.04), OAK, Transform3D(turn, at.call(0, 1.56, face)))
				TeaHouse._block(out, Vector3(0.70, 0.04, 0.04), OAK, Transform3D(turn, at.call(0, 1.56, face)))
	for row in ROWS:
		for q in 4:
			out.append(_shingles(row, q))
	for q in 6:
		out.append(_gills(q))
	for spot: Array in [[0.02, 0.0, 0.62], [0.30, 0.4, 0.40], [0.34, 2.3, 0.50], [0.32, 4.4, 0.44], [0.56, 1.35, 0.42], [0.60, 3.2, 0.36], [0.55, 5.4, 0.50], [0.62, 0.05, 0.40], [0.80, 0.75, 0.30], [0.78, 2.2, 0.34], [0.82, 4.0, 0.30], [0.80, 5.0, 0.26], [0.47, 0.95, 0.24], [0.70, 5.95, 0.24]]:
		out.append(_spot(spot[0], spot[1], spot[2]))
	for k in 4:                                                                 # the door, standing open
		TeaHouse._block(out, Vector3(0.05, 1.98, 0.245), DOOR.darkened([0.0, 0.07, 0.03][k % 3]), Transform3D(Basis(), Vector3(-0.52, 1.01, R + 0.26 + k * 0.25)))
	for y: float in [0.4, 1.65]:
		TeaHouse._put(out, Vector3(0.03, 0.11, 0.96), OAK, Vector3(-0.48, y, R + 0.63))
	for row in 6:                                                               # a chimney, not quite straight
		TeaHouse._block(out, Vector3(0.56, 0.31, 0.56), TeaHouse.STONE.darkened([0.08, 0.16, 0.12][row % 3]), Transform3D(Basis(Vector3.UP, 0.75 + 0.06 * (row % 2)), Vector3(-1.68 - row * 0.02, 4.55 + row * 0.31, -1.62)))
	TeaHouse._block(out, Vector3(0.70, 0.09, 0.70), TeaHouse.STONE.darkened(0.22), Transform3D(Basis(Vector3.UP, 0.75), Vector3(-1.80, 6.29, -1.62)))
	return out


const WINDOWS := [2, 4, 7, 11]


static func _shingles(row: int, quarter: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = row * 17 + quarter * 5 + 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := 0.04 + row * 0.075
	var low := top + 0.075
	var mid := _cap((top + low) * 0.5, (quarter + 0.5) * PI / 2.0)
	var many := maxi(roundi(PI / 2.0 * CAP * sin(low * 1.70) / 0.36), 2)
	for k in many:
		var a := (quarter + (k + 0.5 * (row % 2)) / many) * PI / 2.0
		var wide := PI / 4.0 / many * 0.96
		var under := low + 0.022 + rng.randf_range(-0.006, 0.010)
		var lift := 0.075 + rng.randf_range(0.0, 0.02)
		var n := _out((top + low) * 0.5, a)
		var p := []
		for c: Array in [[top - 0.01, -1.0, 0.012], [top - 0.01, 1.0, 0.012], [under - 0.012, 1.0, lift], [under, 0.45, lift + 0.012], [under, -0.45, lift + 0.012], [under - 0.012, -1.0, lift]]:
			p.append(_cap(c[0], a + wide * c[1]) + n * c[2] - mid)
		var dye := Palette._tone(PLUM.darkened(rng.randf_range(0.0, 0.24)).lerp(Color("b87a62"), rng.randf() * 0.35), 1)
		var o := rng.randf() * 3.0
		var uvs := [Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0.18, 0.5), Vector2(0.08, 0.52), Vector2(-0.08, 0.52), Vector2(-0.18, 0.5)].map(func(u: Vector2) -> Vector2: return u + Vector2(o, o))
		Palette._facet(st, p, p.map(func(_v: Vector3) -> Vector3: return n), uvs, dye)
		var drop := n * -0.045
		var way := _cap(low, a) - _cap(top, a)
		for e: Array in [[2, 3, way], [3, 4, way], [4, 5, way], [1, 2, p[1] - p[0]], [5, 0, p[0] - p[1]]]:
			var out: Vector3 = (e[2] as Vector3).normalized()
			Palette._facet(st, [p[e[0]], p[e[1]], p[e[1]] + drop, p[e[0]] + drop], [out, out, out, out], [Vector2(o, 0), Vector2(o + 0.2, 0), Vector2(o + 0.2, 0.05), Vector2(o, 0.05)], dye.darkened(0.14))
	st.index()
	st.set_material(Palette.craft())
	return [st.commit(), Transform3D(Basis(), mid)]


## What one sees from below: pale, and folded like the underside of a mushroom.
static func _gills(q: int) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := _cap(0.6, (q + 0.5) * TAU / 6.0, 0.2)
	var pale := Palette._tone(Color("e6d5bf"), 0)
	var folds := 9
	for k in folds:
		var a := (q + k / float(folds)) * TAU / 6.0
		var b := (q + (k + 1.0) / folds) * TAU / 6.0
		for j in 10:
			var t := 0.03 + j * 0.097
			var u := t + 0.097
			var p := [_cap(t, a, 0.10) - mid, _cap(t, b, 0.10) - mid, _cap(u, b, 0.10) - mid, _cap(u, a, 0.10) - mid]
			var n := -_out((t + u) * 0.5, (a + b) * 0.5)
			Palette._facet(st, p, [n, n, n, n], [Vector2(0, t * 4.0), Vector2(0.3, t * 4.0), Vector2(0.3, u * 4.0), Vector2(0, u * 4.0)], pale)
			var fold := [p[0], p[3], _cap(u, a, 0.10) - _out(u, a) * 0.11 - mid, _cap(t, a, 0.10) - _out(t, a) * 0.11 - mid]
			var side: Vector3 = (p[1] - p[0]).normalized()
			for s: float in [-1.0, 1.0]:
				Palette._facet(st, fold, [side * s, side * s, side * s, side * s], [Vector2(0, t), Vector2(0, u), Vector2(0.1, u), Vector2(0.1, t)], pale.darkened(0.05))
	st.index()
	st.set_material(Palette.craft())
	return [st.commit(), Transform3D(Basis(), mid)]


## A pale spot on the cap.
static func _spot(t: float, a: float, r: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := _out(maxf(t, 0.03), a)
	var mid := _cap(t, a)
	var east := n.cross(Vector3.BACK if absf(n.z) < 0.8 else Vector3.RIGHT).normalized()
	var south := east.cross(n)
	var at := func(ring_: int, k: int) -> Vector3:
		var b := TAU * k / 18.0
		var f := ring_ / 5.0
		var out: Vector3 = (east * cos(b) + south * sin(b)) * r * f * (1.0 + 0.09 * sin(b * 3.0 + a) + 0.05 * sin(b * 5.0))
		var far := r * f
		return out + n * (0.10 + 0.10 * sqrt(maxf(1.0 - f * f, 0.0)) - (0.10 if ring_ == 5 else 0.0) - far * far / 8.2)
	var dye := Palette._tone(Color("f2e6d0"), 0)
	for j in 5:
		for k in 18:
			var p := [at.call(j, k), at.call(j, k + 1), at.call(j + 1, k + 1), at.call(j + 1, k)]
			var ns := p.map(func(v: Vector3) -> Vector3: return (n + (v - n * v.dot(n)) / r * (0.75 if j < 4 else 1.3)).normalized())
			Palette._facet(st, p.slice(1) if j == 0 else p, ns.slice(1) if j == 0 else ns, p.map(func(v: Vector3) -> Vector2: return Vector2(v.x, v.z)).slice(1 if j == 0 else 0), dye)
	st.index()
	st.set_material(Palette.craft())
	return [st.commit(), Transform3D(Basis(), mid)]


static func panes() -> Array:
	var out := []
	for k: int in WINDOWS:
		var a := k * TAU / 12.0
		for face: float in [-0.076, 0.076]:
			out.append([Basis(Vector3.UP, a) * Vector3(0, 1.56, R + face), a, Vector2(0.72, 0.72), true])
	return out


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	for k in 6:
		v._solid(house, Vector3(1.66, 1.5, 6.5), Transform3D(Basis(Vector3.UP, k * PI / 6.0), Vector3(0, -0.75, 0)))
	v._solid(house, Vector3(1.5, 0.2, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, -0.21, 3.72)))
	for k in 12:
		var turn := Basis(Vector3.UP, k * TAU / 12.0)
		if k > 0:
			v._solid(house, Vector3(1.66, 2.5, 0.22), Transform3D(turn, turn * Vector3(0, 1.25, R)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.32, 2.5, 0.24), Transform3D(Basis(), Vector3(s * 0.66, 1.25, R)))
	if not walls:
		return
	v._solid(house, Vector3(0.12, 2.0, 1.0), Transform3D(Basis(), Vector3(-0.54, 1.0, R + 0.64)))
	for k in 12:
		var a := k * TAU / 12.0
		for j in 4:
			var p := _cap(0.12 + j * 0.25, a)
			var q := _cap(0.12 + (j + 1) * 0.25 - (0.03 if j == 3 else 0.0), a)
			var n := _out(0.12 + (j + 0.5) * 0.25, a)
			var down := (q - p).normalized()
			v._solid(house, Vector3(Vector2(q.x, q.z).length() * 0.53, 0.14, p.distance_to(q)), Transform3D(Basis(n.cross(down), n, down), (p + q) * 0.5))


# ---- what's put into it ----

## One mushroom: a stalk, and a cap with a pale underside.
static func _shroom(st: SurfaceTool, at: Vector3, up: Vector3, tall: float, wide: float, dye: Color, lit := true) -> void:
	TownKit.kind(st, TownKit.MATTE)
	var head := at + up * tall
	TownKit.tube(st, at - up * 0.02, head, wide * 0.20, wide * 0.13, Color("f1e6d6"), 7)
	var u := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var w := u.cross(up)
	var p := func(j: int, k: int) -> Vector3:
		var s := j * 0.45
		var b := TAU * k / 12.0
		return (u * cos(b) + w * sin(b)) * wide * sin(s) + up * wide * 0.72 * cos(s)
	for k in 12:
		for j in 4:
			TownKit.kind(st, TownKit.GLOW if lit else TownKit.MATTE)
			var four := [p.call(j, k), p.call(j, k + 1), p.call(j + 1, k + 1), p.call(j + 1, k)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal((four[i] as Vector3).normalized())
				st.set_color(dye.darkened(0.10 * (3 - j)) if lit else dye.darkened(0.05 * j))
				st.add_vertex(head + four[i])
		TownKit.kind(st, TownKit.MATTE)
		TownKit.tri(st, head - up * wide * 0.02, head + p.call(4, k), head + p.call(4, k + 1), -up, Color("e9d8c4").darkened(0.06 * (k % 2)))


static func _clump(seed_: int, many: int, spread: float, big: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for k in many:
		var a := k * 2.4 + rng.randf() * 0.5
		var r := spread * sqrt((k + 0.3) / many)
		var size := big * rng.randf_range(0.55, 1.1) * (1.15 - 0.5 * r / spread)
		_shroom(st, Vector3(cos(a) * r, -0.03, sin(a) * r), Vector3(cos(a) * 0.22, 1, sin(a) * 0.22).normalized(), size * 2.1, size, LIT[(seed_ + k / 4) % 3])
	return st.commit()


static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	TownKit.garland(st, Vector3(-0.75, 2.30, R + 0.14), Vector3(0.75, 2.30, R + 0.14), 0.10, Vector3.BACK, [Color("b9a6ff"), Color("fff0f4"), Color("8ff0cf")], rng, 0.15)
	TownKit.kind(st, TownKit.MATTE)
	TownKit.tube(st, Vector3(-1.75, 1.8, -1.7), Vector3(-1.70, 4.9, -1.65), 0.07, 0.07, Color("4b4854"), 10)
	for s: Array in [[Vector3(-2.2, 2.62, 1.6), Vector3(1.9, 2.62, 2.0)], [Vector3(-2.7, 2.62, 0.6), Vector3(2.7, 2.62, 0.7)], [Vector3(-0.8, 2.62, -2.7), Vector3(2.7, 2.62, -0.5)]]:
		var last: Vector3 = s[0]                                                  # threaded on strings, to dry
		for k in range(1, 15):
			var next: Vector3 = (s[0] as Vector3).lerp(s[1], k / 14.0) - Vector3(0, 0.30 * sin(PI * k / 14.0), 0)
			TownKit.tube(st, last, next, 0.006, 0.006, Color("c9b28e"), 4)
			if k < 14:
				_shroom(st, next - Vector3(0, 0.10, 0), Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)).normalized(), 0.05, rng.randf_range(0.045, 0.07), [Color("b98a62"), Color("d8b98e"), Color("9a6a52")][k % 3], false)
			last = next
	return st.commit()


static func gift() -> Array:
	return [TeaHouse.basket(), _heap()]


static func _heap() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 22:
		var a := k * 2.4
		var r := 0.21 * sqrt((k + 0.2) / 22.0)
		_shroom(st, Vector3(cos(a) * r, 0.27 - r * 0.25, sin(a) * r), Vector3(cos(a) * r * 3.0, 1, sin(a) * r * 3.0).normalized(), 0.06, rng.randf_range(0.045, 0.075), [Color("c79a6c"), Color("e8cfa6"), Color("a5705a"), Color("8ff0cf")][k % 4], k % 4 == 3)
	return st.commit()


## Logs leaning on a rail from both sides, for mushrooms to grow on.
static func _logs() -> Array:
	var out := []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for z: float in [-1.25, 1.25]:
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, Vector3(s * 0.22, -0.25, z), Vector3(-s * 0.05, 1.12, z), 0.07, 0.07, OAK)
	FireHut._log(out, Vector3(0, 1.0, -1.45), Vector3(0, 1.0, 1.45), 0.05, OAK)
	for k in 9:
		var s := 1.0 if k % 2 else -1.0
		var z := -1.08 + k * 0.27
		var a := Vector3(s * 0.72, -0.12, z)
		var b := Vector3(-s * 0.05, 1.22, z + rng.randf_range(-0.05, 0.05))
		var thick := rng.randf_range(0.085, 0.115)
		FireHut._log(out, a, b, thick, BARK.darkened(rng.randf_range(0.0, 0.2)))
		var n := Vector3(s * 0.87, 0.49, 0).normalized()
		for j in 4:
			var at := a.lerp(b, 0.22 + j * 0.18 + rng.randf_range(-0.05, 0.05)) + n * thick * 0.9 + Vector3(0, 0, rng.randf_range(-0.05, 0.05))
			_shroom(st, at, (n + Vector3(0, 0.9, 0)).normalized(), 0.055, rng.randf_range(0.045, 0.085), LIT[(k + j / 2) % 3] if (k + j) % 3 else Color("c79a6c"), (k + j) % 3 > 0)
	return [out, st.commit()]


static func furnish(v: GatheringView, house: Node3D, _sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	for at: Vector3 in LOGS:
		var node := Node3D.new()
		node.position = GatheringView._ground(house, at.x, at.z)
		house.add_child(node)
		var made := _logs()
		node.add_child(v._joined(made[0]))
		v._thing(node, made[1], paint, Vector3.ZERO, 90.0)
		v._solid(house, Vector3(1.5, 1.4, 2.8), Transform3D(Basis(), node.position + Vector3(0, 0.6, 0)))
	for k in CLUMPS.size():
		v._thing(house, _clump(k + 3, 9, 0.42, 0.13), paint, GatheringView._ground(house, CLUMPS[k].x, CLUMPS[k].y), 110.0)
	for k in 7:                                                                 # small ones by the way in
		var s := 1.0 if k % 2 else -1.0
		v._thing(house, _clump(k + 20, 4, 0.16, 0.06), paint, GatheringView._ground(house, s * (1.15 + 0.12 * (k % 3)), 4.6 + k * 1.2), 60.0)
	var rack := Node3D.new()
	rack.position = GatheringView._ground(house, -4.9, 4.75)
	house.add_child(rack)
	rack.add_child(v._joined(TeaHouse.rack()))
	v._thing(rack, _spread(), paint, Vector3.ZERO, 45.0)
	v._solid(house, Vector3(1.7, 1.0, 1.0), Transform3D(Basis(), rack.position + Vector3(0, 0.45, 0)))
	for at: Vector3 in [Vector3(-3.55, 0, 5.3), Vector3(5.0, 0, 5.9), Vector3(4.6, 0, 2.6)]:
		var basket := Node3D.new()
		basket.position = GatheringView._ground(house, at.x, at.z)
		house.add_child(basket)
		basket.add_child(v._joined(TeaHouse.basket()))
		v._thing(basket, _heap(), paint, Vector3.ZERO, 45.0)
	var bench := DecorView.build_item("bench")
	bench.transform = Transform3D(Basis(Vector3.UP, -0.52), GatheringView._ground(house, -2.35, 4.15))
	house.add_child(bench)
	v._seat(bench, "bench")
	for at: Vector3 in [Vector3(-1.9, 0, 9.4), Vector3(4.5, 0, 7.4)]:             # a light on a post, either side
		var foot := GatheringView._ground(house, at.x, at.z)
		var post := []
		FireHut._log(post, foot - Vector3(0, 0.3, 0), foot + Vector3(0.05, 2.1, 0), 0.06, OAK)
		TeaHouse._beam(post, foot + Vector3(-0.1, 1.98, 0), foot + Vector3(0.52, 2.08, 0), 0.06, 0.07, OAK)
		house.add_child(v._joined(post))
		house.add_child(ShopInteriors.lantern(foot + Vector3(0.44, 2.02, 0), 0.75))
		house.add_child(glim(foot + Vector3(0.44, 1.7, 0), 5.0, 0.8))
	for at: Vector3 in [Vector3(6.2, 1.3, 2.8), Vector3(-6.9, 0.8, -1.6)]:
		var light := OmniLight3D.new()
		light.light_color = Color("8fe8d8")
		light.omni_range = 7.0
		light.light_energy = 0.7
		light.position = at
		light.distance_fade_enabled = true
		light.distance_fade_begin = 50.0
		light.distance_fade_length = 20.0
		house.add_child(light)
	for at: Vector3 in [Vector3(0.9, 0.78, -1.45), Vector3(1.35, 0.78, -1.85)]:
		house.add_child(ShopInteriors.furnish((load("res://assets/sites/snack_soup.glb") as PackedScene).instantiate(), Transform3D(Basis(), at), 1))
	house.add_child(v._steam(Vector3(0.9, 0.92, -1.45), 0.02, 4, 0.2))
	v._touch(house, "cap.soup", Vector3(0.9, 0.5, 0.8), Vector3(1.1, 0.98, -1.6))
	house.add_child(v._steam(Vector3(-1.8, 6.4, -1.62), 0.09, 24, 1.4))


## The light that a lantern gives, once it's dark.
static func glim(at: Vector3, far: float, strong: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = Color("ffb870")
	light.omni_range = far
	light.light_energy = strong
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	light.distance_fade_length = 20.0
	return light


## Cut, and laid out on the rack.
static func _spread() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for y: float in [0.44, 0.88]:
		for x in 11:
			for z in 6:
				_shroom(st, Vector3((x - 5) * 0.142 + rng.randf_range(-0.02, 0.02), y + 0.01, (z - 2.5) * 0.142), Vector3(rng.randf_range(-0.2, 0.2), 1, rng.randf_range(-0.2, 0.2)).normalized(), 0.02, rng.randf_range(0.045, 0.062), [Color("c79a6c"), Color("e0c096"), Color("a5705a")][rng.randi() % 3], false)
	return st.commit()


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way: Vector3, what: String) -> Array: return [g * GatheringView._ground(house, x, z), g.basis * way, what]
	var on := func(x: float, z: float, way: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way, what]
	var pick := []
	for c: Vector2 in CLUMPS:
		var by := c + (Vector2(0, 3.0) - c).normalized() * 0.95
		pick.append(out.call(by.x, by.y, Vector3(c.x - by.x, 0, c.y - by.y), "kneel"))
	pick.append(out.call(4.7, 1.0, Vector3(1, 0, 0), "kneel"))
	pick.append(out.call(-3.0, 6.3, Vector3(-0.6, 0, -0.6), "idle"))
	return {
		"pick": pick,
		"keep": [on.call(-1.0, -0.9, Vector3(-0.7, 0, -0.7), "idle"), on.call(-1.75, 0.0, Vector3(-1, 0, 0), "idle"), on.call(0.3, 0.6, Vector3(0.1, 0, 1), "talk"), out.call(-4.9, 3.75, Vector3(0, 0, 1), "idle")],
		"sort": [out.call(-4.9, 5.85, Vector3(0, 0, -1), "idle"), out.call(-3.55, 6.2, Vector3(0, 0, -1), "kneel"), out.call(4.7, 3.6, Vector3(1, 0, 0), "idle"), out.call(4.7, 1.0, Vector3(1, 0, 0.1), "kneel")],
		"play": [out.call(1.9, 7.6, Vector3(-0.9, 0, 0.2), "kneel"), out.call(5.0, 6.75, Vector3(0, 0, -1), "kneel"), out.call(-6.75, 2.45, Vector3(-1, 0, 0), "kneel"), out.call(0.4, 10.5, Vector3(0.1, 0, 1), "idle")],
		"rest": [out.call(-2.62, 4.55, Vector3(-0.5, 0, 0.87), "sit"), out.call(-2.02, 4.90, Vector3(-0.5, 0, 0.87), "sit"), out.call(0.9, 7.2, Vector3(-0.6, 0, -0.6), "talk"), out.call(3.6, 6.6, Vector3(0.7, 0, -0.5), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return Vector2(p.x, p.z).length() < 4.7 or open and (Rect2(4.6, -0.6, 3.6, 7.0).has_point(Vector2(p.x, p.z)) or Rect2(-6.2, 3.4, 8.6, 3.4).has_point(Vector2(p.x, p.z)) or absf(p.x) < 1.5 and p.z > 0.0 and p.z < 13.0 or CLUMPS.any(func(c: Vector2) -> bool: return c.distance_to(Vector2(p.x, p.z)) < 1.2))


static func way(p: Vector2, t: Vector2) -> Vector2:
	var here := p.length() < R + 0.05
	var there := t.length() < R
	if here and there:
		return t
	if here:
		return Vector2(0.06, 4.95) if absf(p.x - 0.06) < 0.3 else Vector2(0.06, 1.7)
	if absf(p.x) < 0.55 and p.y > 0.0 and p.y < (5.05 if there else 4.4):
		return Vector2(0.06, 1.7) if there else Vector2(0.06, 4.95)
	return Gathering.around("cap", p, Vector2(0.06, 4.9) if there else t, THINGS, TURNS)
