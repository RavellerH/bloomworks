class_name BoatHouse
extends RefCounted
## The boathouse on Starfall Lake, as Gathering builds it: a shed of weathered boards with its big doors to the water,
## and a jetty going out from the shore. The floor is y = 0 and the lake is ahead, at +Z; the water lies at WATER,
## roughly, since the shore isn't equally high everywhere (GatheringView.water tells exactly).

const WIDE := 3.4
const BACK := -3.0
const FRONT := 2.6
const RIDGE := 4.55
const EAVES := 4.15
const SLOPE := 0.54
const ROWS := 9
const DECK := 14.2             # where the jetty begins, and where it ends
const END := 29.0
const BOARD := Color("9c7f64")
const TRIM := Color("f3ece0")
const DOOR := Color("5f8aa8")
const TILE := Color("6d8296")
const LILY := [Color("fff4f7"), Color("ffd3e2"), Color("f6e6ff")]
const NETS := [Vector2(-6.4, 3.0), Vector2(-6.4, -0.2)]
## What one walks round on the shore, and the corners to do it by.
const THINGS := [Rect2(-3.9, -3.6, 7.8, 7.0), Rect2(-1.5, 3.3, 5.0, 1.45), Rect2(4.5, 4.6, 2.2, 3.6), Rect2(-8.0, 2.55, 3.2, 0.95), Rect2(-8.0, -0.65, 3.2, 0.95), Rect2(4.2, -1.95, 0.9, 3.9)]
const TURNS := [Vector2(-4.5, 6.0), Vector2(-4.35, 1.4), Vector2(-4.4, -4.2), Vector2(-8.6, 1.4), Vector2(-8.6, 5.0), Vector2(0, 6.4), Vector2(3.6, 9.0), Vector2(7.3, 8.8), Vector2(7.3, 3.6), Vector2(4.0, 5.5), Vector2(5.9, -2.6)]
const ON_DECK := [Rect2(0.9, 12.0, 4.0, END - 12.0), Rect2(0.75, END + 1.2, 1.7, 0.3), Rect2(2.6, END + 0.3, 1.0, 1.4), Rect2(2.72, END + 1.9, 0.9, 0.8)]
const DECK_TURNS := [Vector2(0.1, END + 0.5), Vector2(0.3, END + 2.35), Vector2(1.6, END + 0.6), Vector2(2.45, END + 2.35)]
const WHO := [
	[7.5, 18.2, "keep", "o"], [8.0, 17.4, "mend", "a"], [8.5, 17.8, "dock", "a"],
	[14.5, 19.0, "play", "c"], [16.0, 20.6, "rest", "a"], [16.6, 20.8, "rest", "o"],
]
const TALK := [
	["“Mind the third plank.” “You fixed the third plank.” “I still mind it”", "“The lilies are open. We should go out before it's hot”", "“Hold this end.” “Which end?” “The one that I'm not holding”", "Somebody's humming, and mending a net"],
	["“You can take the boat out. It knows the way back”", "“It's so quiet that you can hear the oars on the other side”", "“Did you see the heron?” “I think it saw me first”", "“Sit down for a minute. The lake's not going anywhere”"],
	["“One star. Two. Now I've lost count”", "“Leave the lamp on at the end. It looks nice from the town”", "The boat's knocking against the jetty, very softly"],
]
const INSIDE := [
	["table", Vector3(2.75, 0, -1.6), -PI / 2.0], ["barrel", Vector3(-2.9, 0, -2.5), 0.0], ["barrel", Vector3(-2.2, 0, -2.55), 0.9], ["crate", Vector3(2.9, 0, 0.9), 0.2],
	["crate", Vector3(2.85, 0.66, 0.9), 0.6], ["shelf", Vector3(0.6, 1.5, -2.86), 0.0], ["stool", Vector3(1.9, 0, -0.5), 0.4], ["plant", Vector3(3.0, 0.78, -2.1), 0.0], ["tea_set", Vector3(2.75, 0.78, -1.2), 1.2],
	["sack", Vector3(1.4, 0, -2.6), 0.3],
]
const LANTERNS := [Vector3(0, 2.75, -0.6), Vector3(0, 2.86, FRONT + 0.72)]
const GATE := Vector2(9.0, 11.0)
const TOWN := "Water lilies\nfrom Starfall Lake"
static var _boat: Mesh


# ---- what it's made of ----

static func ruin(sea: float) -> Array:
	var out := TeaHouse.stones(true, WIDE - 0.3, BACK + 0.25, FRONT - 0.25)
	for post: Array in [[Vector3(-WIDE, -0.5, BACK), 1.9, 0.06], [Vector3(WIDE, -0.5, FRONT), 1.1, -0.12]]:
		TeaHouse._block(out, Vector3(0.18, post[1], 0.18), TeaHouse.OLD, Transform3D(Basis(Vector3.BACK, post[2]), post[0] + Vector3(0, post[1] * 0.5, 0)))
	TeaHouse._block(out, Vector3(0.16, 0.18, 2.6), TeaHouse.OLD, Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, 0.08), Vector3(0.8, -0.30, -0.5)))
	for k in 6:                      # what's left of the jetty: piles, not all of them upright
		var x := -0.85 if k % 2 else 0.85
		var tall := 3.4 + k * 0.35
		var top: float = sea + [0.5, 0.2, 0.7, 0.35, 0.1, 0.55][k]
		out.append([Palette.cyl_shape(0.10, 0.12, tall, TeaHouse.OLD.darkened(0.1)), Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), [0.05, -0.12, 0.02, 0.16, -0.08, 0.05][k]), Vector3(x, top - tall * 0.5, DECK + 1.6 + (k / 2) * 3.6))])
	return out


