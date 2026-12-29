class_name WeaveHall
extends RefCounted
## The weaving hall in the Verdant Bamboo, as Gathering builds it: open in front, with mats for walls, a round window at
## the back and a roof of split canes that turns up at its ends. In the yard before it (+Z) the water tips a cane over,
## chimes hang over the path, and the lanterns that she weaves hang on a line. The floor is y = 0.

const WIDE := 4.3
const BACK := -2.6
const FRONT := 2.6
const RIDGE := 4.75
const DROP := 2.2
const HANG := 3.75                # how far the roof comes down, before and behind
const LONG := 5.35
const CELL := 0.155
const CANE := Color("c9ad62")
const FRESH := Color("8fa653")
const DARK := Color("6a4f36")
const FLOOR := Color("c7aa78")
const EYE := Vector2(1.55, 0.98)  # the round window: how high, and how big
const LOOM := Vector3(2.35, 0, 0.2)
const ARCH := 8.4
const BASIN := Vector2(5.9, 6.3)
const RACK := Vector2(-6.3, 4.9)
const LINE := [Vector2(-5.6, 10.6), Vector2(5.6, 10.6)]
const SEAT := Vector2(2.6, 12.4)
const DYES := [Color("ffd59a"), Color("ffb7a8"), Color("cfe3a6"), Color("fff0cf"), Color("f7c0d6"), Color("bfe0e6")]
const SHAPES := [Vector3(1, 1, 1), Vector3(0.80, 1.18, 0.80), Vector3(1.12, 0.78, 1.12), Vector3(0.9, 0.9, 0.9)]
const GATE := Vector2(-10.5, 7.4)
const TOWN := "Lanterns\nfrom the bamboo"
const THINGS := [Rect2(-4.7, -3.0, 0.8, 6.0), Rect2(3.9, -3.0, 0.8, 6.0), Rect2(-4.7, -3.0, 9.4, 0.8), Rect2(-4.7, 2.15, 3.35, 0.95), Rect2(1.35, 2.15, 3.35, 0.95),
	Rect2(-4.3, -2.3, 1.45, 2.2), Rect2(1.75, -0.4, 1.2, 1.2), Rect2(2.6, -2.4, 1.5, 0.9),
	Rect2(-1.75, 8.05, 0.7, 0.7), Rect2(1.05, 8.05, 0.7, 0.7), Rect2(5.0, 5.4, 1.8, 1.8), Rect2(-7.8, 4.2, 3.0, 1.4),
	Rect2(-5.95, 10.25, 0.7, 0.7), Rect2(5.25, 10.25, 0.7, 0.7), Rect2(1.4, 12.12, 2.4, 0.2), Rect2(-3.4, 4.0, 1.7, 0.75)]
const TURNS := [Vector2(0, 1.8), Vector2(0, 3.5), Vector2(0, 4.9), Vector2(-2.6, 0.6), Vector2(-2.6, 1.8), Vector2(1.4, -0.9), Vector2(1.4, 1.3), Vector2(3.4, 1.3), Vector2(3.4, -0.9), Vector2(0, -1.7),
	Vector2(0, 7.6), Vector2(0, 9.2), Vector2(-2.2, 7.6), Vector2(-2.2, 9.2), Vector2(2.2, 7.6), Vector2(2.2, 9.2), Vector2(4.6, 5.0), Vector2(4.6, 7.6), Vector2(7.2, 7.6), Vector2(7.2, 5.0), Vector2(-1.3, 5.1), Vector2(-3.8, 5.1), Vector2(-3.8, 3.5),
	Vector2(-4.4, 3.7), Vector2(-4.4, 6.0), Vector2(-8.2, 6.0), Vector2(-8.2, 3.8), Vector2(-6.4, 9.8), Vector2(-6.4, 11.4), Vector2(-4.8, 11.4), Vector2(-4.8, 9.8), Vector2(6.4, 9.8), Vector2(6.4, 11.4), Vector2(4.8, 11.4), Vector2(4.8, 9.8), Vector2(1.0, 11.7), Vector2(4.2, 11.7), Vector2(1.0, 12.8), Vector2(4.2, 12.8)]
const WHO := [
	[7.4, 21.2, "keep", "o"], [8.0, 17.4, "weave", "a"], [8.4, 18.0, "weave", "a"],
	[8.8, 16.8, "split", "a"], [14.0, 18.8, "play", "c"], [16.6, 21.4, "rest", "o"],
]
const TALK := [
	["“Over, under, over.” “I know.” “I was talking to myself”", "“This one's gone crooked.” “Then it's a bowl for crooked things”", "Knock, goes the cane in the water. Nobody looks up", "“Green ones today. They bend better before the sun gets at them”"],
	["“You can see right out to the sea, if you sit at the end”", "“How long did that take you?” “Two cups of tea”", "“Who rang the chimes?” “The wind.” “The wind doesn't giggle”", "“Hold your finger there. No, there. Don't let go till I say”"],
	["“Put another lantern up. There's room on the line”", "“Listen. You can hear them growing.” “That's the wind.” “It's both”", "The mats are rolled up, and somebody's sweeping the floor for tomorrow"],
]
const INSIDE := [
	["rug", Vector3(-0.6, 0.005, -0.5), 0.0], ["tea_set", Vector3(3.3, 0.45, -1.95), 0.4], ["plant", Vector3(-3.75, 0, 1.6), 0.0],
]
const LANTERNS := [Vector3(-2.2, 2.75, 0.3), Vector3(2.35, 2.75, 1.4)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := TeaHouse.stones(true, WIDE - 0.3, BACK + 0.25, FRONT - 0.25)
	for post: Array in [[Vector3(-WIDE, -0.3, BACK), 1.9, 0.05], [Vector3(WIDE, -0.3, BACK), 1.2, -0.09], [Vector3(1.5, -0.3, FRONT - 0.2), 0.8, 0.12]]:
		out.append([Palette.cyl_shape(0.11, 0.12, post[1], TeaHouse.OLD), Transform3D(Basis(Vector3.BACK, post[2]), post[0] + Vector3(0, post[1] * 0.5, 0))])
	for k in 4:
		FireHut._log(out, Vector3(-2.4 + k * 0.7, -0.26, -1.4 + 0.3 * k), Vector3(0.4 + k * 0.6, -0.22, 0.2 + 0.5 * (k % 3)), 0.055, TeaHouse.OLD.lightened(0.05 * (k % 2)))
	return out


static func parts(k: int, _sea: float) -> Array:
	return TeaHouse.stones(false, WIDE - 0.3, BACK + 0.25, FRONT - 0.25) + _frame() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 0.8) / 5.8, 0.0, 1.0)


