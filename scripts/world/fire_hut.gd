class_name FireHut
extends RefCounted
## The hut on Frostpeak, as Gathering builds it: round logs laid crosswise at the corners, a steep roof with the snow
## on it, and a big fire in front. The floor is y = 0, and the fire is ahead, at +Z.

const WIDE := 3.0
const BACK := -2.6
const FRONT := 2.2
const RIDGE := 5.0
const EAVES := 3.75
const SLOPE := 0.88
const LOG := Color("8f6746")
const SNOW := Color("f4f8ff")
const ICE := Color("bfe2f2")
const TRIM := Color("f3ece0")
const DOOR := Color("a8504a")
const FIRE := Vector2(0.0, 7.4)
const SEATS := [0.35, 1.75, 3.35, 4.75]        # where the logs lie round the fire
const GATE := Vector2(-8.8, 13.2)
const TOWN := "Firewood\nfrom Frostpeak"
const THINGS := [Rect2(-3.6, -3.2, 7.2, 5.9), Rect2(1.75, 2.6, 1.5, 1.3), Rect2(-1.1, 6.3, 2.2, 2.2), Rect2(3.9, 1.0, 1.7, 2.7), Rect2(-6.2, 1.2, 2.2, 1.9), Rect2(-5.05, 4.75, 0.9, 0.9), Rect2(2.38, 7.45, 0.37, 1.65), Rect2(-1.3, 9.82, 1.7, 0.3), Rect2(-2.75, 6.05, 0.33, 1.7), Rect2(-0.77, 4.7, 1.72, 0.32)]
const TURNS := [Vector2(-0.2, 4.4), Vector2(1.4, 4.5), Vector2(3.6, 4.5), Vector2(-3.8, 4.0), Vector2(-3.8, 6.0), Vector2(-5.4, 4.3), Vector2(-5.4, 6.1), Vector2(-2.0, 5.2), Vector2(2.4, 5.6), Vector2(-3.4, 7.6), Vector2(3.4, 7.6), Vector2(3.1, 9.6), Vector2(-1.9, 9.6), Vector2(1.4, 10.0), Vector2(0, 10.7), Vector2(1.6, 6.0), Vector2(1.55, 9.0), Vector2(-1.6, 8.8), Vector2(-1.6, 5.9)]
const WHO := [
	[8.0, 21.6, "keep", "o"], [8.0, 17.2, "wood", "a"], [8.5, 17.0, "ice", "a"],
	[14.0, 18.8, "play", "c"], [16.0, 21.8, "rest", "a"], [16.5, 21.4, "rest", "o"],
]
const TALK := [
	["“Put another log on.” “I put one on.” “Put another one on”", "“Listen.” “I can't hear anything.” “That's what I mean”", "“How cold is it?” “The good sort of cold”", "Somebody's stamping the snow off their boots"],
	["“Is that Moonwell down there?” “The small lights, there. Yes”", "“Come closer. There's room”", "“Hold the cup in both hands. That's half of it”", "“I was only going to stay until I was warm.” “And?” “I'm still getting warm”"],
	["“Tell the one about the bear.” “There wasn't a bear.” “Tell it anyway”", "“You can see every single star from here”", "The fire cracks, and nobody says anything for a while"],
]
const INSIDE := [
	["wood_stove", Vector3(-2.2, 0, -2.0), 0.0], ["table", Vector3(1.7, 0, -1.9), 0.0], ["stool", Vector3(1.3, 0, -1.0), 0.0], ["stool", Vector3(2.2, 0, -1.0), 0.4], ["rug", Vector3(-0.2, 0.005, -0.4), 0.0],
	["shelf", Vector3(1.7, 1.55, -2.42), 0.0], ["tea_set", Vector3(1.6, 0.78, -1.85), 0.3], ["bench", Vector3(-2.45, 0, 0.3), PI / 2.0], ["barrel", Vector3(2.5, 0, 1.55), 0.0], ["candle", Vector3(2.15, 0.78, -2.0), 0.0],
]
const LANTERNS := [Vector3(0, 2.6, -0.4), Vector3(0.95, 2.55, FRONT + 0.72)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := TeaHouse.stones(true, WIDE - 0.3, BACK + 0.25, FRONT - 0.25)
	for post: Array in [[Vector3(-WIDE, -0.15, BACK), 1.7, 0.08], [Vector3(WIDE, -0.15, BACK), 2.3, -0.05], [Vector3(-WIDE, -0.15, FRONT), 0.9, -0.1]]:
		TeaHouse._block(out, Vector3(0.18, post[1], 0.18), TeaHouse.OLD, Transform3D(Basis(Vector3.BACK, post[2]), post[0] + Vector3(0, post[1] * 0.5, 0)))
	for k in 3:
		_log(out, Vector3(-1.6 + k * 0.4, -0.12, -1.0 + k * 0.7), Vector3(0.8 + k * 0.5, -0.12, -0.2 + k * 0.5), 0.12, TeaHouse.OLD)
	_hearth(out)
	return out


static func parts(k: int, _sea: float) -> Array:
	return TeaHouse.stones(false, WIDE - 0.3, BACK + 0.25, FRONT - 0.25) + _frame() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 0.6) / 5.6, 0.0, 1.0)