static func parts(k: int, sea: float) -> Array:
	if k == 0:
		return TeaHouse.stones(false, WIDE - 0.3, BACK + 0.25, FRONT - 0.25) + _frame() + _jetty(sea)
	return _shell()


## How soon a piece comes, when it's built: the house from the ground up, and the jetty out from the shore.
static func when(at: Vector3) -> float:
	return clampf((at.z - DECK) / (END + 3.0 - DECK), 0.0, 1.0) if at.z > 10.0 else clampf((at.y + 1.0) / 5.6, 0.0, 1.0)


static func _roof(x: float) -> float:
	return RIDGE - SLOPE * absf(x)


static func _frame() -> Array:
	var out := []
	for k in 21:
		TeaHouse._put(out, Vector3(6.96, 0.07, 0.268), TeaHouse.PINE.darkened([0.12, 0.2, 0.15, 0.24][k * 3 % 4]), Vector3(0, -0.035, BACK + 0.03 + k * 0.276))
	for k in 3:
		TeaHouse._put(out, Vector3(3.0, 0.09, 0.40), TeaHouse.PINE.darkened(0.14 + 0.06 * (k % 2)), Vector3(0, -0.24 - k * 0.2, FRONT + 0.40 + k * 0.36))
	for x: float in [-1.45, 1.45]:
		TeaHouse._beam(out, Vector3(x, -0.10, FRONT + 0.2), Vector3(x, -0.86, FRONT + 1.5), 0.09, 0.24, TeaHouse.OAK)
	for z: float in [BACK, -0.2, FRONT]:
		for x: float in [-WIDE, WIDE]:
			TeaHouse._put(out, Vector3(0.18, 2.6, 0.18), TeaHouse.OAK, Vector3(x, 1.3, z))
		TeaHouse._beam(out, Vector3(-WIDE - 0.25, 2.62, z), Vector3(WIDE + 0.25, 2.62, z), 0.17, 0.2, TeaHouse.OAK)
		TeaHouse._beam(out, Vector3(0, 2.7, z), Vector3(0, RIDGE - 0.2, z), 0.14, 0.14, TeaHouse.OAK)
	for x: float in [-1.58, 1.58]:
		TeaHouse._put(out, Vector3(0.16, 2.56, 0.18), TeaHouse.OAK, Vector3(x, 1.28, FRONT))
	for x: float in [-WIDE, WIDE]:
		TeaHouse._beam(out, Vector3(x, 2.56, BACK - 0.3), Vector3(x, 2.56, FRONT + 0.3), 0.16, 0.18, TeaHouse.OAK)
	TeaHouse._beam(out, Vector3(0, RIDGE - 0.14, BACK - 0.5), Vector3(0, RIDGE - 0.14, FRONT + 1.25), 0.16, 0.2, TeaHouse.OAK)
	for i in 8:
		var z := BACK - 0.35 + i * 0.93
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, Vector3(0, _roof(0) - 0.09, z), Vector3(s * EAVES, _roof(EAVES) - 0.09, z), 0.09, 0.12, TeaHouse.OAK.lightened(0.04))
	return out


## Planks on piles: straight out, and wider at the end.
static func _jetty(sea: float) -> Array:
	var out := []
	var top := sea + 0.6
	var many := int((END - DECK) / 0.27)
	for k in many:
		TeaHouse._block(out, Vector3([1.9, 1.94, 1.86][k % 3], 0.06, 0.25), BOARD.darkened([0.0, 0.08, 0.03, 0.13, 0.06][k * 3 % 5]), Transform3D(Basis(Vector3.UP, [0.0, 0.012, -0.010][k * 2 % 3]), Vector3(0, top - 0.03, DECK + (k + 0.5) * 0.27)))
	for k in 11:
		TeaHouse._put(out, Vector3(4.5, 0.06, 0.255), BOARD.darkened([0.04, 0.0, 0.11, 0.06][k * 3 % 4]), Vector3(1.3, top - 0.03, END + 0.14 + k * 0.272))
	for x: float in [-0.75, 0.75]:
		TeaHouse._beam(out, Vector3(x, top - 0.15, DECK - 0.2), Vector3(x, top - 0.15, END + 3.0), 0.12, 0.18, TeaHouse.OAK.darkened(0.1))
	for x: float in [2.0, 3.3]:
		TeaHouse._beam(out, Vector3(x, top - 0.15, END + 0.1), Vector3(x, top - 0.15, END + 3.0), 0.12, 0.18, TeaHouse.OAK.darkened(0.1))
	for spot: Array in _piles():
		var tall: float = 1.7 + maxf(spot[0].y - DECK, 0.0) * 0.36 + spot[1]
		out.append([Palette.cyl_shape(0.095, 0.115, snappedf(tall, 0.1), TeaHouse.OAK.darkened(0.12)), Transform3D(Basis(), Vector3(spot[0].x, top + spot[1] - tall * 0.5, spot[0].y))])
	return out


