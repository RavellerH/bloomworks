class_name SaltHut
extends RefCounted
## The salt hut on the Azure Coast, as Gathering builds it: limewashed boards under a grey roof, in a cove. In front
## of it are the pans: a windmill lifts the sea into the first one, and by the last one it's salt. The floor is y = 0,
## and the sea is ahead, at +Z.

const WIDE := 2.6
const BACK := -2.6
const WALL := 2.0                 # the room ends here, and the porch begins
const FRONT := 3.7
const RIDGE := 4.5
const MID := -0.3
const LIME := Color("f3eee4")
const DRIFT := Color("a2968a")
const GREY := Color("8d8a8c")
const BLUE := Color("7fa9b8")
const SALT := Color("fbfaf8")
const PANS := [Vector2(-3.05, 12.15), Vector2(-3.05, 10.0), Vector2(-3.05, 7.85), Vector2(3.05, 7.85), Vector2(3.05, 10.0), Vector2(3.05, 12.15)]      # in the order that the water goes through them
const DYES := [Color("4f9fb0"), Color("74bcc0"), Color("a9d3cc"), Color("e6b6b4"), Color("f0b7bd"), Color("f6d3d2")]
const CRUST := [0.04, 0.12, 0.26, 0.46, 0.66, 0.97]
const PAN := Vector2(4.2, 1.9)
const MILL := Vector2(-7.6, 12.4)
const HEAPS := Vector2(7.3, 9.05)
const NETS := [Vector2(6.9, 14.6), Vector2(-4.9, 15.6)]
const LOG := Vector2(0.3, 16.2)
const GATE := Vector2(-12.5, 5.0)
const TOWN := "Sea salt\nfrom the coast"
const THINGS := [Rect2(-3.1, -3.1, 6.2, 7.1), Rect2(1.8, 5.3, 1.4, 0.4), Rect2(-5.3, 6.8, 4.5, 6.4), Rect2(0.8, 6.8, 4.5, 6.4), Rect2(-8.5, 11.5, 3.3, 1.8), Rect2(6.4, 7.2, 1.9, 3.7), Rect2(5.4, 14.4, 3.0, 0.4), Rect2(-6.4, 15.4, 3.0, 0.4), Rect2(-0.6, 15.93, 1.8, 0.2), Rect2(-7.2, 6.0, 0.4, 0.4), Rect2(6.8, 6.0, 0.4, 0.4)]
const TURNS := [Vector2(0, 4.5), Vector2(-3.6, 4.5), Vector2(3.6, 4.5), Vector2(-3.6, -3.6), Vector2(3.6, -3.6), Vector2(1.4, 4.9), Vector2(1.4, 6.2), Vector2(3.6, 6.2), Vector2(3.6, 4.9), Vector2(0, 6.3), Vector2(0, 13.7), Vector2(-5.8, 6.4), Vector2(5.8, 6.4), Vector2(5.8, 13.7), Vector2(-5.8, 11.0), Vector2(-9.0, 11.0), Vector2(-9.0, 13.8), Vector2(-5.0, 13.8), Vector2(5.85, 11.4), Vector2(8.8, 11.4), Vector2(8.8, 6.8), Vector2(6.2, 6.8), Vector2(5.0, 13.9), Vector2(5.0, 15.3), Vector2(8.8, 13.9), Vector2(8.8, 15.3), Vector2(-3.0, 14.9), Vector2(-3.0, 16.3), Vector2(-6.8, 14.9), Vector2(-6.8, 16.3), Vector2(-1.0, 15.5), Vector2(1.6, 15.5), Vector2(-1.0, 16.7), Vector2(1.6, 16.7), Vector2(-7.6, 6.7), Vector2(-7.6, 5.6), Vector2(7.6, 5.6)]
const WHO := [
	[8.0, 21.4, "keep", "o"], [8.0, 17.4, "rake", "a"], [8.6, 17.0, "rake", "a"],
	[9.0, 16.6, "nets", "a"], [14.0, 18.6, "play", "c"], [16.5, 21.6, "rest", "a"],
]
const TALK := [
	["“Is it ready?” “Taste it.” “It's ready”", "“Which way's the wind?” “Look at the mill”", "The rake goes through the salt. It sounds like walking on snow", "“You're standing in the pink one.” “I know. It's warm”"],
	["“Why's that one pink?” “It just goes pink, near the end. Nobody told it to”", "“Leave the net. The sun will do it”", "“How long does it take?” “From sea to salt? Two weeks, if nobody hurries it”", "“Bramble wants two sacks.” “Bramble always wants two sacks”"],
	["“Look, there's the lighthouse coming on”", "“You can hear the mill slow down, when the wind goes to bed”", "Nobody's working any more. They're all looking at the water"],
]
const INSIDE := [
	["wood_stove", Vector3(-1.95, 0, -1.95), 0.0], ["table", Vector3(1.55, 0, -1.8), 0.0], ["stool", Vector3(1.1, 0, -0.95), 0.0], ["rug", Vector3(-0.1, 0.005, -0.4), 0.0], ["shelf", Vector3(1.5, 1.55, -2.45), 0.0],
	["sack", Vector3(2.2, 0, 1.45), 0.2], ["sack", Vector3(2.2, 0, 0.95), -0.3], ["barrel", Vector3(-2.15, 0, 1.45), 0.0], ["candle", Vector3(2.0, 0.78, -1.95), 0.0], ["bench", Vector3(-1.65, 0, 2.5), 0.0],
]
const LANTERNS := [Vector3(0, 2.75, -0.3), Vector3(0.95, 2.35, 3.1)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := TeaHouse.stones(true, WIDE - 0.3, BACK + 0.25, FRONT - 0.25)
	for post: Array in [[Vector3(-WIDE, -0.15, BACK), 2.1, 0.06], [Vector3(WIDE, -0.15, WALL), 1.5, -0.09], [Vector3(-WIDE, -0.15, FRONT - 0.1), 0.8, -0.1]]:
		TeaHouse._block(out, Vector3(0.17, post[1], 0.17), DRIFT.darkened(0.12), Transform3D(Basis(Vector3.BACK, post[2]), post[0] + Vector3(0, post[1] * 0.5, 0)))
	for k in 3:
		TeaHouse._block(out, Vector3(2.4, 0.04, 0.22), LIME.darkened(0.16 + 0.05 * k), Transform3D(Basis(Vector3.UP, 0.4 - k * 0.5), Vector3(-0.8 + k * 0.6, -0.20, -0.9 + k * 0.8)))
	for k in PANS.size():                                                   # where the pans were
		if k not in [1, 3]:
			_rim(out, Vector3(PANS[k].x, -0.29, PANS[k].y), k)
	return out


static func parts(k: int, _sea: float) -> Array:
	return TeaHouse.stones(false, WIDE - 0.3, BACK + 0.25, FRONT - 0.25) + _frame() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 0.6) / 5.1, 0.0, 1.0)