## The underside of the roof: steep below the ridge, nearly flat at the eaves, and turned up at both ends.
static func _top(x: float, z: float) -> float:
	var d := clampf(absf(z) / HANG, 0.0, 1.0)
	return RIDGE - DROP * (1.0 - pow(1.0 - d, 1.5)) + 0.55 * pow(absf(x) / LONG, 3.0)


static func _begun() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## A cane with its joints.
static func _cane(st: SurfaceTool, a: Vector3, b: Vector3, r: float, dye: Color, sides := 9, step := 0.42) -> void:
	var paint := Palette._tone(dye, 0)
	var joint := Palette._tone(dye.darkened(0.28), 0)
	var long := a.distance_to(b)
	var way := (b - a) / long
	ReedHouse._stalk(st, a, b, r, r * 0.97, paint, sides)
	var at := step * 0.6
	while at < long - 0.03:
		ReedHouse._stalk(st, a + way * (at - 0.012), a + way * (at + 0.012), r * 1.10, r * 1.10, joint, sides)
		at += step


## The same, as a piece that can fly in.
static func _pole(out: Array, a: Vector3, b: Vector3, r: float, dye: Color) -> void:
	var st := _begun()
	var half := (b - a) * 0.5
	_cane(st, -half, half, r, dye)
	for end: float in [-1.0, 1.0]:                                            # cut across, and hollow
		var n := half.normalized() * end
		var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.BACK).normalized()
		var v := n.cross(u)
		for k in 9:
			var p := u * cos(TAU * k / 9.0) + v * sin(TAU * k / 9.0)
			var q := u * cos(TAU * (k + 1) / 9.0) + v * sin(TAU * (k + 1) / 9.0)
			Palette._facet(st, [half * end, half * end + p * r, half * end + q * r], [n, n, n], [Vector2.ZERO, Vector2(0.1, 0), Vector2(0, 0.1)], Palette._tone(dye.darkened(0.45), 0))
	out.append([ReedHouse._closed(st), Transform3D(Basis(), (a + b) * 0.5)])


## Rope, wound round a joint.
static func _bound(out: Array, at: Vector3, r: float) -> void:
	for k in 3:
		out.append([Palette.cyl_shape(r, r, 0.035, DARK.lightened(0.05 * k)), Transform3D(Basis(), at + Vector3(0, (k - 1) * 0.038, 0))])


static func _frame() -> Array:
	var out := []
	for k in 19:
		TeaHouse._put(out, Vector3(8.85, 0.07, 0.268), FLOOR.darkened([0.0, 0.07, 0.03, 0.11][k * 3 % 4]), Vector3(0, -0.035, BACK + 0.13 + k * 0.275))
	for k in 3:
		TeaHouse._put(out, Vector3(2.5, 0.10, 0.42), TeaHouse.STONE.darkened(0.04 + 0.05 * (k % 2)), Vector3(0, -0.22 - k * 0.2, FRONT + 0.36 + k * 0.38))
	for x: float in [-WIDE, -1.5, 1.5, WIDE]:
		for z: float in [BACK, FRONT - 0.2]:
			var top := _top(x, z) - 0.10
			_pole(out, Vector3(x, 0, z), Vector3(x, top, z), 0.115, CANE)
			_bound(out, Vector3(x, 2.52, z), 0.132)
			if z > 0.0:
				for s: float in [-1.0, 1.0]:
					if absf(x + s * 0.5) < WIDE:
						_pole(out, Vector3(x, 2.05, z), Vector3(x + s * 0.55, 2.55, z), 0.042, CANE.darkened(0.08))
	for z: float in [BACK, FRONT - 0.2]:
		_pole(out, Vector3(-WIDE - 0.35, 2.58, z), Vector3(WIDE + 0.35, 2.58, z), 0.085, CANE.darkened(0.05))
	for x: float in [-WIDE, WIDE]:
		_pole(out, Vector3(x, 2.50, BACK - 0.25), Vector3(x, 2.50, FRONT + 0.1), 0.08, CANE.darkened(0.05))
		_pole(out, Vector3(x, 2.5, 0), Vector3(x, _top(x, 0) - 0.12, 0), 0.08, CANE)
	for x: float in [-1.5, 1.5]:
		_pole(out, Vector3(x, 2.66, BACK), Vector3(x, 2.66, FRONT - 0.2), 0.075, CANE.darkened(0.05))
		_pole(out, Vector3(x, 2.66, 0), Vector3(x, _top(x, 0) - 0.12, 0), 0.07, CANE)
	for k in 6:                                                              # the ridge, bending up at its ends
		var a := lerpf(-LONG + 0.2, LONG - 0.2, k / 6.0)
		var b := lerpf(-LONG + 0.2, LONG - 0.2, (k + 1) / 6.0)
		_pole(out, Vector3(a, _top(a, 0) - 0.10, 0), Vector3(b, _top(b, 0) - 0.10, 0), 0.075, CANE.darkened(0.08))
	for k in 9:                                                              # rafters, bent
		var x := (k - 4) * 1.24
		for s: float in [-1.0, 1.0]:
			var st := _begun()
			var mid := Vector3(x, 3.4, s * 1.8)
			for j in 5:
				var z0 := s * HANG * 0.97 * j / 5.0
				var z1 := s * HANG * 0.97 * (j + 1) / 5.0
				_cane(st, Vector3(x, _top(x, z0) - 0.06, z0) - mid, Vector3(x, _top(x, z1) - 0.06, z1) - mid, 0.038, CANE.darkened(0.05), 7, 9.0)
			out.append([ReedHouse._closed(st), Transform3D(Basis(), mid)])
	return out


## A mat of strips, two over and two under: `keep` says of a place on it whether there's mat there.
static func _mat(w: float, h: float, keep: Callable, dye: Color) -> ArrayMesh:
	var st := _begun()
	var across := int(round(w / CELL))
	var up := int(round(h / CELL))
	var cw := w / across
	var ch := h / up
	for i in across:
		for j in up:
			var mid := Vector2((i + 0.5) * cw - w * 0.5, (j + 0.5) * ch)
			if not keep.call(mid):
				continue
			var lies := posmod(i + j, 4) < 2
			var tint := dye.darkened(0.05 + 0.04 * (posmod(i * 7 + j * 3, 5))) if lies else dye.lerp(FRESH, 0.22).darkened(0.03 * posmod(i * 5 + j, 4))
			var ends := [posmod(i + j, 4) == 0, posmod(i + j, 4) == 1] if lies else [posmod(i + j, 4) == 2, posmod(i + j, 4) == 3]
			for face: float in [1.0, -1.0]:
				var hx := cw * 0.5
				var hy := ch * 0.5
				var gap := 0.006
				var z0 := face * (0.004 if ends[0] else 0.016)                     # where it dives under the next one
				var z1 := face * (0.004 if ends[1] else 0.016)
				var p := [Vector3(mid.x - hx, mid.y - hy + gap, z0), Vector3(mid.x + hx, mid.y - hy + gap, z1), Vector3(mid.x + hx, mid.y + hy - gap, z1), Vector3(mid.x - hx, mid.y + hy - gap, z0)]
				var n := Vector3((z0 - z1) * 3.5, 0, face).normalized()
				if not lies:
					p = [Vector3(mid.x - hx + gap, mid.y - hy, z1), Vector3(mid.x + hx - gap, mid.y - hy, z1), Vector3(mid.x + hx - gap, mid.y + hy, z0), Vector3(mid.x - hx + gap, mid.y + hy, z0)]
					n = Vector3(0, (z1 - z0) * 3.5, face).normalized()
				TeaHouse._sheet(st, p, n, Palette._tone(tint, 0), i * 0.3)
				var back := [Vector3(mid.x - hx, mid.y - hy, 0), Vector3(mid.x + hx, mid.y - hy, 0), Vector3(mid.x + hx, mid.y + hy, 0), Vector3(mid.x - hx, mid.y + hy, 0)]
				TeaHouse._sheet(st, back, Vector3(0, 0, face), Palette._tone(dye.darkened(0.5), 0), 0.0)
	return ReedHouse._closed(st)