## Where the piles stand, and how far they come up over the planks.
static func _piles() -> Array:
	var out := []
	for k in 6:
		for s: float in [-1.0, 1.0]:
			out.append([Vector2(s * 1.06, DECK + 0.9 + k * 2.75), 0.55 if k % 2 == 0 else 0.0])
	for at: Vector2 in [Vector2(-1.06, END + 3.05), Vector2(3.65, END + 3.05), Vector2(3.65, END + 0.1)]:
		out.append([at, 0.55])
	return out


static func _shell() -> Array:
	var out := []
	var tall := 0.215
	for row in 21:
		var y := 0.02 + (row + 0.5) * tall
		var dye := BOARD.darkened([0.0, 0.07, 0.03, 0.11, 0.05][row * 3 % 5])
		var lie := Basis(Vector3.RIGHT, 0.07)
		if y + 0.12 < 2.62:
			for s: float in [-1.0, 1.0]:                                   # the sides, with a window in each
				var turn := Basis(Vector3.UP, s * PI / 2.0) * lie
				var open := y > 0.98 and y < 1.98
				for part: Vector2 in ([Vector2(BACK, -0.72), Vector2(0.32, FRONT)] if open else [Vector2(BACK, FRONT)]):
					TeaHouse._block(out, Vector3(part.y - part.x, tall + 0.03, 0.035), dye, Transform3D(turn, Vector3(s * (WIDE + 0.09), y, (part.x + part.y) * 0.5)))
				TeaHouse._block(out, Vector3(1.86, tall + 0.03, 0.035), dye, Transform3D(lie, Vector3(s * 2.55, y, FRONT + 0.09)))
			TeaHouse._block(out, Vector3(WIDE * 2.0 + 0.16, tall + 0.03, 0.035), dye, Transform3D(Basis(Vector3.UP, PI) * lie, Vector3(0, y, BACK - 0.09)))
		else:
			var half := (RIDGE - 0.16 - (y + 0.13)) / SLOPE
			if half > 0.25:
				half = snappedf(minf(half, WIDE + 0.08), 0.01)
				TeaHouse._block(out, Vector3(half * 2.0, tall + 0.03, 0.035), dye, Transform3D(lie, Vector3(0, y, FRONT + 0.09)))
				TeaHouse._block(out, Vector3(half * 2.0, tall + 0.03, 0.035), dye, Transform3D(Basis(Vector3.UP, PI) * lie, Vector3(0, y, BACK - 0.09)))
	for s: float in [-1.0, 1.0]:
		for z: float in [BACK - 0.10, FRONT + 0.10]:
			TeaHouse._put(out, Vector3(0.16, 2.66, 0.10), TRIM, Vector3(s * (WIDE + 0.06), 1.33, z))
			TeaHouse._put(out, Vector3(0.10, 2.66, 0.16), TRIM, Vector3(s * (WIDE + 0.12), 1.33, z - signf(z) * 0.08))
		for y: float in [0.94, 1.99]:
			TeaHouse._put(out, Vector3(0.12 if y > 1.0 else 0.22, 0.09, 1.24), TRIM, Vector3(s * (WIDE + 0.12), y, -0.2))
		for z: float in [-0.74, -0.2, 0.34]:
			TeaHouse._put(out, Vector3(0.10, 1.0, 0.09 if z != -0.2 else 0.045), TRIM, Vector3(s * (WIDE + 0.12), 1.46, z))
		TeaHouse._put(out, Vector3(0.06, 0.045, 1.0), TRIM, Vector3(s * (WIDE + 0.12), 1.46, -0.2))
		TeaHouse._put(out, Vector3(0.11, 2.56, 0.12), TRIM, Vector3(s * 1.58, 1.28, FRONT + 0.12))
		for k in 5:                                                       # the doors, folded back against the wall
			TeaHouse._put(out, Vector3(0.275, 2.26, 0.045), DOOR.darkened([0.0, 0.05, 0.02][k % 3]), Vector3(s * (1.86 + k * 0.28), 1.19, FRONT + 0.19))
		for y: float in [0.42, 1.95]:
			TeaHouse._put(out, Vector3(1.36, 0.13, 0.04), DOOR.darkened(0.12), Vector3(s * 2.42, y, FRONT + 0.235))
			TeaHouse._put(out, Vector3(0.42, 0.05, 0.02), Color("4b4854"), Vector3(s * 1.88, y, FRONT + 0.262))
		TeaHouse._beam(out, Vector3(s * 1.84, 0.50, FRONT + 0.235), Vector3(s * 3.0, 1.87, FRONT + 0.235), 0.04, 0.12, DOOR.darkened(0.12))
		for z: float in [BACK - 0.52, FRONT + 0.52]:
			TeaHouse._beam(out, Vector3(0, _roof(0) - 0.05, z), Vector3(s * (EAVES + 0.04), _roof(EAVES + 0.04) - 0.05, z), 0.05, 0.22, TRIM)
		TeaHouse._beam(out, Vector3(0, _roof(0) - 0.015, (BACK + FRONT) * 0.5), Vector3(s * EAVES, _roof(EAVES) - 0.015, (BACK + FRONT) * 0.5), FRONT - BACK + 1.0, 0.03, TeaHouse.PINE.darkened(0.2))
		var long := EAVES / ROWS * sqrt(1.0 + SLOPE * SLOPE)
		for row in range(ROWS - 1, -1, -1):
			var x := EAVES * row / float(ROWS)
			out.append([_tiles(row + (20 if s > 0.0 else 0), long), Transform3D(Basis(Vector3.UP, s * PI / 2.0) * Basis(Vector3.RIGHT, atan(SLOPE)), Vector3(s * x, _roof(x) + 0.01, (BACK + FRONT) * 0.5))])
	TeaHouse._put(out, Vector3(3.3, 0.14, 0.12), TRIM, Vector3(0, 2.60, FRONT + 0.12))
	for k in 10:
		TeaHouse._block(out, Vector3(0.34, 0.08, 0.70), TILE.darkened(0.14 + 0.05 * (k % 3)), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, RIDGE + 0.05, BACK - 0.18 + k * 0.67)))
	TeaHouse._put(out, Vector3(0.86, 0.80, 0.05), DOOR, Vector3(0, 3.35, FRONT + 0.13))       # the hatch to the loft
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.08, 0.94, 0.07), TRIM, Vector3(s * 0.46, 3.35, FRONT + 0.14))
		TeaHouse._put(out, Vector3(1.0, 0.08, 0.07), TRIM, Vector3(0, 3.35 + s * 0.44, FRONT + 0.14))
	return out