static func _roof(z: float) -> float:
	var d := z - MID
	return RIDGE - 0.75 * 2.3 - 0.3 * (d - 2.3) if d > 2.3 else RIDGE - 0.75 * absf(d)


## The boards round a pan: some left out, if it's only what's left of one.
static func _rim(out: Array, at: Vector3, gone := -1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + int(at.x * 10.0 + at.z * 7.0)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			if gone < 0 or (k + gone) % 3:
				TeaHouse._block(out, Vector3(PAN.x / 3.0 + 0.04, 0.17, 0.10), DRIFT.darkened(rng.randf_range(0.0, 0.2)), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.012, 0.012) if gone < 0 else rng.randf_range(-0.15, 0.15)), at + Vector3((k - 1) * PAN.x / 3.0, 0.045, s * (PAN.y * 0.5 + 0.04))))
		if gone < 0 or gone % 2:
			TeaHouse._put(out, Vector3(0.10, 0.17, PAN.y), DRIFT.darkened(rng.randf_range(0.0, 0.2)), at + Vector3(s * (PAN.x * 0.5 + 0.03), 0.045, 0))
		for t: float in [-1.0, 1.0]:
			TeaHouse._put(out, Vector3(0.12, 0.27, 0.12), DRIFT.darkened(0.22), at + Vector3(s * (PAN.x * 0.5 + 0.03), 0.06, t * (PAN.y * 0.5 + 0.04)))


static func _frame() -> Array:
	var out := []
	for k in 24:
		TeaHouse._put(out, Vector3(5.3, 0.07, 0.262), DRIFT.lightened(0.12).darkened([0.0, 0.1, 0.04, 0.14][k * 3 % 4]), Vector3(0, -0.035, BACK + 0.13 + k * 0.266))
	TeaHouse._put(out, Vector3(1.7, 0.14, 0.46), TeaHouse.STONE.darkened(0.06), Vector3(0, -0.20, FRONT + 0.42))
	for x: float in [-WIDE, WIDE]:
		for z: float in [BACK, MID, WALL]:
			var tall := snappedf(_roof(z) - 0.12, 0.01)
			TeaHouse._put(out, Vector3(0.17, tall, 0.17), DRIFT, Vector3(x, tall * 0.5, z))
		TeaHouse._beam(out, Vector3(x, _roof(BACK) - 0.12, BACK - 0.35), Vector3(x, _roof(BACK) - 0.12, WALL), 0.13, 0.13, DRIFT.darkened(0.08))
	for x: float in [-2.5, -0.95, 0.95, 2.5]:
		var tall := snappedf(_roof(FRONT - 0.15) - 0.16, 0.01)
		TeaHouse._put(out, Vector3(0.13, tall, 0.13), DRIFT.lightened(0.05), Vector3(x, tall * 0.5, FRONT - 0.15))
		for s: float in [-1.0, 1.0]:
			if absf(x + s * 0.4) < 2.6:
				TeaHouse._beam(out, Vector3(x, tall - 0.45, FRONT - 0.15), Vector3(x + s * 0.38, tall - 0.04, FRONT - 0.15), 0.07, 0.07, DRIFT)
	TeaHouse._put(out, Vector3(5.7, 0.14, 0.13), DRIFT, Vector3(0, _roof(FRONT - 0.15) - 0.10, FRONT - 0.15))
	for z: float in [BACK, WALL]:
		TeaHouse._put(out, Vector3(5.4, 0.13, 0.15), DRIFT.darkened(0.05), Vector3(0, _roof(z) - 0.10, z))
	for x: float in [-0.58, 0.58]:
		TeaHouse._put(out, Vector3(0.12, 2.15, 0.17), DRIFT.darkened(0.1), Vector3(x, 1.075, WALL))
	TeaHouse._put(out, Vector3(1.28, 0.12, 0.17), DRIFT.darkened(0.1), Vector3(0, 2.18, WALL))
	TeaHouse._put(out, Vector3(5.9, 0.16, 0.12), DRIFT.darkened(0.12), Vector3(0, RIDGE - 0.12, MID))
	for k in 7:
		var x := (k - 3) * 0.95
		TeaHouse._beam(out, Vector3(x, RIDGE - 0.07, MID), Vector3(x, _roof(BACK - 0.5) - 0.07, BACK - 0.5), 0.08, 0.10, DRIFT)
		TeaHouse._beam(out, Vector3(x, RIDGE - 0.07, MID), Vector3(x, _roof(WALL) - 0.07, WALL), 0.08, 0.10, DRIFT)
		TeaHouse._beam(out, Vector3(x, _roof(WALL) - 0.07, WALL), Vector3(x, _roof(FRONT + 0.2) - 0.07, FRONT + 0.2), 0.08, 0.10, DRIFT)
	return out