static func _shell() -> Array:
	var out := []
	var all := func(_at: Vector2) -> bool: return true
	for k in 4:                                                              # behind, round the window
		var x := (k - 1.5) * 2.12
		out.append([_mat(2.12, 2.48, func(at: Vector2) -> bool: return Vector2(at.x + x, at.y - EYE.x).length() > EYE.y + 0.11, CANE), Transform3D(Basis(), Vector3(x, 0, BACK))])
	var ring := _begun()
	for k in 28:
		var a := TAU * k / 28.0
		var b := TAU * (k + 1) / 28.0
		for face: float in [-1.0, 1.0]:                                         # a board round it, over the ends of the strips
			var rim := func(t: float, r: float) -> Vector3: return Vector3(cos(t) * r, sin(t) * r, face * 0.026)
			TeaHouse._sheet(ring, [rim.call(a, EYE.y), rim.call(a, EYE.y + 0.25), rim.call(b, EYE.y + 0.25), rim.call(b, EYE.y)], Vector3(0, 0, face), Palette._tone(DARK.lightened(0.14), 1), k * 0.2)
		for z: float in [-0.05, 0.05]:
			ReedHouse._stalk(ring, Vector3(cos(a), sin(a), 0) * (EYE.y + 0.03) + Vector3(0, 0, z), Vector3(cos(b), sin(b), 0) * (EYE.y + 0.03) + Vector3(0, 0, z), 0.075, 0.075, Palette._tone(DARK, 1), 8)
	for x: float in [-0.45, 0.0, 0.45]:                                       # and a few thin canes across it
		var tall := sqrt(EYE.y * EYE.y - x * x)
		_cane(ring, Vector3(x, -tall, 0), Vector3(x, tall, 0), 0.020, FRESH, 6, 0.3)
	out.append([ReedHouse._closed(ring), Transform3D(Basis(), Vector3(0, EYE.x, BACK))])
	for s: float in [-1.0, 1.0]:
		var side := Basis(Vector3.UP, PI / 2.0)
		out.append([_mat(2.5, 2.48, all, CANE), Transform3D(side, Vector3(s * WIDE, 0, BACK * 0.5))])
		out.append([_mat(2.3, 1.08, all, CANE), Transform3D(side, Vector3(s * WIDE, 0, 1.2))])        # lower in front, to look over
		_pole(out, Vector3(s * WIDE, 1.12, 0), Vector3(s * WIDE, 1.12, FRONT - 0.2), 0.05, CANE)
		out.append([_mat(5.0, 1.75, func(at: Vector2) -> bool: return at.y + 2.62 < _top(WIDE, at.x) - 0.12, CANE.darkened(0.05)), Transform3D(side, Vector3(s * WIDE, 2.55, 0))])
		for z: float in [BACK + 0.12, 0.0]:
			_pole(out, Vector3(s * WIDE, 0, z), Vector3(s * WIDE, 2.5, z), 0.05, CANE.darkened(0.1))
	for x: float in [-WIDE + 0.12, -2.12, 2.12, WIDE - 0.12]:
		_pole(out, Vector3(x, 0, BACK), Vector3(x, 2.5, BACK), 0.05, CANE.darkened(0.1))
	for y: float in [0.06, 2.44]:
		_pole(out, Vector3(-WIDE, y, BACK), Vector3(WIDE, y, BACK), 0.055, CANE.darkened(0.1))
	# the roof: split canes, hollow side up and hollow side down by turns
	const EACH := 0.142
	var many := int(2.0 * LONG / EACH)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for s: float in [-1.0, 1.0]:
		var k := 0
		while k < many:
			var st := _begun()
			var upto := mini(k + 9, many)
			var mid := Vector3(-LONG + (k + upto) * 0.5 * EACH, 3.5, s * 1.9)
			for i in range(k, upto):
				var x := -LONG + (i + 0.5) * EACH
				var dye := CANE.lerp([FRESH, Color("b3935a"), Color("dcc684")][rng.randi() % 3], rng.randf() * 0.55).darkened(rng.randf() * 0.10)
				var out_ := HANG + rng.randf_range(0.0, 0.07)
				for j in 7:
					var z0 := s * out_ * j / 7.0
					var z1 := s * out_ * (j + 1) / 7.0
					_split(st, Vector3(x, _top(x, z0), z0) - mid, Vector3(x, _top(x, z1), z1) - mid, i % 2 == 0, Palette._tone(dye.darkened(0.16 if i % 2 else 0.0), 0), Palette._tone(dye.darkened(0.35), 0), j == 6)
			out.append([ReedHouse._closed(st), Transform3D(Basis(), mid)])
			k += 9
		for y: float in [0.62, 0.97]:                                            # held down by a cane across
			var z := s * HANG * y
			for i in 6:
				var a := lerpf(-LONG - 0.08, LONG + 0.08, i / 6.0)
				var b := lerpf(-LONG - 0.08, LONG + 0.08, (i + 1) / 6.0)
				_pole(out, Vector3(a, _top(a, z) + 0.13, z), Vector3(b, _top(b, z) + 0.13, z), 0.034, CANE.darkened(0.18))
		for x: float in [-LONG, LONG]:                                          # and along the ends
			for j in 6:
				var z0 := s * (HANG + 0.05) * j / 6.0
				var z1 := s * (HANG + 0.05) * (j + 1) / 6.0
				_pole(out, Vector3(x, _top(x, z0) + 0.02, z0), Vector3(x, _top(x, z1) + 0.02, z1), 0.075, CANE.darkened(0.12))
	for i in 8:                                                              # the ridge: two thick canes, and one on top
		var a := lerpf(-LONG - 0.25, LONG + 0.25, i / 8.0)
		var b := lerpf(-LONG - 0.25, LONG + 0.25, (i + 1) / 8.0)
		for lie: Vector2 in [Vector2(-0.11, 0.12), Vector2(0.11, 0.12), Vector2(0, 0.27)]:
			_pole(out, Vector3(a, _top(a, 0) + lie.y, lie.x), Vector3(b, _top(b, 0) + lie.y, lie.x), 0.095, CANE.darkened(0.06))
	return out