static func _tiles(row: int, long: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = row * 17 + 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := (FRONT - BACK) * 0.5 + 0.55
	var x := -half - 0.2 * (row % 2)
	while x < half:
		var w := rng.randf_range(0.28, 0.40)
		var down := long + 0.13 + rng.randf_range(-0.025, 0.025)
		var up := 0.062 + rng.randf_range(0.0, 0.014)
		var dye := Palette._tone(TILE.darkened(rng.randf_range(0.0, 0.24)).lerp(Color("8f8aa6"), rng.randf() * 0.35), 1)
		var a := maxf(x, -half) + 0.007
		var b := minf(x + w, half) - 0.007
		var n := Vector3(rng.randf_range(-0.05, 0.05), 1, 0.1).normalized()
		var o := rng.randf() * 3.0
		TeaHouse._sheet(st, [Vector3(a, 0.005, -0.03), Vector3(b, 0.005, -0.03), Vector3(b, up, down), Vector3(a, up, down)], n, dye, o)
		TeaHouse._sheet(st, [Vector3(a, up, down), Vector3(b, up, down), Vector3(b, up - 0.03, down), Vector3(a, up - 0.03, down)], Vector3.BACK, dye.darkened(0.12), o)
		for s: Array in [[a, Vector3.LEFT], [b, Vector3.RIGHT]]:
			TeaHouse._sheet(st, [Vector3(s[0], 0.0, 0.0), Vector3(s[0], up, down), Vector3(s[0], up - 0.03, down), Vector3(s[0], -0.025, 0.0)], s[1], dye.darkened(0.16), o)
		x += w
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


static func panes() -> Array:
	return [[Vector3(-WIDE - 0.08, 1.46, -0.2), PI / 2.0, Vector2(1.0, 1.0), false], [Vector3(WIDE + 0.08, 1.46, -0.2), PI / 2.0, Vector2(1.0, 1.0), false]]


static func solids(v: GatheringView, house: Node3D, walls: bool, sea: float) -> void:
	v._solid(house, Vector3(6.96, 1.6, 5.8), Transform3D(Basis(), Vector3(0, -0.8, -0.2)))
	v._solid(house, Vector3(3.0, 0.2, 1.9), Transform3D(Basis(Vector3.RIGHT, 0.50), Vector3(0, -0.50, FRONT + 0.84)))
	v._solid(house, Vector3(1.96, 0.3, END - DECK), Transform3D(Basis(), Vector3(0, sea + 0.45, (END + DECK) * 0.5)))
	v._solid(house, Vector3(4.5, 0.3, 3.0), Transform3D(Basis(), Vector3(1.3, sea + 0.45, END + 1.5)))
	var top := sea + 1.1                   # so that nobody but her steps off the side of it
	for edge: Array in [[Vector3(0.1, 1.0, END - DECK), Vector3(-1.02, top, (END + DECK) * 0.5)], [Vector3(0.1, 1.0, END - DECK), Vector3(1.02, top, (END + DECK) * 0.5)], [Vector3(0.1, 1.0, 3.1), Vector3(-1.02, top, END + 1.5)],
			[Vector3(4.6, 1.0, 0.1), Vector3(1.3, top, END + 3.1)], [Vector3(0.1, 1.0, 3.1), Vector3(3.6, top, END + 1.5)], [Vector3(2.6, 1.0, 0.1), Vector3(2.3, top, END - 0.02)]]:
		v._solid(house, edge[0], Transform3D(Basis(), edge[1]), GatheringView.EDGE)
	if not walls:
		return
	v._solid(house, Vector3(7.0, 2.7, 0.2), Transform3D(Basis(), Vector3(0, 1.35, BACK)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.24, 2.7, 5.6), Transform3D(Basis(), Vector3(s * WIDE, 1.35, -0.2)))
		v._solid(house, Vector3(1.9, 2.7, 0.3), Transform3D(Basis(), Vector3(s * 2.5, 1.35, FRONT + 0.05)))
		v._solid(house, Vector3(6.8, 0.12, EAVES * 1.14), Transform3D(Basis(Vector3.UP, s * PI / 2.0) * Basis(Vector3.RIGHT, atan(SLOPE)), Vector3(s * EAVES * 0.5, _roof(EAVES * 0.5), -0.2)))


# ---- the boats ----

## A rowing boat, bow at +Z, the water at y = 0: laid in five strakes, one over another.
static func boat() -> Mesh:
	if _boat:
		return _boat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := 16
	for i in many:
		var t0 := i / float(many) * 2.0 - 1.0
		var t1 := (i + 1) / float(many) * 2.0 - 1.0
		for s: float in [-1.0, 1.0]:
			for k in 5:
				var paint := Palette._tone(Color("5f8aa8") if k == 4 else TRIM.darkened(0.03 * (k % 2)), 1)
				var wood := Palette._tone(TeaHouse.PINE.darkened(0.06 + 0.05 * (k % 2)), 1)
				var q := [_rib(t0, k / 5.0, s, 0.016), _rib(t1, k / 5.0, s, 0.016), _rib(t1, (k + 1) / 5.0, s, 0.0), _rib(t0, (k + 1) / 5.0, s, 0.0)]
				var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
				if n.x * s < 0.0:
					n = -n
				TeaHouse._sheet(st, q, n, paint, k * 0.4)
				TeaHouse._sheet(st, [_rib(t0, k / 5.0, s, -0.03), _rib(t1, k / 5.0, s, -0.03), _rib(t1, (k + 1) / 5.0, s, -0.03), _rib(t0, (k + 1) / 5.0, s, -0.03)], -n, wood, k * 0.4)
	for k in 5:                                  # the flat stern
		var a := _rib(-1.0, k / 5.0, 1.0, 0.0)
		var b := _rib(-1.0, (k + 1) / 5.0, 1.0, 0.0)
		for z: float in [-0.01, 0.03]:
			var q := [a, b, b * Vector3(-1, 1, 1), a * Vector3(-1, 1, 1)].map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, z))
			TeaHouse._sheet(st, q, Vector3.FORWARD if z < 0.0 else Vector3.BACK, Palette._tone(TeaHouse.OAK.lightened(0.08), 1), k * 0.3)
	st.index()
	var out := [[st.commit(), Transform3D()]]
	for i in many:
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, _rib(i / float(many) * 2.0 - 1.0, 1.0, s, 0.0), _rib((i + 1) / float(many) * 2.0 - 1.0, 1.0, s, 0.0), 0.06, 0.05, TeaHouse.OAK)
	for z: float in [-1.35, -0.2, 0.95]:
		TeaHouse._put(out, Vector3(snappedf(_rib(z / 1.95, 0.72, 1.0, 0.0).x * 2.0, 0.02), 0.045, 0.27), TeaHouse.PINE, Vector3(0, 0.34 if z < -1.0 else 0.27, z))
	for k in 5:
		TeaHouse._put(out, Vector3(0.105, 0.025, 2.5), TeaHouse.PINE.darkened(0.12 + 0.05 * (k % 2)), Vector3((k - 2) * 0.12, -0.02, -0.25))
	for s: float in [-1.0, 1.0]:
		TeaHouse._put(out, Vector3(0.05, 0.12, 0.05), Color("4b4854"), _rib(-0.02, 1.0, s, 0.0) + Vector3(0, 0.05, 0))
	_boat = Palette.only_mesh(GatheringView._joined(out))
	return _boat