## One board of the wall, and what of it's left beside a hole.
static func _board(out: Array, at: Vector3, size: Vector2, top: float, across: bool, hole: Vector2, k: int) -> void:
	var dye := LIME.darkened([0.0, 0.045, 0.02, 0.07, 0.03][k * 3 % 5])
	for run: Vector2 in ([Vector2(0.0, top)] if hole == Vector2.ZERO else [Vector2(0.0, hole.x), Vector2(hole.y, top)]):
		if run.y - run.x > 0.03:
			var long := snappedf(run.y - run.x, 0.01)
			TeaHouse._put(out, Vector3(size.x, long, size.y) if across else Vector3(size.y, long, size.x), dye, at + Vector3(0, (run.x + run.y) * 0.5, 0))


static func _shell() -> Array:
	var out := []
	const PANE := Vector2(0.95, 1.75)
	for k in 20:
		var x := (k - 9.5) * 0.26
		_board(out, Vector3(x, 0, BACK), Vector2(0.252, 0.07), _roof(BACK) - 0.14, true, Vector2.ZERO, k)
		_board(out, Vector3(x, 0, WALL), Vector2(0.252, 0.07), _roof(WALL) - 0.14, true, Vector2(0.0, 2.12) if absf(x) < 0.52 else PANE if absf(x) > 1.3 and absf(x) < 2.08 else Vector2.ZERO, k)
		var z := BACK + 0.115 + k * 0.23
		for s: float in [-1.0, 1.0]:
			_board(out, Vector3(s * WIDE, 0, z), Vector2(0.222, 0.07), _roof(z) - 0.09, false, PANE if absf(z - MID) < 0.46 else Vector2.ZERO, k + 2)
	for s: float in [-1.0, 1.0]:                                            # frames, sills and shutters
		for y: float in [0.91, 1.79]:
			TeaHouse._put(out, Vector3(0.96, 0.08, 0.15), LIME, Vector3(s * 1.69, y, WALL + 0.03))
			TeaHouse._put(out, Vector3(0.15, 0.08, 1.10), LIME, Vector3(s * (WIDE + 0.03), y, MID))
		TeaHouse._put(out, Vector3(0.045, 0.80, 0.05), LIME, Vector3(s * 1.69, 1.35, WALL + 0.02))
		TeaHouse._put(out, Vector3(0.05, 0.80, 0.045), LIME, Vector3(s * (WIDE + 0.02), 1.35, MID))
		for t: float in [-1.0, 1.0]:
			_shutter(out, Transform3D(Basis(), Vector3(s * 1.69 + t * 0.60, 1.35, WALL + 0.065)), 0.40)
			_shutter(out, Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * (WIDE + 0.065), 1.35, MID + t * 0.70)), 0.44)
	for k in 5:                                                             # the door, standing open, against the wall inside
		TeaHouse._put(out, Vector3(0.045, 2.05, 0.205), BLUE.darkened([0.0, 0.06, 0.02][k % 3]), Vector3(0.60, 1.05, WALL - 0.22 - k * 0.21))
	for y: float in [0.45, 1.65]:
		TeaHouse._put(out, Vector3(0.03, 0.11, 1.0), BLUE.darkened(0.15), Vector3(0.565, y, WALL - 0.64))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var rows := []
	for k in 9:
		rows.append([MID - 0.17 - k * 0.325, -1.0])
	for k in 13:
		rows.append([MID + 0.17 + k * 0.325, 1.0])
	for row: Array in rows:                                                 # shingles, gone silver in the salt air
		var z: float = row[0]
		var slope := atan(0.3 if z - MID > 2.3 else 0.75) - 0.05
		var some := []
		for k in 18:
			TeaHouse._block(some, Vector3(0.33, 0.035, 0.45), GREY.lerp([Color("b3aca2"), Color("7d8890"), Color("a89c94")][rng.randi() % 3], 0.45 * float(rng.randi() % 3) / 2.0), Transform3D(Basis(Vector3.RIGHT, row[1] * slope), Vector3((k - 8.5) * 0.341 + 0.04 * (absi(int(z * 10.0)) % 2), _roof(z) + 0.045 + rng.randf() * 0.012, z)))
		out.append(OldBridge._chunk(some))
	for s: float in [-1.0, 1.0]:
		TeaHouse._block(out, Vector3(6.24, 0.04, 0.22), GREY.darkened(0.12), Transform3D(Basis(Vector3.RIGHT, s * 0.62), Vector3(0, RIDGE + 0.055, MID + s * 0.085)))
		TeaHouse._beam(out, Vector3(s * 3.08, RIDGE + 0.05, MID), Vector3(s * 3.08, _roof(BACK - 0.55) + 0.02, BACK - 0.55), 0.06, 0.20, LIME)
		TeaHouse._beam(out, Vector3(s * 3.08, RIDGE + 0.05, MID), Vector3(s * 3.08, _roof(WALL) + 0.03, WALL), 0.06, 0.20, LIME)
		TeaHouse._beam(out, Vector3(s * 3.08, _roof(WALL) + 0.03, WALL), Vector3(s * 3.08, _roof(FRONT + 0.35) + 0.02, FRONT + 0.35), 0.06, 0.20, LIME)
	for row in 5:                                                           # the stove's pipe
		out.append([Palette.cyl_shape(0.10, 0.10, 0.36, Color("55525c").darkened(0.05 * (row % 2))), Transform3D(Basis(), Vector3(-1.95, 3.2 + row * 0.34, -1.95))])
	out.append([Palette.cyl_shape(0.03, 0.19, 0.13, Color("55525c")), Transform3D(Basis(), Vector3(-1.95, 4.84, -1.95))])
	return out