static func _log(out: Array, a: Vector3, b: Vector3, r: float, dye: Color) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	out.append([Palette.cyl_shape(r, r, snappedf(a.distance_to(b), 0.02), dye), Transform3D(Basis(side, way, side.cross(way)), (a + b) * 0.5)])


## The ring of stones that the fire's in, and always was.
static func _hearth(out: Array) -> void:
	for k in 13:
		var a := TAU * k / 13.0
		TeaHouse._block(out, Vector3(0.40, 0.30 + 0.05 * (k % 3), 0.28), TeaHouse.STONE.darkened(0.14 + 0.06 * (k % 3)), Transform3D(Basis(Vector3.UP, -a + PI / 2.0 + 0.1 * (k % 2)), Vector3(FIRE.x + cos(a) * 0.88, -0.17, FIRE.y + sin(a) * 0.88)))


static func _roof(x: float) -> float:
	return RIDGE - SLOPE * absf(x)


## The floor, and the walls: log on log, crossing at the corners.
static func _frame() -> Array:
	var out := []
	_hearth(out)
	for k in 18:
		TeaHouse._put(out, Vector3(5.9, 0.07, 0.264), TeaHouse.PINE.darkened([0.12, 0.2, 0.15, 0.24][k * 3 % 4]), Vector3(0, -0.035, BACK + 0.14 + k * 0.268))
	TeaHouse._put(out, Vector3(1.9, 0.14, 0.50), TeaHouse.STONE.darkened(0.08), Vector3(0, -0.20, FRONT + 0.52))
	for row in 10:
		var y := 0.13 + row * 0.245
		var dye := LOG.darkened([0.0, 0.08, 0.04, 0.12][row * 3 % 4])
		for z: float in [BACK, FRONT]:
			if z > 0.0 and y < 2.16:
				for s: float in [-1.0, 1.0]:
					if y > 0.95 and y < 1.75:              # a window either side of the door
						_log(out, Vector3(s * 0.72, y, z), Vector3(s * 1.24, y, z), 0.132, dye)
						_log(out, Vector3(s * 2.16, y, z), Vector3(s * (WIDE + 0.32), y, z), 0.132, dye)
					else:
						_log(out, Vector3(s * 0.72, y, z), Vector3(s * (WIDE + 0.32), y, z), 0.132, dye)
			else:
				_log(out, Vector3(-WIDE - 0.32, y, z), Vector3(WIDE + 0.32, y, z), 0.132, dye)
		for x: float in [-WIDE, WIDE]:
			_log(out, Vector3(x, y - 0.12, BACK - 0.32), Vector3(x, y - 0.12, FRONT + 0.32), 0.132, dye.darkened(0.05))
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.14, 2.16, 0.34), TeaHouse.OAK, Vector3(s * 0.72, 1.08, FRONT))
	TeaHouse._put(out, Vector3(1.6, 0.14, 0.34), TeaHouse.OAK, Vector3(0, 2.18, FRONT))
	for y: float in [2.42, 3.7]:
		for s: float in [-1.0, 1.0]:
			_log(out, Vector3(s * (RIDGE - 0.36 - y) / SLOPE, y, BACK - 0.6), Vector3(s * (RIDGE - 0.36 - y) / SLOPE, y, FRONT + 0.95), 0.10, LOG.darkened(0.1))
	_log(out, Vector3(0, RIDGE - 0.2, BACK - 0.6), Vector3(0, RIDGE - 0.2, FRONT + 0.95), 0.12, LOG.darkened(0.1))
	for i in 7:
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, Vector3(0, _roof(0) - 0.06, BACK - 0.45 + i * 0.95), Vector3(s * EAVES, _roof(EAVES) - 0.06, BACK - 0.45 + i * 0.95), 0.09, 0.11, TeaHouse.OAK.lightened(0.04))
	return out