## Half a cane, split along: hollow side down, or up.
static func _split(st: SurfaceTool, a: Vector3, b: Vector3, down: bool, dye: Color, dark: Color, last: bool) -> void:
	const R := 0.088
	var way := (b - a).normalized()
	var over := Vector3.RIGHT.cross(way).normalized()
	if over.y < 0.0:
		over = -over
	var lift := 0.055 if down else 0.085
	var at := func(k: int, r: float) -> Vector3:
		var t := PI * k / 4.0
		return Vector3.RIGHT * cos(t) * r + over * (sin(t) * r if down else -sin(t) * r)
	for k in 4:
		var p: Vector3 = at.call(k, R)
		var q: Vector3 = at.call(k + 1, R)
		var up := over * lift
		var n0 := p.normalized() if down else -p.normalized()
		var n1 := q.normalized() if down else -q.normalized()
		var long := a.distance_to(b)
		Palette._facet(st, [a + p + up, a + q + up, b + q + up, b + p + up], [n0, n1, n1, n0], [Vector2(0, k * 0.1), Vector2(0, k * 0.1 + 0.1), Vector2(long, k * 0.1 + 0.1), Vector2(long, k * 0.1)], dye if down else dark)
		if down:                                                                # seen from below
			Palette._facet(st, [a + p * 0.9 + up, a + q * 0.9 + up, b + q * 0.9 + up, b + p * 0.9 + up], [-n0, -n1, -n1, -n0], [Vector2(0, k * 0.1), Vector2(0, k * 0.1 + 0.1), Vector2(long, k * 0.1 + 0.1), Vector2(long, k * 0.1)], dark)
		else:
			Palette._facet(st, [a + p * 1.1 + up, a + q * 1.1 + up, b + q * 1.1 + up, b + p * 1.1 + up], [-n0, -n1, -n1, -n0], [Vector2(0, k * 0.1), Vector2(0, k * 0.1 + 0.1), Vector2(long, k * 0.1 + 0.1), Vector2(long, k * 0.1)], dye)
		if last:
			Palette._facet(st, [b + p * (0.9 if down else 1.1) + up, b + q * (0.9 if down else 1.1) + up, b + q + up, b + p + up], [way, way, way, way], [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], dye.lightened(0.2))


static func panes() -> Array:
	return []


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	v._solid(house, Vector3(8.9, 1.6, 5.3), Transform3D(Basis(), Vector3(0, -0.8, 0)))
	v._solid(house, Vector3(2.5, 0.2, 1.9), Transform3D(Basis(Vector3.RIGHT, 0.50), Vector3(0, -0.50, FRONT + 0.84)))
	for x: float in [-WIDE, -1.5, 1.5, WIDE]:
		for z: float in [BACK, FRONT - 0.2]:
			v._solid(house, Vector3(0.22, 2.5, 0.22), Transform3D(Basis(), Vector3(x, 1.25, z)))
	if not walls:
		return
	v._solid(house, Vector3(8.7, 2.55, 0.14), Transform3D(Basis(), Vector3(0, 1.27, BACK)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.14, 2.55, 2.6), Transform3D(Basis(), Vector3(s * WIDE, 1.27, BACK * 0.5)))
		v._solid(house, Vector3(0.14, 1.15, 2.4), Transform3D(Basis(), Vector3(s * WIDE, 0.57, 1.2)))
		for leg: Vector2 in [Vector2(0.0, 0.33), Vector2(0.33, 0.66), Vector2(0.66, 1.0)]:
			var a := Vector3(0, _top(0, leg.x * HANG) + 0.08, s * leg.x * HANG)
			var b := Vector3(0, _top(0, leg.y * HANG) + 0.08, s * leg.y * HANG)
			var to := (b - a).normalized()
			v._solid(house, Vector3(LONG * 2.0, 0.14, a.distance_to(b)), Transform3D(Basis(Vector3.RIGHT, to.cross(Vector3.RIGHT), to), (a + b) * 0.5))


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := _begun()
	TownKit.kind(st, TownKit.MATTE)
	const CLOTH := [Color("7fa38a"), Color("f3e6cc")]                          # a short curtain over the way in, in four parts
	for k in 4:
		var x := -1.32 + k * 0.67
		for i in 20:
			for j in 14:
				var at := func(u: int, w: int) -> Vector3: return Vector3(x + u * 0.0316, 2.44 - w * 0.0329, FRONT - 0.2 + 0.0029 * sin(u * 0.6 + k) * w)
				var c: Color = CLOTH[0] if Vector2(x + (i + 0.5) * 0.0316, 2.44 - (j + 0.5) * 0.0329 - 2.20).length() > 0.17 else CLOTH[1]
				for face: float in [-1.0, 1.0]:
					TownKit.tri(st, at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), Vector3(0, 0, face), c)
					TownKit.tri(st, at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1), Vector3(0, 0, face), c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for s: float in [-1.0, 1.0]:                                             # bamboo in jars by the steps
		for k in 26:
			var foot := Vector3(s * 2.1, 0.40, FRONT + 0.0) + Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.10, 0.10)) + Vector3(0, 0, 0.62)
			var a := rng.randf() * TAU
			var up := foot + Vector3(cos(a) * 0.12, rng.randf_range(0.3, 1.0), sin(a) * 0.12) - Vector3(0, 0.45, 0)
			if k < 6:
				TownKit.tube(st, foot - Vector3(0, 0.6, 0), up + Vector3(0, 0.15, 0), 0.016, 0.012, FRESH, 6)
			TownKit.leaf(st, up, Vector3(cos(a), 0.25, sin(a)).normalized(), Vector3.UP, rng.randf_range(0.20, 0.34), FRESH.darkened(rng.randf() * 0.25))
	return st.commit()