static func _shutter(out: Array, at: Transform3D, wide: float) -> void:
	TeaHouse._block(out, Vector3(wide * 0.78, 0.84, 0.035), BLUE, at)
	for y: float in [-0.28, 0.28]:
		TeaHouse._block(out, Vector3(wide * 0.70, 0.06, 0.02), BLUE.darkened(0.14), at * Transform3D(Basis(), Vector3(0, y, 0.025)))


static func panes() -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		out.append([Vector3(s * 1.69, 1.35, WALL), 0.0, Vector2(0.80, 0.82), false])
		out.append([Vector3(s * WIDE, 1.35, MID), PI / 2.0, Vector2(0.94, 0.82), false])
	return out


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	v._solid(house, Vector3(5.5, 1.2, 6.5), Transform3D(Basis(), Vector3(0, -0.6, 0.55)))
	v._solid(house, Vector3(1.7, 0.2, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, -0.22, FRONT + 0.48)))
	for x: float in [-2.5, -0.95, 0.95, 2.5]:
		v._solid(house, Vector3(0.16, 2.2, 0.16), Transform3D(Basis(), Vector3(x, 1.1, FRONT - 0.15)))
	if not walls:
		return
	v._solid(house, Vector3(5.4, 2.7, 0.18), Transform3D(Basis(), Vector3(0, 1.35, BACK)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.18, 2.7, 4.7), Transform3D(Basis(), Vector3(s * WIDE, 1.35, MID)))
		v._solid(house, Vector3(2.08, 2.7, 0.18), Transform3D(Basis(), Vector3(s * 1.56, 1.35, WALL)))
	v._solid(house, Vector3(0.09, 2.1, 1.1), Transform3D(Basis(), Vector3(0.60, 1.05, WALL - 0.62)))
	v._solid(house, Vector3(6.2, 0.14, 3.55), Transform3D(Basis(Vector3.RIGHT, -atan(0.75)), Vector3(0, _roof(-1.72), -1.72)))
	v._solid(house, Vector3(6.2, 0.14, 2.95), Transform3D(Basis(Vector3.RIGHT, atan(0.75)), Vector3(0, _roof(0.85), 0.85)))
	v._solid(house, Vector3(6.2, 0.14, 2.1), Transform3D(Basis(Vector3.RIGHT, atan(0.3)), Vector3(0, _roof(3.0), 3.0)))


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	TownKit.kind(st, TownKit.MATTE)
	for k in 13:                                                             # shells on threads, along the porch
		var x := -2.3 + k * 0.383
		if absf(x) < 0.75 or absf(absf(x) - 0.95) < 0.12:
			continue
		var from := Vector3(x, _roof(FRONT - 0.15) - 0.17, FRONT - 0.15)
		var long := rng.randf_range(0.22, 0.46)
		TownKit.tube(st, from, from - Vector3(0, long, 0), 0.004, 0.004, Color("e8ddc8"), 4)
		for j in 3:
			_shell_at(st, from - Vector3(0, long * (j + 1) / 3.0, 0), 0.045 + 0.012 * j, [Color("ffe9dc"), Color("f7c3bd"), Color("fff8ee"), Color("e9cfe0")][(k + j) % 4])
	TownKit.garland(st, Vector3(-0.85, 2.36, WALL + 0.12), Vector3(0.85, 2.36, WALL + 0.12), 0.10, Vector3.BACK, [Color("cfe3ea"), Color("fff4ea"), Color("f0b7bd")], rng, 0.13)
	return st.commit()


## A scallop, hanging by its hinge.
static func _shell_at(st: SurfaceTool, at: Vector3, r: float, dye: Color) -> void:
	for k in 7:
		var a := lerpf(-1.05, 1.05, k / 7.0)
		var b := lerpf(-1.05, 1.05, (k + 1) / 7.0)
		for face: float in [-1.0, 1.0]:
			TownKit.tri(st, at, at + Vector3(sin(a), -cos(a), 0) * r * 1.6, at + Vector3(sin(b), -cos(b), 0) * r * 1.6 + Vector3(0, 0, face * 0.008), Vector3((k - 3) * 0.12, 0, face).normalized(), dye.darkened(0.07 * (k % 2)))


## Salt, raked up: it stands as steep as it can, and has slid here and there.
static func heap(r: float, tall: float, seeds := 1, dye := SALT) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = seeds
	noise.frequency = 1.6
	const ROUND := 26
	const UP := 9
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % ROUND) / ROUND
		var t := j / float(UP)
		var out := r * (1.0 - t) * (1.0 + 0.16 * noise.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0 + t))
		return Vector3(cos(a) * out, tall * (t - 0.10 * sin(PI * t)) * (1.0 - 0.18 * t * t) + 0.04 * noise.get_noise_3d(cos(a) * 3.0, t * 4.0, sin(a) * 3.0) * (1.0 - t), sin(a) * out)
	for i in ROUND:
		for j in UP:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var p: Vector3 = at.call(i + q.x, j + q.y)
				var side: Vector3 = at.call(i + q.x + 1, mini(j + q.y, UP - 1)) - at.call(i + q.x + ROUND - 1, mini(j + q.y, UP - 1))
				var up: Vector3 = at.call(i + q.x, mini(j + q.y + 1, UP)) - at.call(i + q.x, maxi(j + q.y - 1, 0))
				var n := up.cross(side).normalized()
				st.set_normal(n if n.y > 0.0 else -n)
				st.set_uv(Vector2(p.x, p.z))
				st.set_color(Palette._tone(dye, 0))
				st.add_vertex(p)
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