## A point of the hull: how far along (-1 the stern, 1 the bow), how far up (0 the keel, 1 the edge), which side, and how
## much it stands out.
static func _rib(t: float, up: float, s: float, off: float) -> Vector3:
	var wide := 0.70 * pow(maxf(1.0 - pow(maxf(t, 0.0), 2.3), 0.0), 0.75) if t > 0.0 else lerpf(0.70, 0.50, t * t)
	var keel := -0.15 + 0.34 * pow(maxf(t, 0.0), 5.0)
	var edge := 0.40 + 0.10 * t * t + 0.14 * pow(maxf(t, 0.0), 3.0)
	var a := up * 1.42
	return Vector3(s * maxf(wide * sin(a) / sin(1.42) + off, 0.0), lerpf(keel, edge, (1.0 - cos(a)) / (1.0 - cos(1.42))), t * 1.95)


## An oar, held at y = 0: out to +X.
static func oar() -> Array:
	var out := []
	TeaHouse._beam(out, Vector3(-0.42, 0.05, 0), Vector3(1.25, -0.14, 0), 0.042, 0.042, TeaHouse.PINE)
	TeaHouse._beam(out, Vector3(1.2, -0.135, 0), Vector3(1.72, -0.195, 0), 0.15, 0.022, DOOR)
	return out


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	TownKit.climber(st, Vector3(-WIDE - 0.16, -0.5, FRONT - 0.25), 3.0, Vector3.BACK, Vector3.LEFT, [Color("cfe0ff"), Color("fff4f7"), Color("b9c8ff")], rng, 0.7)
	TownKit.kind(st, TownKit.MATTE)
	for coil: Vector3 in [Vector3(-2.7, 1.55, BACK + 0.12), Vector3(-1.9, 1.75, BACK + 0.12)]:       # rope, on its pegs
		for k in 3:
			TownKit.ring(st, coil + Vector3(0, 0, k * 0.035), 0.21 - k * 0.012, 0.022, Vector3.BACK, Color("d8c39a"), 22)
	for k in 2:                                                                                      # oars against the wall
		TownKit.tube(st, Vector3(-WIDE + 0.55 + k * 0.2, 0.05, BACK + 0.35), Vector3(-WIDE + 0.45 + k * 0.2, 2.2, BACK + 0.14), 0.02, 0.02, TeaHouse.PINE)
	TownKit.kind(st, TownKit.BRASS)                                                                  # a little boat on the ridge, to say where the wind is
	var top := Vector3(0, RIDGE + 0.08, FRONT + 0.2)
	TownKit.tube(st, top, top + Vector3(0, 0.75, 0), 0.02, 0.014, Color("c98d62"))
	TownKit.ball(st, top + Vector3(0, 0.30, 0), Vector3.ONE * 0.06, Color("c98d62"))
	var hull := [Vector3(0, 0.62, -0.30), Vector3(0, 0.62, 0.34), Vector3(0, 0.48, 0.20), Vector3(0, 0.48, -0.22)]
	var sail := [Vector3(0, 0.66, -0.02), Vector3(0, 1.12, -0.02), Vector3(0, 0.66, 0.28)]
	for s: float in [-1.0, 1.0]:
		var n := Vector3(s, 0, 0)
		TownKit.tri(st, top + hull[0], top + hull[1], top + hull[2], n, Color("c98d62"))
		TownKit.tri(st, top + hull[0], top + hull[2], top + hull[3], n, Color("c98d62"))
		TownKit.tri(st, top + sail[0], top + sail[1], top + sail[2], n, Color("c98d62"))
	return st.commit()