## A lantern, woven of long strips round a ball of paper. UV2: when a strip gets there, and whether it's a strip.
static func lantern(r: float, shape: Vector3, seeds: int) -> ArrayMesh:
	var st := _begun()
	const MANY := 15
	const STEPS := 30
	for k in MANY:
		var n := Vector3(0, 0, 0)
		match k % 3:
			0: n = Vector3(cos(k * 0.41 + seeds), 0.18, sin(k * 0.41 + seeds))
			1: n = Vector3(cos(k * 0.55 + 1.0), 0.85, sin(k * 0.55 + 1.0))
			2: n = Vector3(cos(k * 0.55 + 2.6), -0.85, sin(k * 0.55 + 2.6))
		n = n.normalized()
		var u := n.cross(Vector3.UP).normalized()
		var v := n.cross(u)
		var far := r * (1.0 + 0.012 * (k % 3))
		var dye := CANE.lerp(FRESH, 0.5 * (k % 2)).darkened(0.05 * (k % 3))
		for i in STEPS:
			var a := TAU * i / STEPS
			var b := TAU * (i + 1) / STEPS
			var p := (u * cos(a) + v * sin(a)) * far
			var q := (u * cos(b) + v * sin(b)) * far
			var w := n * r * 0.075
			for one: Array in [[p - w, i], [q - w, i + 1], [q + w, i + 1], [p - w, i], [q + w, i + 1], [p + w, i]]:
				st.set_normal((one[0] as Vector3).normalized())
				st.set_color(dye)
				st.set_uv2(Vector2((k + one[1] / float(STEPS)) / MANY, 1.0))
				st.add_vertex(one[0] * shape)
	st.set_uv2(Vector2(0, 0))
	TownKit.ball(st, Vector3.ZERO, shape * r * 0.90, Color.WHITE, 16)
	st.set_uv2(Vector2(0, 1))
	for end: float in [-1.0, 1.0]:
		TownKit.ring(st, Vector3(0, end * r * shape.y * 0.97, 0), r * 0.24, r * 0.07, Vector3.UP, DARK, 14)
	TownKit.tube(st, Vector3(0, r * shape.y, 0), Vector3(0, r * shape.y + 0.10, 0), 0.006, 0.006, DARK, 4)
	return st.commit()


static var _paper: ShaderMaterial