static func rake() -> Array:
	var out := []
	FireHut._log(out, Vector3(0, 0.05, 0), Vector3(0, 1.75, 0), 0.018, TeaHouse.PINE)
	TeaHouse._put(out, Vector3(0.05, 0.10, 0.74), TeaHouse.PINE.darkened(0.1), Vector3(0, 0.07, 0))
	for k in 9:
		TeaHouse._put(out, Vector3(0.02, 0.09, 0.02), TeaHouse.OAK, Vector3(0, 0.0, (k - 4) * 0.085))
	return out


static func gift() -> Array:
	var out := []
	for k in 2:                                                              # two open sacks
		for row in 4:
			out.append([Palette.cyl_shape([0.17, 0.185, 0.18, 0.15][row], [0.155, 0.17, 0.185, 0.18][row], 0.10, Color("dccdb2").darkened(0.05 * (row % 2))), Transform3D(Basis(), Vector3(-0.20 + k * 0.40, 0.05 + row * 0.095, 0.02 - k * 0.07))])
		out.append([heap(0.145, 0.12, 3 + k), Transform3D(Basis(), Vector3(-0.20 + k * 0.40, 0.41, 0.02 - k * 0.07))])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	for k in 3:
		_shell_at(st, Vector3(-0.12 + k * 0.12, 0.18 + 0.03 * (k % 2), 0.215), 0.035, [Color("ffe9dc"), Color("f7c3bd"), Color("fff8ee")][k])
	return [out, st.commit()]


static func furnish(v: GatheringView, house: Node3D, sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var out := []
	var last: MeshInstance3D
	for k in PANS.size():
		var at := _ground(house, PANS[k].x, PANS[k].y)
		_rim(out, at)
		last = MeshInstance3D.new()
		last.mesh = PlaneMesh.new()
		last.mesh.size = PAN
		last.material_override = _brine()
		last.position = at + Vector3(0, 0.075, 0)
		last.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		last.set_instance_shader_parameter("dye", Vector3(DYES[k].r, DYES[k].g, DYES[k].b))
		last.set_instance_shader_parameter("crust", CRUST[k])
		last.visibility_range_end = 160.0
		house.add_child(last)
	var deck := _ground(house, HEAPS.x, HEAPS.y)
	for k in 6:
		TeaHouse._put(out, Vector3(1.55, 0.06, 0.55), DRIFT.darkened(0.05 * (k % 3)), deck + Vector3(0, 0.05, (k - 2.5) * 0.57))
	for k in 3:
		out.append([heap([0.62, 0.70, 0.55][k], [0.62, 0.74, 0.50][k], k + 9), Transform3D(Basis(), deck + Vector3([0.05, -0.04, 0.08][k], 0.07, (k - 1) * 1.12))])
	for part: Array in rake():
		out.append([part[0], Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, -0.20), Vector3(3.02, _ground(house, 3.02, 0.9).y + 0.05, 0.9)) * part[1]])
	for k in 2:
		var at := _ground(house, -3.45, -0.6 + k * 0.75)
		for row in 4:
			out.append([Palette.cyl_shape(0.21 + row * 0.012, 0.20 + row * 0.012, 0.09, DRIFT.lightened(0.1).darkened(0.08 * (row % 2))), Transform3D(Basis(), at + Vector3(0, 0.045 + row * 0.088, 0))])
	var seat := _ground(house, LOG.x, LOG.y)                                   # a log that the sea brought
	FireHut._log(out, seat + Vector3(-0.95, 0.20, 0), seat + Vector3(0.95, 0.22, 0), 0.20, DRIFT.lightened(0.1))
	TeaHouse._put(out, Vector3(1.75, 0.05, 0.36), DRIFT.lightened(0.16), seat + Vector3(0, 0.42, 0))
	var pipe := _ground(house, MILL.x, MILL.y)
	var mouth := Vector3(MILL.x - 0.5, sea - 0.25, MILL.y + 11.0)
	FireHut._log(out, pipe + Vector3(0, 0.45, 0.5), mouth, 0.075, DRIFT.darkened(0.15))
	for t: float in [0.28, 0.52, 0.74]:
		var p := (pipe + Vector3(0, 0.45, 0.5)).lerp(mouth, t)
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, p + Vector3(s * 0.05, 0.15, 0), p + Vector3(s * 0.42, -maxf(p.y - _ground(house, p.x, p.z).y, 0.0) - 0.4, 0), 0.07, 0.07, DRIFT.darkened(0.2))
	house.add_child(v._joined(out))
	v._solid(house, Vector3(1.6, 0.9, 3.5), Transform3D(Basis(), deck + Vector3(0, 0.3, 0)))
	var log_ := StaticBody3D.new()
	log_.position = seat
	log_.set_meta("seat", [Vector3(0, 0, 0.12), 0.0, Vector3(0, 0.52, 0.02)])
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.9, 0.45, 0.42)
	shape.position.y = 0.22
	log_.add_child(shape)
	house.add_child(log_)
	for at: Vector2 in NETS:
		var foot := _ground(house, at.x, at.y)
		v._thing(house, BoatHouse.net(), paint, foot + Vector3(0, 0.25, 0), 80.0)
		v._solid(house, Vector3(2.8, 1.9, 0.14), Transform3D(Basis(), foot + Vector3(0, 0.95, 0)))
	for s: float in [-1.0, 1.0]:                                              # two posts, and a string of lights to them
		var foot := _ground(house, s * 7.0, 6.2)
		house.add_child(v._joined([[Palette.cyl_shape(0.055, 0.075, 2.9, DRIFT), Transform3D(Basis(), foot + Vector3(0, 1.4, 0))]]))
		v._thing(house, FireHut._lights(Vector3(s * 2.95, _roof(FRONT) - 0.1, FRONT + 0.2), foot + Vector3(0, 2.8, 0)), paint, Vector3.ZERO, 90.0)
	var mill := Mill.new()
	mill.position = pipe
	mill.main = v.main
	mill.over = _ground(house, PANS[0].x, PANS[0].y).y - pipe.y
	house.add_child(mill)
	v._solid(house, Vector3(1.3, 3.0, 1.3), Transform3D(Basis(), pipe + Vector3(0, 1.5, 0)))
	v._solid(house, Vector3(1.9, 0.9, 0.3), Transform3D(Basis(), pipe + Vector3(1.5, 0.45, -0.15)))
	var comb := Comb.new()
	comb.position = _ground(house, PANS[5].x, PANS[5].y)
	comb.pan = last
	house.add_child(comb)
	v.comb = comb
	v._touch(house, "salt.rake", Vector3(PAN.x, 0.5, PAN.y), comb.position + Vector3(0, 0.2, 0))
	v._touch(house, "salt.bun", Vector3(0.8, 0.6, 0.6), Vector3(1.4, 1.0, -1.75))
	house.add_child(v._steam(Vector3(-1.95, 4.95, -1.95), 0.05, 18, 0.9))
	house.add_child(MushroomHouse.glim(Vector3(0, 1.9, FRONT + 0.6), 7.0, 0.9))