## A net hung up to dry between two posts, with its floats.
static func net() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var at := func(u: float, v: float) -> Vector3:
		var sag := 0.22 * sin(PI * fposmod(u * 3.0, 1.0)) * (1.0 - v * 0.3)
		return Vector3((u - 0.5) * 2.7, 1.62 - sag - v * 1.05 - 0.05 * sin(u * 9.0) * v, 0.07 * sin(u * 8.0 + v * 2.0) * (0.3 + v))
	var dye := Color("cdbfa4")
	for part in 2:
		var lines := 28 if part == 0 else 11
		var steps := 9 if part == 0 else 27
		for i in lines:
			for j in steps:
				var a: Vector3 = at.call(i / float(lines - 1), j / float(steps)) if part == 0 else at.call(j / float(steps), i / float(lines - 1))
				var b: Vector3 = at.call(i / float(lines - 1), (j + 1) / float(steps)) if part == 0 else at.call((j + 1) / float(steps), i / float(lines - 1))
				var w := (Vector3.RIGHT if part == 0 else Vector3.UP) * 0.007
				TownKit.tri(st, a - w, a + w, b + w, Vector3.BACK, dye)
				TownKit.tri(st, a - w, b + w, b - w, Vector3.BACK, dye)
	for k in 10:
		TownKit.ball(st, at.call((k + 0.5) / 10.0, 0.0), Vector3(0.055, 0.045, 0.045), [Color("e58a6a"), TRIM, Color("5f8aa8")][k % 3], 8)
	for x: float in [-1.36, 1.36]:
		TownKit.tube(st, Vector3(x, -0.4, 0), Vector3(x, 1.78, 0), 0.055, 0.045, TeaHouse.OAK)
	return st.commit()


## Reeds, bound and stood up to dry.
static func reeds() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for k in 54:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.15
		var foot := Vector3(cos(a) * r * 1.25, 0, sin(a) * r * 1.25)
		var waist := Vector3(cos(a) * r, 0.55, sin(a) * r)
		var tip := waist + Vector3(cos(a) * r * 1.5 + rng.randf_range(-0.05, 0.05), rng.randf_range(0.55, 0.95), sin(a) * r * 1.5 + rng.randf_range(-0.05, 0.05))
		var dye := Color("a99c5f").lerp(Color("e0cb8c"), rng.randf())
		TownKit.tube(st, foot, waist, 0.012, 0.010, dye, 4)
		TownKit.tube(st, waist, tip, 0.010, 0.005, dye.lightened(0.06), 4)
		if k % 3 == 0:
			TownKit.tube(st, waist.lerp(tip, 0.78), tip, 0.022, 0.018, Color("7a4f35"), 6)
	TownKit.ring(st, Vector3(0, 0.55, 0), 0.19, 0.022, Vector3.UP, Color("d8c39a"), 18)
	return st.commit()