static func paper() -> ShaderMaterial:
	if _paper == null:
		_paper = ShaderMaterial.new()
		_paper.shader = Shade.of("
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
instance uniform vec3 dye = vec3(1.0, 0.8, 0.55);
instance uniform float grow = 1.0;
instance uniform float lit = 1.0;
varying vec3 at;
void vertex() {
	at = VERTEX;
	if (UV2.y < 0.5) VERTEX *= smoothstep(0.72, 1.0, grow);
}
void fragment() {
	if (UV2.y > 0.5 && UV2.x > grow * 1.02) discard;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 warm = pow(dye, vec3(2.2));
	if (UV2.y < 0.5) {
		ALBEDO = warm * 0.8;
		EMISSION = warm * lit * mix(0.35, 1.7, night) * (0.75 + 0.25 * dot(normalize(NORMAL), VIEW));
	} else {
		ALBEDO = c;
		EMISSION = c * warm * lit * night * 0.35 + vec3(1.0, 0.72, 0.3) * smoothstep(0.03, 0.0, abs(UV2.x - grow)) * step(grow, 0.995) * 1.4;
	}
	ROUGHNESS = 0.8;
}
")
	return _paper


static func hung(on: Node3D, k: int, r: float, far: float) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = lantern(r, SHAPES[k % 4], k % 4)
	it.material_override = paper()
	var dye: Color = DYES[k * 5 % 6]
	it.set_instance_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
	it.visibility_range_end = far
	on.add_child(it)
	return it


static func gift() -> Array:
	var out := []
	for x: float in [-0.42, 0.42]:                                            # a stand with three lanterns on it
		for s: float in [-1.0, 1.0]:
			FireHut._log(out, Vector3(x, 0, s * 0.16), Vector3(x, 0.53, -s * 0.03), 0.017, CANE)
	FireHut._log(out, Vector3(-0.5, 0.50, 0), Vector3(0.5, 0.50, 0), 0.018, CANE.darkened(0.08))
	out.append([ReedHouse.basket(0.13, 0.11, CANE), Transform3D(Basis(), Vector3(0.66, 0, 0.10))])
	var st := _begun()
	TownKit.kind(st, TownKit.MATTE)
	for k in 9:                                                              # and a fan, stood up in a basket
		var a := (k - 4) * 0.17
		TownKit.tri(st, Vector3(0.66, 0.08, 0.10), Vector3(0.66 + sin(a - 0.085) * 0.30, 0.08 + cos(a - 0.085) * 0.30, 0.10), Vector3(0.66 + sin(a + 0.085) * 0.30, 0.08 + cos(a + 0.085) * 0.30, 0.10), Vector3(0.1 * (k % 2), 0, 1).normalized(), [Color("f3e6cc"), Color("e8b7c0")][k % 2])
	return [out, st.commit()]


static func furnish(v: GatheringView, house: Node3D, _sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var out := []
	# inside: shelves with what's done, a low table, strips, and the stand that hers is woven on
	for y: float in [0.35, 0.95, 1.55]:
		TeaHouse._put(out, Vector3(0.62, 0.045, 1.6), FLOOR.darkened(0.1), Vector3(-3.95, y, -1.35))
	for z: float in [-2.12, -0.58]:
		for x: float in [-4.2, -3.68]:
			_pole(out, Vector3(x, 0, z), Vector3(x, 1.95, z), 0.032, CANE.darkened(0.1))
	for k in 8:
		out.append([ReedHouse.basket([0.20, 0.16, 0.22, 0.14][k % 4], [0.22, 0.28, 0.14, 0.18][k * 3 % 4], [CANE, FRESH.lightened(0.15), Color("a98350")][k % 3]), Transform3D(Basis(), Vector3(-3.95, [0.375, 0.975, 1.575][k / 3], -1.90 + (k % 3) * 0.52))])
	v._solid(house, Vector3(0.7, 1.9, 1.7), Transform3D(Basis(), Vector3(-3.95, 0.95, -1.35)))
	TeaHouse._put(out, Vector3(1.0, 0.06, 0.6), DARK.lightened(0.12), Vector3(3.35, 0.42, -1.95))
	for x: float in [2.95, 3.75]:
		TeaHouse._put(out, Vector3(0.07, 0.40, 0.5), DARK, Vector3(x, 0.2, -1.95))
	v._solid(house, Vector3(1.0, 0.45, 0.6), Transform3D(Basis(), Vector3(3.35, 0.22, -1.95)))
	v._touch(house, "weave.rice", Vector3(1.1, 0.6, 0.7), Vector3(3.35, 0.6, -1.95))
	for k in 3:                                                               # mats to kneel on
		out.append([Palette.cyl_shape(0.34, 0.35, 0.02, [Color("a9667a"), Color("7fa38a"), Color("c99a5a")][k]), Transform3D(Basis(), [Vector3(-1.5, 0.018, 0.75), Vector3(0.55, 0.018, -0.9), Vector3(-1.1, 0.018, -1.4)][k])])
		out.append([ReedHouse.basket(0.20, [0.10, 0.16, 0.06][k], CANE.lerp(FRESH, 0.3)), Transform3D(Basis(), [Vector3(-1.45, 0, 1.3), Vector3(0.0, 0, -0.55), Vector3(-1.75, 0, -1.15)][k])])
	out.append([Palette.cyl_shape(0.36, 0.42, 0.42, DARK.lightened(0.1)), Transform3D(Basis(), LOOM + Vector3(0, 0.21, 0))])
	for k in 5:
		var a := TAU * k / 5.0
		_pole(out, LOOM + Vector3(cos(a) * 0.28, 0.42, sin(a) * 0.28), LOOM + Vector3(cos(a) * 0.36, 0.72, sin(a) * 0.36), 0.013, CANE)
	v._solid(house, Vector3(0.8, 0.75, 0.8), Transform3D(Basis(), LOOM + Vector3(0, 0.37, 0)))
	# the yard: stones to walk on
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 12:
		var at := _ground(house, 0.32 * (1.0 if k % 2 else -1.0) + rng.randf_range(-0.08, 0.08), 4.5 + k * 0.62)
		out.append([Palette.cyl_shape(rng.randf_range(0.27, 0.36), 0.38, 0.12, TeaHouse.STONE.darkened(0.05 * (k % 4))), Transform3D(Basis(Vector3.UP, k * 1.3).scaled(Vector3(1.2, 1, 0.9)), at + Vector3(0, 0.0, 0))])
	# canes cut and stood against a rack
	var rack := _ground(house, RACK.x, RACK.y)
	for s: float in [-1.0, 1.0]:
		_pole(out, rack + Vector3(s * 1.15, -0.2, 0), rack + Vector3(s * 1.15, 1.9, 0), 0.05, CANE.darkened(0.1))
	_pole(out, rack + Vector3(-1.35, 1.7, 0), rack + Vector3(1.35, 1.7, 0), 0.045, CANE.darkened(0.1))
	for k in 15:
		var x := (k - 7) * 0.15
		var s := 1.0 if k % 2 else -1.0
		_pole(out, rack + Vector3(x, -0.05, s * 0.48), rack + Vector3(x + 0.05, 2.7 + 0.12 * (k * 7 % 5), -s * 0.24), 0.042 + 0.004 * (k % 3), FRESH.lerp(CANE, 0.25 * (k * 3 % 4)))
	v._solid(house, Vector3(2.5, 2.0, 0.9), Transform3D(Basis(), rack + Vector3(0, 1.0, 0)))
	var horse := _ground(house, -2.55, 4.4)                                      # a split one, half done, on two blocks
	for x: float in [-0.5, 0.5]:
		out.append([Palette.cyl_shape(0.13, 0.14, 0.34, TeaHouse.OAK), Transform3D(Basis(), horse + Vector3(x, 0.15, 0))])
	_pole(out, horse + Vector3(-0.8, 0.38, 0), horse + Vector3(0.75, 0.38, 0), 0.055, FRESH)
	v._solid(house, Vector3(1.4, 0.45, 0.35), Transform3D(Basis(), horse + Vector3(0, 0.2, 0)))
	# a bench with the view
	var seat := _ground(house, SEAT.x, SEAT.y)
	for x: float in [-0.8, 0.8]:
		_pole(out, seat + Vector3(x, 0.10, -0.2), seat + Vector3(x, 0.10, 0.2), 0.10, CANE.darkened(0.12))
		_pole(out, seat + Vector3(x, 0.30, -0.2), seat + Vector3(x, 0.30, 0.2), 0.10, CANE.darkened(0.12))
	for k in 5:
		_pole(out, seat + Vector3(-1.05, 0.42, (k - 2) * 0.088), seat + Vector3(1.05, 0.42, (k - 2) * 0.088), 0.045, CANE.lerp(FRESH, 0.15 * k))
	var bench := StaticBody3D.new()
	bench.position = seat
	bench.set_meta("seat", [Vector3(0, 0, 0.12), 0.0, Vector3(0, 0.54, 0.02)])
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(2.1, 0.46, 0.44)
	box.position.y = 0.23
	bench.add_child(box)
	house.add_child(bench)
	# the line that the lanterns hang on
	var string := _begun()
	TownKit.kind(string, TownKit.MATTE)
	var ends := []
	for at: Vector2 in LINE:
		var foot := _ground(house, at.x, at.y)
		_pole(out, foot - Vector3(0, 0.3, 0), foot + Vector3(0, 3.6, 0), 0.07, FRESH.lerp(CANE, 0.4))
		v._solid(house, Vector3(0.2, 3.0, 0.2), Transform3D(Basis(), foot + Vector3(0, 1.5, 0)))
		ends.append(foot + Vector3(0, 3.5, 0))
	var on := func(t: float) -> Vector3: return (ends[0] as Vector3).lerp(ends[1], t) - Vector3(0, 0.55 * sin(PI * t), 0)
	for k in 20:
		TownKit.tube(string, on.call(k / 20.0), on.call((k + 1) / 20.0), 0.011, 0.011, DARK, 5)
	v._thing(house, string.commit(), paint, Vector3.ZERO, 70.0)
	var hooks := []
	for k in 8:
		hooks.append(on.call([4.5, 2.5, 6.5, 1.5, 7.5, 3.5, 5.5, 0.5][k] / 8.0))
	house.add_child(v._joined(out))
	# what moves
	var knock := Knock.new()
	knock.position = _ground(house, BASIN.x, BASIN.y)
	knock.main = v.main
	house.add_child(knock)
	v._solid(house, Vector3(1.3, 0.6, 1.3), Transform3D(Basis(), knock.position + Vector3(0, 0.3, 0)))
	var chimes := Chimes.new()
	chimes.position = _ground(house, 0, ARCH)
	chimes.main = v.main
	house.add_child(chimes)
	v.chimes = chimes
	for x: float in [-1.4, 1.4]:
		v._solid(house, Vector3(0.2, 3.0, 0.2), Transform3D(Basis(), Vector3(x, chimes.position.y + 1.5, ARCH)))
	for k in 3:                                                               # three that were always here
		var it := hung(house, k + 1, 0.21, 90.0)
		it.position = [Vector3(-3.0, 2.12, FRONT + 0.75), Vector3(3.0, 2.12, FRONT + 0.75), Vector3(-0.2, 2.35, -0.6)][k]
	var weaver := Weaver.new()
	weaver.hooks = hooks
	house.add_child(weaver)
	v.weaver = weaver
	v._touch(house, "weave.lantern", Vector3(1.0, 1.0, 1.0), LOOM + Vector3(0, 0.6, 0))
	house.add_child(MushroomHouse.glim(Vector3(0, 1.9, 1.6), 8.0, 1.0))
	house.add_child(MushroomHouse.glim(on.call(0.5) - Vector3(0, 0.5, 0), 7.5, 0.9))


static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	return GatheringView._ground(house, x, z)


## A cane on a pin that fills with water, tips over, and knocks on its stone.
class Knock extends Node3D:
	const TURN := 7.5
	var main: Node
	var _arm: MeshInstance3D
	var _spill: MeshInstance3D
	var _t := 0.0
	var _hit := false

	func _ready() -> void:
		var out := []
		var stone := RandomNumberGenerator.new()
		stone.seed = 4
		for k in 11:
			var a := TAU * k / 11.0
			TeaHouse._block(out, Vector3(0.36, 0.34 + 0.05 * (k % 3), 0.22), TeaHouse.STONE.darkened(0.08 + 0.05 * (k % 3)), Transform3D(Basis(Vector3.UP, -a + PI / 2.0 + 0.08 * (k % 2)), Vector3(cos(a) * 0.56, 0.10, sin(a) * 0.56)))
		TeaHouse._block(out, Vector3(0.24, 0.42, 0.30), TeaHouse.STONE.darkened(0.2), Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.78, 0.2, -0.45)))
		WeaveHall._pole(out, Vector3(0.62, -0.2, -0.78), Vector3(0.62, 1.38, -0.78), 0.05, WeaveHall.FRESH)
		WeaveHall._pole(out, Vector3(0.66, 1.26, -0.80), Vector3(0.12, 1.12, -0.38), 0.032, WeaveHall.FRESH)
		for s: float in [-1.0, 1.0]:
			WeaveHall._pole(out, Vector3(0.36 + s * 0.09, 0.0, -0.36 - s * 0.09), Vector3(0.36 + s * 0.09, 0.78, -0.36 - s * 0.09), 0.026, WeaveHall.CANE.darkened(0.1))
		add_child(GatheringView._joined(out))
		var pool := MeshInstance3D.new()
		pool.mesh = CylinderMesh.new()
		pool.mesh.top_radius = 0.50
		pool.mesh.bottom_radius = 0.50
		pool.mesh.height = 0.02
		pool.position.y = 0.20
		var wet := ShaderMaterial.new()
		wet.shader = preload("res://scripts/world/water.gdshader")
		wet.set_shader_parameter("shallow", Color("8fc0b4"))
		wet.set_shader_parameter("deep", Color("3d7472"))
		wet.set_shader_parameter("foam", 0.12)
		pool.material_override = wet
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		var arm := []
		WeaveHall._pole(arm, Vector3(0, 0, 0.62), Vector3(0, 0, -0.52), 0.052, WeaveHall.FRESH.lerp(WeaveHall.CANE, 0.3))
		_arm = GatheringView._joined(arm)
		_arm.position = Vector3(0.36, 0.70, -0.36)
		add_child(_arm)
		for thin: Array in [[Vector3(0.11, 1.09, -0.37), 0.36], [Vector3(-0.09, 0.62, 0.09), 0.42]]:
			var fall := MeshInstance3D.new()
			fall.mesh = CylinderMesh.new()
			fall.mesh.top_radius = 0.011
			fall.mesh.bottom_radius = 0.016
			fall.mesh.height = thin[1]
			fall.position = thin[0] - Vector3(0, thin[1] * 0.5, 0)
			fall.material_override = wet
			fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(fall)
			_spill = fall
		_near()

	func _near() -> void:
		for mi: Node in get_children():
			(mi as GeometryInstance3D).visibility_range_end = 80.0

	func _process(delta: float) -> void:
		if global_position.distance_to(main.player.global_position) > 60.0:
			return
		_t = fposmod(_t + delta, TURN)
		var down := smoothstep(5.6, 6.1, _t) * (1.0 - smoothstep(6.7, 6.95, _t))     # slowly full, over, and back
		var bump := 0.03 * sin((_t - 6.95) * 40.0) * exp(-(_t - 6.95) * 14.0) if _t > 6.95 else 0.0
		_arm.basis = Basis(Vector3.UP, -PI / 4.0) * Basis(Vector3.RIGHT, lerpf(-0.42, 0.55, down) - bump)
		_spill.visible = _t > 5.95 and _t < 6.7
		if _t > 6.95 and not _hit:
			Sound.at("tap", to_global(Vector3(0.75, 0.5, -0.5)), -7.0, 0.02)
		_hit = _t > 6.95