## Sea water that's turning into salt: `crust` says how far it has got.
static func _brine() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("
shader_type spatial;
instance uniform vec3 dye = vec3(0.4, 0.7, 0.75);
instance uniform float crust = 0.0;
instance uniform float raked = -3.0;
varying vec3 here;
float dice(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { here = VERTEX; }
void fragment() {
	vec2 p = here.xz;
	vec2 q = (MODEL_MATRIX * vec4(here, 1.0)).xz;
	float n = soft(q * 2.3) * 0.5 + soft(q * 6.1) * 0.3 + soft(q * 19.0) * 0.2;
	float rim = 1.0 - smoothstep(0.0, 0.45, min(2.1 - abs(p.x), 0.95 - abs(p.y)));
	float salt = smoothstep(0.96 - crust, 1.10 - crust, n * 0.85 + rim * 0.38);
	float done = smoothstep(raked + 0.12, raked - 0.12, p.x);
	float line = sin((p.y + 0.05 * sin(p.x * 3.0)) * 74.0);
	float grain = soft(q * 90.0);
	vec3 white = vec3(0.93, 0.92, 0.91) * (0.90 + 0.10 * grain);
	white *= 1.0 - 0.13 * done * smoothstep(-0.2, 0.9, line);
	vec3 water = SRGB(dye);
	ALBEDO = mix(water * (0.86 + 0.14 * n), white, salt);
	ROUGHNESS = mix(0.07, 0.72, salt);
	SPECULAR = mix(0.6, 0.35, salt);
	float t = TIME * 0.9;
	vec3 lean = vec3(sin(q.x * 7.0 + t) + sin(q.y * 11.0 - t * 1.3), 0.0, cos(q.y * 8.0 + t * 0.8)) * 0.012 * (1.0 - salt);
	lean += vec3(0.0, 0.0, cos((p.y + 0.05 * sin(p.x * 3.0)) * 74.0)) * 0.22 * done * salt;
	lean += vec3(soft(q * 24.0) - 0.5, 0.0, soft(q * 24.0 + 7.0) - 0.5) * 0.35 * salt * (1.0 - done);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + lean), 0.0)).xyz);
}
".replace("SRGB(dye)", "pow(dye, vec3(2.2))"))
	return mat


static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	return GatheringView._ground(house, x, z)