static func _shell() -> Array:
	var out := []
	var mid := (BACK + FRONT) * 0.5 + 0.15
	for s: float in [-1.0, 1.0]:
		for k in 21:                                                       # long split boards, from the ridge down
			var z := BACK - 0.55 + k * 0.302
			var low := EAVES + 0.06 * ((k * 5) % 3)
			TeaHouse._beam(out, Vector3(0, _roof(0) + 0.02, z), Vector3(s * low, _roof(low) + 0.02, z), 0.285, 0.045, LOG.darkened([0.16, 0.24, 0.12, 0.28, 0.2][k * 3 % 5]))
		for z: float in [BACK - 0.68, FRONT + 1.0]:
			TeaHouse._beam(out, Vector3(-s * 0.32, _roof(0) + 0.32, z), Vector3(s * (EAVES + 0.1), _roof(EAVES + 0.1) + 0.02, z), 0.07, 0.24, DOOR)
		out.append([_snow(s), Transform3D(Basis(), Vector3(0, 0, mid))])
	for z: float in [BACK - 0.02, FRONT + 0.02]:                              # boards standing up, under the roof
		var behind := z - signf(z) * 0.05
		for k in 9:                                                         # and boards lying down behind them, so no daylight comes through
			var y := 2.50 + k * 0.27
			TeaHouse._put(out, Vector3(snappedf(minf(2.0 * (RIDGE - 0.12 - y) / SLOPE, 5.9), 0.01), 0.28, 0.05), LOG.darkened(0.06 + 0.05 * (k % 2)), Vector3(0, y, behind))
		for k in 19:
			var x := (k - 9) * 0.282
			var top := _roof(absf(x) + 0.14) - 0.12
			if top > 2.62:
				TeaHouse._put(out, Vector3(0.27, snappedf(top - 2.50, 0.01), 0.07), LOG.lightened(0.04).darkened([0.0, 0.08, 0.04][k % 3]), Vector3(x, (top + 2.50) * 0.5, z))
	for s: float in [-1.0, 1.0]:                                           # shutters, and a frame
		TeaHouse._put(out, Vector3(0.98, 0.09, 0.40), TRIM, Vector3(s * 1.70, 0.90, FRONT + 0.02))
		TeaHouse._put(out, Vector3(0.98, 0.09, 0.34), TRIM, Vector3(s * 1.70, 1.80, FRONT + 0.02))
		TeaHouse._put(out, Vector3(0.05, 0.82, 0.06), TRIM, Vector3(s * 1.70, 1.35, FRONT + 0.05))
		TeaHouse._put(out, Vector3(0.88, 0.05, 0.06), TRIM, Vector3(s * 1.70, 1.35, FRONT + 0.05))
		for t: float in [-0.68, 0.68]:
			TeaHouse._put(out, Vector3(0.40, 0.84, 0.045), DOOR, Vector3(s * 1.70 + t, 1.35, FRONT + 0.165))
			for y: float in [1.08, 1.62]:
				TeaHouse._put(out, Vector3(0.36, 0.06, 0.02), DOOR.darkened(0.14), Vector3(s * 1.70 + t, y, FRONT + 0.195))
	for k in 5:                                                            # the door, standing open
		TeaHouse._block(out, Vector3(0.05, 2.05, 0.245), DOOR.darkened([0.0, 0.05, 0.02][k % 3]), Transform3D(Basis(), Vector3(-0.72, 1.04, FRONT + 0.30 + k * 0.25)))
	for y: float in [0.4, 1.7]:
		TeaHouse._put(out, Vector3(0.03, 0.11, 1.2), DOOR.darkened(0.14), Vector3(-0.68, y, FRONT + 0.80))
	for row in 17:                                                         # the chimney, up the outside
		var turn := 0.05 * (row % 2) - 0.025
		var big := 1.05 if row < 6 else 0.82 if row < 8 else 0.66
		TeaHouse._block(out, Vector3(big, 0.33, big * 0.8), TeaHouse.STONE.darkened([0.06, 0.14, 0.10, 0.18][row * 3 % 4]), Transform3D(Basis(Vector3.UP, turn), Vector3(-2.2, -0.3 + row * 0.335, BACK - 0.62)))
	TeaHouse._put(out, Vector3(0.84, 0.10, 0.70), TeaHouse.STONE.darkened(0.2), Vector3(-2.2, 5.28, BACK - 0.62))
	return out