## Canes hung over the path. Whoever walks through under them sets them ringing, from the near ones outward.
class Chimes extends Node3D:
	const TUNE := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0, 2.25, 2.5]
	var main: Node
	var rung := 0
	var _canes: Array[Node3D] = []
	var _wait := PackedFloat32Array()
	var _swing := PackedFloat32Array()
	var _was := 0.0

	func _ready() -> void:
		var out := []
		for x: float in [-1.4, 1.4]:
			WeaveHall._pole(out, Vector3(x, -0.3, 0), Vector3(x, 3.25, 0), 0.075, WeaveHall.CANE)
			WeaveHall._bound(out, Vector3(x, 3.0, 0), 0.10)
		WeaveHall._pole(out, Vector3(-1.85, 3.06, 0.0), Vector3(1.85, 3.06, 0.0), 0.07, WeaveHall.CANE.darkened(0.05))
		WeaveHall._pole(out, Vector3(-1.4, 2.80, 0.0), Vector3(1.4, 2.80, 0.0), 0.04, WeaveHall.CANE.darkened(0.1))
		add_child(GatheringView._joined(out))
		for k in 8:
			var one := []
			var long := 0.70 - k * 0.055
			FireHut._log(one, Vector3(0, 0, 0), Vector3(0, -0.12, 0), 0.006, WeaveHall.DARK)
			WeaveHall._pole(one, Vector3(0, -0.10, 0), Vector3(0, -0.10 - long, 0), 0.034, WeaveHall.FRESH.lerp(WeaveHall.CANE, 0.12 * k))
			var it := GatheringView._joined(one)
			it.position = Vector3((k - 3.5) * 0.29, 2.80, 0)
			it.visibility_range_end = 70.0
			add_child(it)
			_canes.append(it)
			_wait.append(-1.0)
			_swing.append(0.0)

	func _process(delta: float) -> void:
		var by := to_local(main.player.global_position)
		if by.length() > 40.0:
			return
		var through := _was * by.z < 0.0 and absf(by.x) < 1.3 and absf(by.z) < 1.2 and by.y > -1.0 and by.y < 1.6
		_was = by.z
		if through:
			rung += 1
			for k in 8:
				_wait[k] = 0.02 + absf(_canes[k].position.x - by.x) * 0.42 + (0.03 if k % 2 else 0.0)
		var t := Time.get_ticks_msec() * 0.001
		for k in 8:
			if _wait[k] >= 0.0:
				_wait[k] -= delta
				if _wait[k] < 0.0:
					_swing[k] = 1.0
					Sound.play("tap", -15.0, TUNE[k] * 1.1)
					Sound.play("ding", -25.0, TUNE[k] * 0.6)
			_swing[k] = maxf(_swing[k] - delta * 0.32, 0.0)
			_canes[k].rotation = Vector3(0.025 * sin(t * 1.3 + k * 0.6) + 0.30 * _swing[k] * sin(t * 7.0 + k), 0, 0.012 * sin(t * 1.1 + k))