## It turns with the wind, and lifts the sea a little at a time.
class Mill extends Node3D:
	const HUB := Vector3(0, 3.55, 0.62)
	var main: Node
	var over := 0.0
	var _sails: Node3D
	var _rod: MeshInstance3D
	var _fall: MeshInstance3D
	var _turn := 0.0

	func _ready() -> void:
		var out := []
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				TeaHouse._beam(out, Vector3(x * 0.68, -0.15, z * 0.68), Vector3(x * 0.24, 3.4, z * 0.24), 0.11, 0.11, SaltHut.DRIFT)
		for row in 4:
			var y := 0.35 + row * 0.85
			var w := lerpf(0.66, 0.26, y / 3.5)
			for s: float in [-1.0, 1.0]:
				TeaHouse._beam(out, Vector3(-w, y, s * w), Vector3(w, y, s * w), 0.07, 0.07, SaltHut.DRIFT.darkened(0.1))
				TeaHouse._beam(out, Vector3(s * w, y, -w), Vector3(s * w, y, w), 0.07, 0.07, SaltHut.DRIFT.darkened(0.1))
				if row < 3:
					var v := lerpf(0.66, 0.26, (y + 0.85) / 3.5)
					TeaHouse._beam(out, Vector3(-w, y, s * w), Vector3(v, y + 0.85, s * v), 0.05, 0.05, SaltHut.DRIFT.darkened(0.16))
		TeaHouse._put(out, Vector3(0.62, 0.56, 0.86), SaltHut.LIME, Vector3(0, 3.60, 0))
		for s: float in [-1.0, 1.0]:
			TeaHouse._block(out, Vector3(0.52, 0.05, 1.02), SaltHut.GREY, Transform3D(Basis(Vector3.BACK, -s * 0.72), Vector3(s * 0.19, 4.02, 0)))
		TeaHouse._beam(out, Vector3(0, 3.62, -0.4), Vector3(0, 3.66, -1.25), 0.06, 0.06, SaltHut.DRIFT)
		TeaHouse._put(out, Vector3(0.03, 0.55, 0.62), SaltHut.BLUE, Vector3(0, 3.68, -1.45))
		out.append([Palette.cyl_shape(0.17, 0.19, 0.95, SaltHut.DRIFT.darkened(0.12)), Transform3D(Basis(), Vector3(0, 0.42, 0))])
		for y: float in [0.14, 0.72]:
			out.append([Palette.cyl_shape(0.20, 0.20, 0.05, Color("6b6570")), Transform3D(Basis(), Vector3(0, y, 0))])
		var to := Vector3(2.62, over + 0.46, -0.2)                             # the trough
		var from := Vector3(0.1, 0.72, -0.2)
		TeaHouse._beam(out, from, to, 0.24, 0.035, SaltHut.DRIFT.darkened(0.1))
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, from + Vector3(0, 0.06, s * 0.12), to + Vector3(0, 0.06, s * 0.12), 0.03, 0.14, SaltHut.DRIFT)
			TeaHouse._beam(out, Vector3(1.55, 0.52, -0.2 + s * 0.05), Vector3(1.55, -0.1, -0.2 + s * 0.28), 0.06, 0.06, SaltHut.DRIFT)
		add_child(GatheringView._joined(out))
		var wet := StandardMaterial3D.new()
		wet.albedo_color = Color(0.62, 0.84, 0.88, 0.62)
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wet.roughness = 0.08
		var run := MeshInstance3D.new()
		run.mesh = BoxMesh.new()
		run.mesh.size = Vector3(from.distance_to(to), 0.03, 0.20)
		run.transform = Transform3D(Basis(Vector3.BACK, atan2(to.y - from.y, to.x - from.x)), (from + to) * 0.5 + Vector3(0, 0.045, 0))
		run.material_override = wet
		run.visibility_range_end = 60.0
		add_child(run)
		_fall = MeshInstance3D.new()
		_fall.mesh = CylinderMesh.new()
		_fall.mesh.top_radius = 0.07
		_fall.mesh.bottom_radius = 0.035
		_fall.mesh.height = 0.40
		_fall.mesh.radial_segments = 10
		_fall.position = to + Vector3(0.05, -0.19, 0)
		_fall.material_override = wet
		_fall.visibility_range_end = 60.0
		add_child(_fall)
		_rod = GatheringView._joined([[Palette.cyl_shape(0.022, 0.022, 2.7, Color("6b6570")), Transform3D()]])
		add_child(_rod)
		_sails = Node3D.new()
		_sails.position = HUB
		add_child(_sails)
		var arms := []
		FireHut._log(arms, Vector3(0, 0, -0.25), Vector3(0, 0, 0.12), 0.09, SaltHut.DRIFT.darkened(0.2))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		TownKit.kind(st, TownKit.MATTE)
		for k in 6:
			var b := Basis(Vector3.BACK, TAU * k / 6.0)
			TeaHouse._beam(arms, Vector3.ZERO, b * Vector3(0, 1.72, 0), 0.045, 0.05, SaltHut.DRIFT)
			var dye: Color = [Color("fff6ea"), Color("f3c4c6")][k % 2]
			for j in 6:                                                         # cloth, with the wind in it
				var at := func(t: float, u: float) -> Vector3: return b * Vector3(u * lerpf(0.20, 0.74, t), lerpf(0.28, 1.66, t), 0.05 + 0.17 * sin(PI * u) * (0.4 + 0.6 * t))
				var t0 := j / 6.0
				var t1 := (j + 1) / 6.0
				for i in 4:
					var u0 := i / 4.0
					var u1 := (i + 1) / 4.0
					for face: float in [-1.0, 1.0]:
						var n := (b * Vector3(-0.5 * cos(PI * (u0 + u1) * 0.5), 0.0, 1.0)).normalized() * face
						TownKit.tri(st, at.call(t0, u0), at.call(t0, u1), at.call(t1, u1), n, dye)
						TownKit.tri(st, at.call(t0, u0), at.call(t1, u1), at.call(t1, u0), n, dye)
		_sails.add_child(GatheringView._joined(arms))
		var cloth := MeshInstance3D.new()
		cloth.mesh = st.commit()
		cloth.material_override = TownGrowth._material(TownKit.PAINT)
		_sails.add_child(cloth)

	func _process(delta: float) -> void:
		if main.player.global_position.distance_to(global_position) > 160.0:
			return
		var wind := 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.00021)
		_turn += delta * wind * 1.7
		_sails.rotation.z = -_turn
		_rod.position = Vector3(0, 2.15 + 0.12 * sin(_turn * 2.0), 0)
		var much := 0.75 + 0.25 * sin(_turn * 2.0)
		_fall.scale = Vector3(much, 1, much)