## Snow on the roof, thick at the ridge, that has slid a little and hangs over the edge here and there.
static func _snow(s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := (FRONT - BACK) * 0.5 + 0.78
	var n := Vector3(s * SLOPE, 1, 0).normalized()
	var along := 26
	var down := 12
	var at := func(i: int, j: int) -> Vector3:
		var z := lerpf(-half, half, i / float(along))
		var reach := EAVES * (0.965 + 0.05 * sin(i * 0.52 + s) + 0.02 * sin(i * 0.23 + 1.0))
		var t := j / float(down)
		var x := reach * t
		var thick := (0.17 + 0.035 * sin(i * 0.8 + j * 0.7) + 0.02 * sin(i * 1.7 - j)) * sqrt(clampf((1.0 - t) * 6.0, 0.0, 1.0)) * sqrt(clampf(minf(i, along - i) / 1.6, 0.0, 1.0))
		return Vector3(s * x, _roof(x) + 0.035, z) + n * thick
	var dye := Palette._tone(SNOW, 0)
	for i in along:
		for j in down:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] if s < 0.0 else [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var p: Vector3 = at.call(i + q.x, j + q.y)
				var a: Vector3 = at.call(mini(i + q.x + 1, along), j + q.y) - at.call(maxi(i + q.x - 1, 0), j + q.y)
				var b: Vector3 = at.call(i + q.x, mini(j + q.y + 1, down)) - at.call(i + q.x, maxi(j + q.y - 1, 0))
				var up := a.cross(b).normalized()
				st.set_normal(up if up.y > 0.0 else -up)
				st.set_uv(Vector2(p.x, p.z))
				st.set_color(dye)
				st.add_vertex(p)
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


static func panes() -> Array:
	return [[Vector3(-1.70, 1.35, FRONT), 0.0, Vector2(0.92, 0.86), false], [Vector3(1.70, 1.35, FRONT), 0.0, Vector2(0.92, 0.86), false]]


static func solids(v: GatheringView, house: Node3D, _walls: bool, _sea: float) -> void:
	v._solid(house, Vector3(6.0, 1.2, 4.8), Transform3D(Basis(), Vector3(0, -0.6, -0.2)))
	v._solid(house, Vector3(1.9, 0.2, 0.9), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, -0.22, FRONT + 0.58)))
	v._solid(house, Vector3(6.6, 2.6, 0.28), Transform3D(Basis(), Vector3(0, 1.3, BACK)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.28, 2.6, 4.9), Transform3D(Basis(), Vector3(s * WIDE, 1.3, -0.2)))
		v._solid(house, Vector3(2.5, 2.6, 0.28), Transform3D(Basis(), Vector3(s * 2.0, 1.3, FRONT)))
	v._solid(house, Vector3(1.9, 0.5, 1.9), Transform3D(Basis(), Vector3(FIRE.x, -0.1, FIRE.y)))
	if not _walls:
		return
	v._solid(house, Vector3(0.12, 2.1, 1.25), Transform3D(Basis(), Vector3(-0.74, 1.05, FRONT + 0.80)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(6.3, 0.16, EAVES * 1.33), Transform3D(Basis(Vector3.UP, s * PI / 2.0) * Basis(Vector3.RIGHT, atan(SLOPE)), Vector3(s * EAVES * 0.5, _roof(EAVES * 0.5) + 0.02, 0.0)))


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var winter := [Color("f4f8ff"), Color("d9566a"), Color("ffd9a0")]
	TownKit.garland(st, Vector3(-1.0, 2.44, FRONT + 0.24), Vector3(1.0, 2.44, FRONT + 0.24), 0.12, Vector3.BACK, winter, rng, 0.17)
	TownKit.kind(st, TownKit.MATTE)
	for s: float in [-1.0, 1.0]:                          # icicles, where the snow has come to the edge
		for k in 17:
			var z := BACK - 0.45 + k * 0.38 + rng.randf_range(-0.12, 0.12)
			var top := Vector3(s * (EAVES + 0.02), _roof(EAVES) - 0.03, z)
			TownKit.tube(st, top, top - Vector3(0, rng.randf_range(0.10, 0.42), 0), 0.026, 0.002, ICE.lightened(0.3), 6)
	TownKit.kind(st, TownKit.BRASS)                       # a star on the ridge, for whoever is still on the way
	var top := Vector3(0, RIDGE + 0.32, FRONT + 1.0)
	TownKit.tube(st, top - Vector3(0, 0.2, 0), top + Vector3(0, 0.36, 0), 0.02, 0.016, Color("e0b060"))
	for k in 5:
		var a := TAU * k / 5.0 + PI / 2.0
		var tip := top + Vector3(cos(a), sin(a), 0) * 0.27 + Vector3(0, 0.55, 0)
		for t: float in [-1.0, 1.0]:
			var by := top + Vector3(cos(a + t * PI / 5.0), sin(a + t * PI / 5.0), 0) * 0.11 + Vector3(0, 0.55, 0)
			for face: float in [-1.0, 1.0]:
				TownKit.tri(st, tip, by, top + Vector3(0, 0.55, face * 0.05), Vector3(0, 0, face), Color("e0b060"))
	return st.commit()


## Firewood, split and stacked: so many wide and so many high.
static func stack(many: int, high: int) -> Array:
	var out := []
	for row in high:
		for k in many - row % 2:
			var x := (k - (many - 1 - row % 2) * 0.5) * 0.205
			_log(out, Vector3(x, 0.10 + row * 0.18, -0.38), Vector3(x, 0.10 + row * 0.18, 0.38), 0.098, LOG.darkened([0.0, 0.12, 0.05, 0.18, 0.08][(k * 3 + row) % 5]))
	return out


static func gift() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	TownKit.garland(st, Vector3(-0.42, 0.62, 0.42), Vector3(0.42, 0.62, 0.42), 0.12, Vector3.BACK, [Color("f4f8ff"), Color("d9566a")], rng, 0.10)
	return [stack(5, 3), st.commit()]


static func _seat(k: int) -> Vector3:
	return Vector3(FIRE.x + cos(SEATS[k]) * 2.35, 0, FIRE.y + sin(SEATS[k]) * 2.35)


static func furnish(v: GatheringView, house: Node3D, _sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var out := []
	for k in SEATS.size():                                                 # half a log each, with the bark on underneath
		var at := _seat(k)
		at.y = _ground(house, at.x, at.z).y
		var turn := Basis(Vector3.UP, -SEATS[k])
		_log(out, at + turn * Vector3(0, 0.22, -0.85), at + turn * Vector3(0, 0.22, 0.85), 0.21, LOG.darkened(0.2))
		TeaHouse._block(out, Vector3(0.40, 0.06, 1.66), TeaHouse.PINE, Transform3D(turn, at + Vector3(0, 0.42, 0)))
		var seat := StaticBody3D.new()
		seat.transform = Transform3D(Basis(Vector3.UP, -SEATS[k] - PI / 2.0), at)
		seat.set_meta("seat", [Vector3(0, 0, 0.12), 0.0, Vector3(0, 0.52, 0.02)])
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.7, 0.45, 0.42)
		shape.position.y = 0.22
		seat.add_child(shape)
		house.add_child(seat)
	var pile := _ground(house, 4.75, 2.35)
	for part: Array in stack(12, 6):
		out.append([part[0], Transform3D(Basis(Vector3.UP, PI / 2.0), pile) * part[1]])
	for z: float in [-1.28, 1.28]:
		TeaHouse._put(out, Vector3(0.09, 1.5, 0.09), TeaHouse.OAK, pile + Vector3(0, 0.6, z))
	var block := _ground(house, -4.6, 5.2)                                    # to split it on
	out.append([Palette.cyl_shape(0.30, 0.34, 0.52, LOG.darkened(0.15)), Transform3D(Basis(), block + Vector3(0, 0.24, 0))])
	TeaHouse._beam(out, block + Vector3(0.02, 0.62, 0.0), block + Vector3(-0.55, 1.05, 0.12), 0.045, 0.045, TeaHouse.PINE)
	TeaHouse._block(out, Vector3(0.10, 0.24, 0.05), Color("4b4854"), Transform3D(Basis(Vector3.BACK, 0.65), block + Vector3(0.02, 0.58, 0.0)))
	var sled := _ground(house, -5.1, 2.15) - Vector3(0, 0.07, 0)                                    # the sled, with the ice on it
	for z: float in [-0.42, 0.42]:
		TeaHouse._beam(out, sled + Vector3(-0.95, 0.08, z), sled + Vector3(0.85, 0.08, z), 0.07, 0.08, TeaHouse.OAK)
		TeaHouse._beam(out, sled + Vector3(0.83, 0.07, z), sled + Vector3(1.12, 0.38, z), 0.07, 0.08, TeaHouse.OAK)
		for x: float in [-0.7, 0.5]:
			TeaHouse._put(out, Vector3(0.07, 0.22, 0.07), TeaHouse.OAK, sled + Vector3(x, 0.20, z))
	for k in 6:
		TeaHouse._put(out, Vector3(0.24, 0.045, 1.02), TeaHouse.PINE.darkened(0.06 * (k % 3)), sled + Vector3(-0.78 + k * 0.29, 0.33, 0))
	house.add_child(v._joined(out))
	v._solid(house, Vector3(0.9, 1.4, 2.7), Transform3D(Basis(), pile + Vector3(0, 0.6, 0)))
	v._solid(house, Vector3(0.7, 0.6, 0.7), Transform3D(Basis(), block + Vector3(0, 0.25, 0)))
	v._solid(house, Vector3(2.0, 0.9, 1.1), Transform3D(Basis(), sled + Vector3(0, 0.45, 0)))
	for k in 5:
		var mi := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(0.44, 0.34, 0.44)
		mi.mesh = cube
		mi.material_override = _ice()
		mi.transform = Transform3D(Basis(Vector3.UP, [0.05, -0.08, 0.03, 0.1, 0.35][k]), sled + Vector3([-0.55, -0.55, 0.02, 0.02, -0.28][k], 0.53 if k < 4 else 0.87, [-0.24, 0.24, -0.24, 0.24, 0.0][k]))
		mi.visibility_range_end = 70.0
		house.add_child(mi)
	_fire(v, house)
	for at: Array in [[Vector3(-3.3, 0, 9.4), 0.4], [Vector3(3.3, 0, 9.9), -0.4]]:     # two posts, and a string of lights to them
		var foot := _ground(house, at[0].x, at[0].z)
		house.add_child(v._joined([[Palette.cyl_shape(0.06, 0.08, 2.9, TeaHouse.OAK), Transform3D(Basis(), foot + Vector3(0, 1.4, 0))]]))
		v._thing(house, _lights(Vector3(signf(foot.x) * 2.9, 2.35, FRONT + 0.95), foot + Vector3(0, 2.8, 0)), paint, Vector3.ZERO, 90.0)
	v._touch(house, "hut.cocoa", Vector3(0.7, 0.6, 0.6), Vector3(1.6, 1.0, -1.85))
	house.add_child(v._steam(Vector3(-2.2, 5.45, BACK - 0.62), 0.09, 26, 1.5))


static func _fire(v: GatheringView, house: Node3D) -> void:
	var at := _ground(house, FIRE.x, FIRE.y)
	house.add_child(ShopInteriors.furnish((load("res://assets/sites/caravan_logs.glb") as PackedScene).instantiate(), Transform3D(Basis.from_scale(Vector3.ONE * 1.25), at), 1))
	for k in 4:
		var a := TAU * k / 3.0
		var high := 0.72 if k < 3 else 1.12
		house.add_child(Flame.lit(high * 1.35, 0.72 if k < 3 else 0.95, at + (Vector3(cos(a) * 0.20, 0.22, sin(a) * 0.20) if k < 3 else Vector3(0, 0.22, 0))))
	var light := OmniLight3D.new()
	light.light_color = Color("ff9a4a")
	light.omni_range = 11.0
	light.light_energy = 1.4
	light.position = at + Vector3(0, 1.1, 0)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 60.0
	light.distance_fade_length = 20.0
	house.add_child(light)
	house.add_child(v._steam(at + Vector3(0, 1.3, 0), 0.15, 22, 1.7))


static func _lights(a: Vector3, b: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := a
	for k in range(1, 17):
		var t := k / 16.0
		var p := a.lerp(b, t) - Vector3(0, 0.55 * sin(PI * t), 0)
		TownKit.kind(st, TownKit.MATTE)
		TownKit.tube(st, last, p, 0.009, 0.009, Color("4a3a36"), 4)
		if k % 2 and k < 16:
			TownKit.kind(st, TownKit.GLOW)
			TownKit.ball(st, p - Vector3(0, 0.07, 0), Vector3(0.05, 0.065, 0.05), [Color("ffd08a"), Color("ffb0a0"), Color("fff0c8")][k % 3], 8)
		last = p
	return st.commit()


static func _ice() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(ICE, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.rim_enabled = true
	mat.rim = 0.5
	mat.emission_enabled = true
	mat.emission = ICE * 0.12
	return mat


static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	return GatheringView._ground(house, x, z)


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way: Vector3, what: String) -> Array: return [g * _ground(house, x, z), g.basis * way, what]
	var on := func(x: float, z: float, way: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way, what]
	var rest := []
	for k in SEATS.size():
		for t: float in [-0.42, 0.42]:
			var at := _seat(k) + Basis(Vector3.UP, -SEATS[k]) * Vector3(-0.02, 0, t)
			rest.append(out.call(at.x, at.z, Vector3(-cos(SEATS[k]), 0, -sin(SEATS[k])), "sit"))
	rest.append(out.call(1.25, 9.4, Vector3(-0.5, 0, -1), "talk"))
	return {
		"keep": [on.call(-1.3, -1.4, Vector3(-0.8, 0, -0.5), "idle"), on.call(0.9, -1.35, Vector3(0.6, 0, -0.6), "idle"), out.call(-0.4, 5.9, Vector3(0.2, 0, 1), "kneel"), out.call(1.5, 4.5, Vector3(-0.4, 0, 1), "talk")],
		"wood": [out.call(4.0, 4.3, Vector3(0.4, 0, -1), "idle"), out.call(-3.9, 5.3, Vector3(-1, 0, 0), "idle"), out.call(-4.4, 6.0, Vector3(-0.2, 0, -1), "kneel"), out.call(1.6, 7.0, Vector3(-1, 0, 0.2), "kneel")],
		"ice": [out.call(-5.0, 3.3, Vector3(0, 0, -1), "kneel"), out.call(-4.0, 3.5, Vector3(-0.7, 0, -0.8), "idle"), out.call(-1.6, 9.5, Vector3(0.6, 0, -0.8), "talk"), out.call(-1.5, 7.2, Vector3(1, 0, 0.1), "kneel")],
		"play": [out.call(4.6, 6.3, Vector3(-1, 0, 0.2), "kneel"), out.call(2.6, 11.0, Vector3(0.3, 0, 1), "idle"), out.call(-3.2, 11.0, Vector3(0.6, 0, 0.5), "kneel"), out.call(5.0, 8.2, Vector3(-1, 0, -0.4), "talk")],
		"rest": rest,
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 4.2 and p.z > -3.8 and p.z < 4.2 or Vector2(p.x - FIRE.x, p.z - FIRE.y).length() < 4.0 or open and (absf(p.x) < 6.6 and p.z > 0.6 and p.z < 6.0)


static func way(p: Vector2, t: Vector2) -> Vector2:
	var here := _in(p)
	var there := _in(t)
	if here and there:
		return t
	if here:
		return Vector2(0.1, FRONT + 2.2) if absf(p.x) < 0.45 else Vector2(0.1, 1.2)
	if absf(p.x) < 0.75 and p.y < FRONT + (2.3 if there else 1.7):
		return Vector2(0.1, 1.2) if there else Vector2(0.1, FRONT + 2.2)
	return Gathering.around("hut", p, Vector2(0.1, FRONT + 2.1) if there else t, THINGS, TURNS)


static func _in(p: Vector2) -> bool:
	return absf(p.x) < WIDE and p.y > BACK and p.y < FRONT + 0.1