## Strips that weave themselves into a lantern on the stand, light it, and hang it on the line outside.
class Weaver extends Node3D:
	const TAKES := 6.0
	const AT := Vector3(2.35, 1.02, 0.2)
	var hooks := []
	var _t := -1.0
	var _n := 0
	var _now: MeshInstance3D
	var _strips: Array[MeshInstance3D] = []
	var _hung := []
	var _look := 0.0

	func _ready() -> void:
		for k in 5:
			var one := []
			TeaHouse._put(one, Vector3(0.035, 0.012, 1.25), WeaveHall.CANE.lerp(WeaveHall.FRESH, 0.2 * k), Vector3.ZERO)
			var it := GatheringView._joined(one)
			it.material_overlay = Arcane.born()
			it.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
			it.set_instance_shader_parameter("light", 0.0)
			add_child(it)
			it.transform = _rest(k)
			_strips.append(it)
		while _n < hooks.size() and StoryState.has_flag("place:weave:hung:%d" % _n):
			_hang(WeaveHall.hung(self, _n, 0.24, 90.0), _n)
			_n += 1

	func _rest(k: int) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.05 * k), Vector3(3.35 + 0.06 * k, 0.03 + 0.014 * k, 0.5))

	func _place(k: int) -> Vector3:
		return hooks[k % hooks.size()] - Vector3(0, 0.24 * WeaveHall.SHAPES[k % 4].y + 0.10, 0)

	func _hang(it: MeshInstance3D, k: int) -> void:
		it.position = _place(k)
		_hung.append(it)

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		if _hung.size() >= hooks.size():                                           # the line's full: the oldest makes room
			_hung.pop_front().queue_free()
		_now = WeaveHall.hung(self, _n, 0.24, 90.0)
		_now.set_instance_shader_parameter("grow", 0.0)
		_now.set_instance_shader_parameter("lit", 0.0)
		_now.position = AT
		return true

	func _process(delta: float) -> void:
		_look -= delta
		if _look <= 0.0:
			_look = 0.6
			var h := Town.hour()
			WeaveHall.paper().set_shader_parameter("night", smoothstep(17.2, 19.2, h) if h > 12.0 else smoothstep(6.8, 5.4, h))
		var t := Time.get_ticks_msec() * 0.001
		for k in _hung.size():
			_hung[k].rotation = Vector3(0.05 * sin(t * 0.9 + k * 1.7), 0.3 * sin(t * 0.21 + k), 0.04 * sin(t * 1.1 + k))
		if _t < 0.0:
			return
		_t += delta
		var up := smoothstep(0.0, 1.0, _t) * (1.0 - smoothstep(TAKES + 0.6, TAKES + 1.6, _t))
		for k in 5:
			var a := t * 2.6 + TAU * k / 5.0
			var out := Vector3(cos(a), 0.55 * sin(a * 1.7 + k), sin(a))
			var go := Vector3(-sin(a), 0.4 * cos(a * 1.7 + k), cos(a)).normalized()
			var side := Vector3.UP.cross(go).normalized()
			var way := Transform3D(Basis(side, go.cross(side), go), AT + out * (0.62 - 0.14 * smoothstep(1.0, TAKES, _t)))
			_strips[k].transform = _rest(k).interpolate_with(way, up)
			_strips[k].scale = Vector3(1, 1, lerpf(1.0, 0.35, up * smoothstep(1.0, TAKES, _t)))
			_strips[k].set_instance_shader_parameter("light", 0.5 * up)
		if _now == null:
			if _t > TAKES + 5.4:
				_t = -1.0
			return
		_now.set_instance_shader_parameter("grow", smoothstep(0.9, TAKES, _t))
		_now.set_instance_shader_parameter("lit", smoothstep(TAKES, TAKES + 0.8, _t))
		if _t > TAKES + 1.0:                                                       # out under the eaves, and up to the line
			var k := smoothstep(TAKES + 1.0, TAKES + 5.0, _t)
			var home := _place(_n)
			var door := Vector3(0.0, 1.75, 3.4)
			_now.position = AT.bezier_interpolate(Vector3(1.6, 1.9, 1.0), door, home, k) if k < 1.0 else home
			_now.rotation.y = 4.0 * k
		if _t > TAKES + 5.0:
			_hang(_now, _n)
			_now = null
			if _n < hooks.size():
				StoryState.set_flag("place:weave:hung:%d" % _n)
			_n += 1
			Sound.at("ding", global_transform * _place(_n - 1), -10.0, 0.1)


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * _ground(house, x, z), g.basis * way_, what]
	var on := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way_, what]
	return {
		"keep": [on.call(-2.55, -0.9, Vector3(-1, 0, 0), "idle"), on.call(2.6, -1.15, Vector3(0.6, 0, -1), "idle"), on.call(0.6, 1.7, Vector3(0, 0, 1), "idle"), out.call(4.5, 6.4, Vector3(1, 0, 0), "idle")],
		"weave": [on.call(-1.5, 0.75, Vector3(0.1, 0, 1), "kneel"), on.call(0.55, -0.9, Vector3(-1, 0, 0.6), "kneel"), on.call(-1.1, -1.4, Vector3(-1, 0, 0.35), "kneel"), on.call(1.4, 0.3, Vector3(1, 0, 0), "idle"), on.call(-2.5, 0.3, Vector3(0, 0, 1), "idle")],
		"split": [out.call(-2.5, 5.1, Vector3(0, 0, -1), "kneel"), out.call(-6.0, 6.0, Vector3(0, 0, -1), "idle"), out.call(-6.6, 3.7, Vector3(0, 0, 1), "idle"), out.call(-3.3, 5.15, Vector3(0.3, 0, -1), "kneel")],
		"play": [out.call(0.4, 7.4, Vector3(0, 0, 1), "idle"), out.call(-0.3, 9.4, Vector3(0.1, 0, -1), "idle"), out.call(4.5, 7.3, Vector3(1, 0, -0.6), "kneel"), out.call(-2.6, 11.6, Vector3(0.2, 0, 1), "kneel")],
		"rest": [out.call(2.2, SEAT.y + 0.02, Vector3.BACK, "sit"), out.call(3.1, SEAT.y + 0.02, Vector3.BACK, "sit"), out.call(-1.4, 11.9, Vector3(0.2, 0, 1), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 5.8 and p.z > -4.2 and p.z < 4.9 or open and absf(p.x) < 8.2 and p.z > 3.0 and p.z < 14.5


static func way(p: Vector2, t: Vector2) -> Vector2:
	return Gathering.around("weave", p, t, THINGS, TURNS)