## The rake that goes over the last pan by itself, when she lifts a hand.
class Comb extends Node3D:
	const LONG := 3.4
	var pan: MeshInstance3D
	var _rake: MeshInstance3D
	var _heap: MeshInstance3D
	var _t := -1.0

	func _ready() -> void:
		_rake = GatheringView._joined(SaltHut.rake())
		_rake.material_overlay = Arcane.born()
		_rake.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		_rake.set_instance_shader_parameter("light", 0.0)
		add_child(_rake)
		_heap = MeshInstance3D.new()
		_heap.mesh = SaltHut.heap(0.44, 0.40, 21)
		_heap.position = Vector3(1.62, 0.07, 0)
		_heap.visible = false
		add_child(_heap)
		_rake.transform = _home()

	func _home() -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.10), Vector3(-2.02, 0.10, -0.2))

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		return true

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		_t += delta
		var k := clampf((_t - 0.5) / LONG, 0.0, 1.0)
		var x := lerpf(-1.95, 1.35, smoothstep(0.0, 1.0, k))
		var up := smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(LONG + 0.5, LONG + 1.7, _t))
		var home := _home()
		var way := Transform3D(Basis(Vector3.BACK, 0.42), Vector3(x, 0.10 + 0.012 * sin(_t * 9.0), 0.10 * sin(_t * 2.6)))
		_rake.transform = home.interpolate_with(way, up)
		if _t > LONG + 0.5:
			_rake.position.y += 0.5 * sin(PI * clampf((_t - LONG - 0.5) / 1.2, 0.0, 1.0))
		_rake.set_instance_shader_parameter("light", 0.55 * up)
		var fresh := smoothstep(70.0, 100.0, _t)                             # and slowly the salt closes over it again
		pan.set_instance_shader_parameter("raked", x if k < 1.0 else lerpf(3.0, -3.0, fresh))
		var big := smoothstep(0.1, 1.0, k) * (1.0 - fresh)
		_heap.visible = big > 0.02
		_heap.position.x = maxf(x + 0.27, -1.6) if k < 1.0 else 1.62
		_heap.scale = Vector3.ONE * maxf(big, 0.02)
		if _t > 101.0:
			_t = -1.0


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * _ground(house, x, z), g.basis * way_, what]
	var on := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way_, what]
	return {
		"keep": [on.call(0.3, -1.7, Vector3(1, 0, 0), "idle"), on.call(-1.2, -1.2, Vector3(-0.8, 0, -0.8), "idle"), on.call(1.7, 3.0, Vector3(0, 0, 1), "idle"), out.call(-2.2, 6.2, Vector3(0, 0, 1), "idle"), out.call(5.95, 10.2, Vector3(1, 0, 0), "kneel")],
		"rake": [out.call(0.38, 8.0, Vector3(1, 0, 0), "kneel"), out.call(5.8, 9.9, Vector3(-1, 0, 0), "kneel"), out.call(-0.38, 10.2, Vector3(-1, 0, 0), "idle"), out.call(5.95, 8.2, Vector3(1, 0, 0), "kneel"), out.call(-5.8, 8.2, Vector3(1, 0, 0), "kneel"), out.call(0.38, 10.3, Vector3(1, 0, 0), "talk")],
		"nets": [out.call(6.2, 13.95, Vector3(0, 0, 1), "idle"), out.call(-4.5, 14.95, Vector3(0, 0, 1), "kneel"), out.call(-7.6, 10.9, Vector3(0, 0, 1), "idle"), out.call(7.5, 13.95, Vector3(0, 0, 1), "kneel")],
		"play": [out.call(2.9, 16.9, Vector3(0.2, 0, 1), "kneel"), out.call(-1.7, 17.1, Vector3(-0.2, 0, 1), "idle"), out.call(-0.2, 14.4, Vector3(0.1, 0, -1), "kneel"), out.call(3.4, 14.4, Vector3(0, 0, -1), "kneel")],
		"rest": [out.call(-0.15, LOG.y + 0.02, Vector3.BACK, "sit"), out.call(0.75, LOG.y + 0.02, Vector3.BACK, "sit"), out.call(1.9, 17.2, Vector3(-0.2, 0, 1), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 3.9 and p.z > -3.8 and p.z < 5.6 or absf(p.x) < 6.0 and p.z > 6.2 and p.z < 13.8 or open and (absf(p.x) < 9.2 and p.z > 5.0 and p.z < 18.0)


static func way(p: Vector2, t: Vector2) -> Vector2:
	var here := _in(p)
	var there := _in(t)
	if here and there:
		if (p.y < WALL) == (t.y < WALL):
			return t
		var side := 2.75 if p.y > WALL else 1.0
		return Vector2(0, 1.0 if p.y > WALL else 2.75) if absf(p.x) < 0.2 else Vector2(0, side)
	if here:
		if p.y < WALL:
			return Vector2(0, 2.75) if absf(p.x) < 0.2 else Vector2(0, 1.0)
		return Vector2(0, FRONT + 0.9) if absf(p.x) < 0.3 else Vector2(0, 2.95)
	if absf(p.x) < 0.5 and p.y < FRONT + 1.0:
		return Vector2(0, 2.75) if there else t if p.y > FRONT + 0.7 and p.y < 4.7 and Gathering._open(p, t, THINGS) else Vector2(0, FRONT + 1.2)
	return Gathering.around("salt", p, Vector2(0, FRONT + 0.85) if there else t, THINGS, TURNS)


static func _in(p: Vector2) -> bool:
	return absf(p.x) < 2.8 and p.y > BACK and p.y < FRONT + 0.05