## Water lilies in a tub: what the people here row out for.
static func lilies(r: float, y: float, many: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 18
	for k in many * 2:
		var a := k * 2.4
		var far := r * sqrt((k + 0.4) / (many * 2.0))
		var at := Vector3(cos(a) * far, y + 0.008 * (k % 3), sin(a) * far)
		if k % 2:
			var size := rng.randf_range(0.09, 0.13)
			for i in 11:
				var b := a + 0.2 + i * 0.53
				TownKit.tri(st, at, at + Vector3(cos(b), 0, sin(b)) * size, at + Vector3(cos(b + 0.53), 0, sin(b + 0.53)) * size, Vector3.UP, Color("6f9a5c").darkened(0.05 * (k % 3)))
			continue
		for ring in 3:
			for i in 8:
				var b := i * TAU / 8.0 + ring * 0.4
				var out := Vector3(cos(b), 0, sin(b))
				TownKit.leaf(st, at + Vector3(0, 0.02, 0) + out * 0.012, (out * [1.0, 0.75, 0.4][ring] + Vector3.UP * [0.25, 0.7, 1.2][ring]).normalized(), (Vector3.UP - out * 0.5).normalized(), [0.10, 0.085, 0.065][ring], LILY[k / 2 % 3].darkened(0.03 * (2 - ring)))
		TownKit.ball(st, at + Vector3(0, 0.05, 0), Vector3.ONE * 0.017, Color("f2c46a"), 7)
	return st.commit()


static func tub() -> Array:
	var out := []
	for k in 12:
		var a := TAU * k / 12.0
		TeaHouse._block(out, Vector3(0.175, 0.34, 0.03), TeaHouse.PINE.darkened([0.05, 0.12, 0.08][k % 3]), Transform3D(Basis(Vector3.UP, -a + PI / 2.0), Vector3(cos(a) * 0.32, 0.17, sin(a) * 0.32)))
	out.append([Palette.cyl_shape(0.31, 0.31, 0.02, Color("3f6f80")), Transform3D(Basis(), Vector3(0, 0.27, 0))])
	return out


static func gift() -> Array:
	return [tub(), lilies(0.27, 0.285, 5)]


static func furnish(v: GatheringView, house: Node3D, sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var out := []
	for z: float in [-1.45, 0.75]:                                       # one boat up on trestles, being mended
		TeaHouse._put(out, Vector3(1.3, 0.09, 0.12), TeaHouse.OAK, Vector3(-1.75, 0.50, z))
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, Vector3(-1.75 + s * 0.5, 0.5, z), Vector3(-1.75 + s * 0.62, 0.0, z), 0.08, 0.08, TeaHouse.OAK)
	house.add_child(v._joined(out))
	v._solid(house, Vector3(1.5, 1.1, 4.0), Transform3D(Basis(), Vector3(-1.75, 0.55, -0.35)))
	var lying := _ground(house, 5.6, 6.4)
	for at: Transform3D in [Transform3D(Basis(), Vector3(-1.75, 0.70, -0.35)), Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI), lying + Vector3(0, 0.40, 0))]:
		var mi := MeshInstance3D.new()
		mi.mesh = boat()
		mi.material_override = Palette.craft()
		mi.transform = at
		mi.visibility_range_end = 130.0
		house.add_child(mi)
	v._solid(house, Vector3(1.4, 0.7, 3.9), Transform3D(Basis(Vector3.UP, 0.5), lying + Vector3(0, 0.25, 0)))
	var hung := net()
	var dry := reeds()
	for at: Vector2 in NETS:
		var mi := v._thing(house, hung, paint, _ground(house, at.x, at.y), 80.0)
		mi.rotation.y = 0.25
		v._solid(house, Vector3(2.9, 1.7, 0.2), Transform3D(Basis(Vector3.UP, 0.25), mi.position + Vector3(0, 0.85, 0)))
	for at: Vector2 in [Vector2(4.6, 1.6), Vector2(4.5, 0.9), Vector2(4.75, 0.2), Vector2(4.6, -1.6), Vector2(-5.6, 7.6)]:
		v._thing(house, dry, paint, _ground(house, at.x, at.y), 80.0)
	var deck := sea + 0.6
	var wet := tub()
	var full := lilies(0.27, 0.285, 5)
	for at: Vector3 in [Vector3(-0.62, deck, 21.2), Vector3(2.9, deck, END + 0.6), Vector3(3.1, deck, END + 1.35), Vector3(2.45, 0, 1.9)]:
		var mi := v._joined(wet)
		mi.position = at
		mi.visibility_range_end = 70.0
		house.add_child(mi)
		v._thing(mi, full, paint, Vector3.ZERO, 70.0)
	var post := []
	for at: Array in [[Vector3(-1.06, deck, DECK + 6.4), 1.0], [Vector3(-1.06, deck, END + 3.05), 1.0]]:       # lamps along the jetty
		TeaHouse._put(post, Vector3(0.09, 2.0, 0.09), TeaHouse.OAK, at[0] + Vector3(0, 1.0, 0))
		TeaHouse._beam(post, at[0] + Vector3(-0.05, 1.95, 0), at[0] + Vector3(0.45, 1.95, 0), 0.06, 0.07, TeaHouse.OAK)
		house.add_child(ShopInteriors.lantern(at[0] + Vector3(0.36, 1.90, 0), 0.7))
	house.add_child(v._joined(post))
	for at: Array in [[Vector3(1.6, deck, END + 1.7), 0.0], [Vector3(0.62, deck, 17.6), -PI / 2.0]]:
		var bench := DecorView.build_item("bench")
		bench.position = at[0]
		bench.rotation.y = at[1]
		house.add_child(bench)
		v._seat(bench, "bench")
	var row := RowBoat.new()
	row.main = v.main
	row.top_level = true
	house.add_child(row)
	row.moor(house.global_transform, deck)
	v.boat = row
	var stool := DecorView.build_item("stool")
	stool.position = Vector3(2.98, deck, END + 2.32)
	house.add_child(stool)
	v._solid(house, Vector3(0.40, 0.5, 0.40), Transform3D(Basis(), stool.position + Vector3(0, 0.25, 0)))
	var angling := Angling.new()
	angling.main = v.main
	angling.position = stool.position
	house.add_child(angling)
	v.angling = angling
	v._touch(angling, "boat.rod", Vector3(0.8, 1.5, 0.8), Vector3(0.12, 0.75, -0.05))
	var stand := []
	TeaHouse._put(stand, Vector3(0.05, 0.86, 0.05), TeaHouse.OAK, Vector3(0.52, 0.43, 0.0))
	TeaHouse._put(stand, Vector3(0.24, 0.045, 0.07), TeaHouse.OAK, Vector3(0.52, 0.80, 0.02))
	TeaHouse._put(stand, Vector3(0.30, 0.05, 0.22), TeaHouse.OAK, Vector3(0.52, 0.025, 0.0))
	angling.add_child(v._joined(stand))
	for k in 2:
		var spare := Angling.rod()
		spare.position = Vector3(0.46 + 0.12 * k, 0.32, 0.07)
		spare.rotation = Vector3(-0.05, 0.0, 0.05 - 0.10 * k)
		spare.visibility_range_end = 60.0
		angling.add_child(spare)
		angling.spare = spare
	var school := FishSchool.new()
	school.position = Vector3(-3.4, sea - 0.34, END + 4.0)
	school.round_ = 2.2
	school.deep = 0.12
	house.add_child(school)


static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	return GatheringView._ground(house, x, z)


# ---- who's there, and how they walk ----

static func spots(house: Node3D, sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way: Vector3, what: String) -> Array: return [g * _ground(house, x, z), g.basis * way, what]
	var on := func(x: float, y: float, z: float, way: Vector3, what: String) -> Array: return [g * Vector3(x, y, z), g.basis * way, what]
	var deck := sea + 0.6
	return {
		"keep": [on.call(-0.55, 0.0, -0.9, Vector3.LEFT, "idle"), on.call(1.95, 0.0, -1.6, Vector3.RIGHT, "idle"), on.call(-0.55, 0.0, 0.7, Vector3.LEFT, "idle"), on.call(0.6, 0.0, 1.9, Vector3.BACK, "talk")],
		"mend": [out.call(NETS[0].x + 0.5, NETS[0].y + 0.75, Vector3(-0.25, 0, -1), "idle"), out.call(NETS[0].x - 0.6, NETS[0].y + 0.95, Vector3(-0.25, 0, -1), "kneel"), out.call(NETS[1].x + 0.4, NETS[1].y + 0.8, Vector3(-0.25, 0, -1), "idle"), out.call(5.35, 0.8, Vector3.LEFT, "kneel")],
		"dock": [on.call(-0.35, deck, 20.5, Vector3(-0.4, 0, 1), "kneel"), on.call(2.3, deck, END + 0.75, Vector3.RIGHT, "kneel"), on.call(-0.5, deck, 25.2, Vector3.LEFT, "idle"), on.call(-0.35, deck, END + 1.3, Vector3.BACK, "idle"), out.call(-1.6, 11.6, Vector3(0.6, 0, 1), "talk")],
		"play": [on.call(-0.5, deck, 23.4, Vector3.LEFT, "kneel"), on.call(0.4, deck, END + 0.8, Vector3(0.4, 0, 1), "idle"), out.call(2.6, 11.2, Vector3(0, 0, 1), "talk"), out.call(4.0, 9.0, Vector3(0.4, 0, -1), "idle")],
		"rest": [on.call(1.25, deck, END + 1.72, Vector3.BACK, "sit"), on.call(1.95, deck, END + 1.72, Vector3.BACK, "sit"), on.call(0.60, deck, 17.6, Vector3.LEFT, "sit"), out.call(-1.8, 12.2, Vector3(0.2, 0, 1), "talk"), on.call(-0.3, deck, END + 2.3, Vector3(-0.3, 0, 1), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 4.1 and p.z > -3.7 and p.z < 5.0 or absf(p.x) < 1.4 and p.z > 12.6 \
		or open and (Rect2(-8.2, -1.2, 3.6, 5.6).has_point(Vector2(p.x, p.z)) or Rect2(4.0, -2.2, 1.6, 4.6).has_point(Vector2(p.x, p.z)) or Vector2(p.x - 5.6, p.z - 6.4).length() < 2.2)


## Over the shore between the steps and the jetty; along the jetty; and round the house by its front corners.
static func way(p: Vector2, t: Vector2) -> Vector2:
	var here := _place(p)
	var there := _place(t)
	if here == there and here > 0:
		return t if here == 2 else Gathering.around("jetty", p, t, ON_DECK, DECK_TURNS)
	if here == 2:
		return Vector2(0, FRONT + 2.4) if absf(p.x) < 0.9 else Vector2(0.3, 1.7)
	if here == 1:
		return Gathering.around("jetty", p, Vector2(0, DECK - 1.2), ON_DECK, DECK_TURNS)
	if absf(p.x) < 1.3 and p.y < FRONT + (2.7 if there == 2 else 2.2) and p.y > FRONT:
		return Vector2(0, 1.8) if there == 2 else Vector2(0, FRONT + 3.0)
	if there == 1:
		return Vector2(0, DECK + 1.0) if absf(p.x) < 0.7 and p.y > DECK - 2.6 else Gathering.around("boat", p, Vector2(0, DECK - 1.6), THINGS, TURNS)
	return Gathering.around("boat", p, t if there == 0 else Vector2(0, FRONT + 2.4), THINGS, TURNS)


## 2 in the house, 1 on the jetty, 0 on the shore.
static func _place(p: Vector2) -> int:
	if absf(p.x) < WIDE + 0.1 and p.y > BACK - 0.1 and p.y < FRONT + 0.1:
		return 2
	return 1 if p.y > DECK - 0.1 and absf(p.x - (1.3 if p.y > END else 0.0)) < (2.3 if p.y > END else 1.1) else 0
