class_name ReedHouse
extends RefCounted
## The reed cutters' house in the Misty Marsh, as Gathering builds it: on stilts in the river, with walls of reed and a
## thick thatched roof. A way of boards comes to it from the bank behind (-Z), past the side of the house to a deck in
## front, where a raft lies that goes over to the other bank by itself. The floor is y = 0 and the water at SEA.

const OVER := 1.35                # how high the floor is above the water
const SEA := -OVER
const HALF := 2.6                 # the room, from side to side, back wall and front wall
const BACK := -2.3
const WALL := 1.8
const FRONT := 5.4                # where the deck ends
const DECK := Vector2(-4.4, 4.6)
const LANE := Vector2(3.0, 4.6)   # the way of boards, and where it meets the bank
const BANK := -7.4
const MID := -0.25
const RIDGE := 5.2
const FERRY := 3.0                # where the raft lies, and how far down the river it lands
const LANDS := 15.0
const POST := Color("8b745d")
const BOARD := Color("93795f")
const REED := Color("cbb071")
const STRAW := Color("b5a075")
const GREEN := Color("7c9150")
const BED := Vector3(-6.35, SEA, 3.0)      # the reeds that the sickle cuts
const STACK := Vector3(-2.05, 0, 2.42)
const SIGN := [Vector2(5.6, -8.2), PI]
const RACKS := [Vector2(-1.5, -10.0), Vector2(-5.4, -10.6)]
const TRESTLE := Vector2(8.0, -10.6)
const GATE := Vector2(3.8, -15.0)
const TOWN := "Reed baskets\nfrom the marsh"
const THINGS := [Rect2(-3.0, -2.7, 0.8, 4.9), Rect2(2.2, -2.7, 0.8, 4.9), Rect2(-3.0, -2.7, 6.0, 0.8), Rect2(-3.0, 1.4, 2.75, 0.8), Rect2(0.25, 1.4, 2.75, 0.8),
	Rect2(-20, 5.05, 40, 20), Rect2(-20, -6.9, 15.95, 12.0), Rect2(-20, -6.9, 23.4, 4.25), Rect2(4.25, -6.9, 20, 12.0),
	Rect2(-2.9, 1.9, 1.7, 1.15), Rect2(-2.0, 3.55, 2.2, 0.42), Rect2(-2.6, -2.3, 1.3, 1.2), Rect2(0.7, -2.3, 1.9, 1.15),
	Rect2(4.7, -8.55, 1.8, 0.7), Rect2(-3.2, -10.6, 3.4, 1.2), Rect2(-7.1, -11.2, 3.4, 1.2), Rect2(6.9, -11.3, 2.2, 1.4)]
const TURNS := [Vector2(0, 0.9), Vector2(0, 2.6), Vector2(0.45, 3.3), Vector2(0.5, 4.5), Vector2(-3.5, 2.6), Vector2(-3.5, 3.3), Vector2(-3.5, 4.5), Vector2(-2.3, 3.3), Vector2(-2.3, 4.5), Vector2(2.2, 3.6), Vector2(3.8, 2.6), Vector2(3.8, 4.6), Vector2(-0.8, -0.7), Vector2(0.4, -0.7),
	Vector2(3.8, -7.6), Vector2(3.8, -9.0), Vector2(1.0, -8.6), Vector2(1.0, -11.4), Vector2(-3.45, -8.7), Vector2(-3.45, -11.6), Vector2(-7.5, -9.4), Vector2(-7.5, -11.7), Vector2(6.6, -8.9), Vector2(6.5, -11.7), Vector2(9.5, -9.4), Vector2(9.5, -11.7)]
const WHO := [
	[7.0, 21.6, "keep", "o"], [7.4, 17.0, "cut", "a"], [8.0, 17.6, "tie", "a"],
	[9.0, 16.8, "cut", "a"], [14.2, 18.8, "play", "c"], [16.8, 21.8, "rest", "a"],
]
const TALK := [
	["“How many bundles is that?” “Enough for half a roof”", "“You can't see the other bank yet.” “Give it an hour. The mist gets up late”", "“Shh. Listen to that frog. That one's new”", "Somebody's tying up reeds, and counting under their breath"],
	["“Does the roof leak?” “It's two feet of reed. It doesn't even let the noise in”", "“The raft goes by itself. You only have to sit down”", "“That's a good straight one.” “They're all straight. That's why I like reeds”", "“Mind your sleeve, the kettle's just there”"],
	["“There go the fireflies.” “Where?” “Everywhere”", "“Leave the lamp on over there. Somebody might want to come across”", "The frogs are so loud that nobody's talking. Nobody seems to mind"],
]
const INSIDE := [
	["wood_stove", Vector3(-1.95, 0, -1.65), 0.0], ["table", Vector3(1.6, 0, -1.65), 0.0], ["rug", Vector3(0.0, 0.005, -0.1), 0.0], ["barrel", Vector3(2.05, 0, 1.1), 0.0], ["candle", Vector3(2.05, 0.78, -1.8), 0.0],
	["shelf", Vector3(1.5, 1.6, -2.15), 0.0], ["sack", Vector3(-2.1, 0, 1.1), 0.3], ["bench", Vector3(-0.9, 0, 4.10), 0.0],
]
const LANTERNS := [Vector3(0, 2.55, -0.4), Vector3(1.35, 2.15, 2.95)]


# ---- what it's made of ----

static func ruin(_sea: float) -> Array:
	var out := base()
	for k in 5:                                                              # boards that are still up there
		TeaHouse._block(out, Vector3(1.5, 0.05, 0.26), TeaHouse.OLD.darkened(0.05 * (k % 3)), Transform3D(Basis(Vector3.UP, [0.05, -0.12, 0.2, -0.04, 0.09][k]) * Basis(Vector3.BACK, [0.0, 0.05, -0.12, 0.02, 0.16][k]), Vector3(3.8, -0.12 - 0.03 * k, BANK + 0.4 + k * 0.62)))
	TeaHouse._beam(out, Vector3(-2.6, -0.55, -2.3), Vector3(0.9, -1.15, 1.0), 0.16, 0.18, TeaHouse.OLD)
	return out


## The old stilts: some are good enough to build on.
static func base() -> Array:
	var out := []
	for k in 9:
		var at: Vector2 = [Vector2(-2.6, -2.3), Vector2(2.6, -2.3), Vector2(-2.6, 1.8), Vector2(2.6, 1.8), Vector2(0, -2.3), Vector2(4.45, -5.6), Vector2(3.15, -5.6), Vector2(-4.2, 5.2), Vector2(4.4, 5.2)][k]
		var top: float = [-0.25, -0.35, -0.7, -0.25, -1.0, -0.2, -0.4, -0.9, -0.6][k]
		out.append([Palette.cyl_shape(0.115, 0.135, top + 3.3, TeaHouse.OLD.darkened(0.12)), Transform3D(Basis(Vector3(1, 0, 0.5).normalized(), [0.0, 0.03, -0.05, 0.0, 0.10, 0.02, -0.04, 0.12, -0.03][k]), Vector3(at.x, (top - 3.3) * 0.5, at.y))])
	return out


static func parts(k: int, _sea: float) -> Array:
	return _frame() if k == 0 else _shell()


static func when(at: Vector3) -> float:
	return clampf((at.y + 1.8) / 6.6, 0.0, 1.0)


## Steep behind and in front, and then flatter, out over the deck.
static func _roof(z: float) -> float:
	var d := z - MID
	return RIDGE - 1.10 * minf(absf(d), 2.35) - 0.28 * maxf(absf(d) - 2.35, 0.0)


static func _frame() -> Array:
	var out := []
	for x: float in [-4.2, -2.6, 0.0, 2.6, 4.4]:                              # stilts, braced
		for z: float in [BACK, WALL, FRONT - 0.2]:
			if z < 0.0 and absf(x) > 3.0:
				continue
			out.append([Palette.cyl_shape(0.10, 0.125, 3.1, POST.darkened(0.12)), Transform3D(Basis(), Vector3(x, -1.65, z))])
	for x: float in [-2.6, 0.0]:
		TeaHouse._beam(out, Vector3(x, -1.5, WALL + 0.1), Vector3(x + 2.6, -0.2, WALL + 0.1), 0.07, 0.11, POST)
		TeaHouse._beam(out, Vector3(x, -0.2, FRONT - 0.1), Vector3(x + 2.6, -1.5, FRONT - 0.1), 0.07, 0.11, POST)
	for z: float in [BANK + 0.5, -4.7, BACK + 0.2]:
		for x: float in [LANE.x + 0.12, LANE.y - 0.12]:
			out.append([Palette.cyl_shape(0.085, 0.10, 3.0, POST.darkened(0.08)), Transform3D(Basis(), Vector3(x, -1.6, z))])
		TeaHouse._put(out, Vector3(1.6, 0.13, 0.11), POST, Vector3(3.8, -0.13, z))
	for x: float in [DECK.x + 0.25, 0.0, DECK.y - 0.2]:
		TeaHouse._beam(out, Vector3(x, -0.14, WALL - 0.2), Vector3(x, -0.14, FRONT), 0.12, 0.15, POST)
	for x: float in [-HALF, 0.0, HALF]:
		TeaHouse._beam(out, Vector3(x, -0.14, BACK - 0.1), Vector3(x, -0.14, WALL), 0.12, 0.15, POST)
	var tint := func(k: int) -> Color: return BOARD.darkened([0.0, 0.09, 0.04, 0.14, 0.07][k * 3 % 5])
	for k in 15:                                                             # the room's floor, the deck, the way to it
		TeaHouse._put(out, Vector3(5.36, 0.06, 0.268), tint.call(k), Vector3(0, -0.03, BACK + 0.13 + k * 0.274))
	for k in 13:
		TeaHouse._block(out, Vector3(DECK.y - DECK.x, 0.06, 0.268), tint.call(k + 2), Transform3D(Basis(Vector3.UP, [0.0, 0.002, -0.002][k % 3]), Vector3((DECK.x + DECK.y) * 0.5, -0.03, WALL + 0.16 + k * 0.274)))
	for k in 33:
		TeaHouse._block(out, Vector3([1.62, 1.58, 1.66][k % 3], 0.055, 0.262), tint.call(k), Transform3D(Basis(Vector3.UP, [0.0, 0.014, -0.012][k * 2 % 3]), Vector3(3.8, -0.03, BANK + 0.14 + k * 0.274)))
	for x: float in [-HALF, HALF]:
		for z: float in [BACK, MID, WALL]:
			var tall := snappedf(minf(_roof(z) - 0.22, 2.5), 0.01)
			TeaHouse._put(out, Vector3(0.16, tall, 0.16), POST, Vector3(x, tall * 0.5, z))
		TeaHouse._beam(out, Vector3(x, 2.40, BACK - 0.2), Vector3(x, 2.40, WALL + 0.2), 0.13, 0.14, POST)
		TeaHouse._beam(out, Vector3(x, 2.4, MID), Vector3(x, RIDGE - 0.3, MID), 0.12, 0.12, POST)
	for x: float in [-0.55, 0.55]:
		TeaHouse._put(out, Vector3(0.12, 2.38, 0.14), POST.darkened(0.06), Vector3(x, 1.19, WALL))
	for z: float in [BACK, WALL]:
		TeaHouse._put(out, Vector3(5.5, 0.14, 0.14), POST, Vector3(0, 2.40, z))
	TeaHouse._put(out, Vector3(0.18, 2.4, 0.15), POST, Vector3(0, 1.2, BACK))
	for x: float in [-3.0, -1.0, 1.0, 3.0]:                                    # the porch, on forked posts
		var tall := snappedf(_roof(3.35) - 0.24, 0.01)
		out.append([Palette.cyl_shape(0.065, 0.08, tall, POST.lightened(0.06)), Transform3D(Basis(), Vector3(x, tall * 0.5, 3.35))])
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, Vector3(x, tall - 0.42, 3.35), Vector3(x + s * 0.34, tall - 0.02, 3.35), 0.055, 0.055, POST.lightened(0.06))
	TeaHouse._put(out, Vector3(6.6, 0.11, 0.11), POST, Vector3(0, _roof(3.35) - 0.2, 3.35))
	TeaHouse._put(out, Vector3(6.5, 0.15, 0.13), POST, Vector3(0, RIDGE - 0.25, MID))
	for k in 8:
		var x := (k - 3.5) * 0.86
		for leg: Array in [[MID, BACK - 0.45], [MID, MID + 2.35], [MID + 2.35, 3.75]]:
			TeaHouse._beam(out, Vector3(x, _roof(leg[0]) - 0.17, leg[0]), Vector3(x, _roof(leg[1]) - 0.17, leg[1]), 0.07, 0.08, POST.lightened(0.04))
	return out


## A round stalk, or a pole, with what the paint of the houses needs on it.
static func _stalk(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, dye: Color, sides := 5) -> void:
	var up := (b - a).normalized()
	var u := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	var v := up.cross(u)
	var long := a.distance_to(b)
	for k in sides:
		var n0 := u * cos(TAU * k / sides) + v * sin(TAU * k / sides)
		var n1 := u * cos(TAU * (k + 1) / sides) + v * sin(TAU * (k + 1) / sides)
		Palette._facet(st, [a + n0 * r0, a + n1 * r0, b + n1 * r1, b + n0 * r1], [n0, n1, n1, n0], [Vector2(0, k * 0.1), Vector2(0, k * 0.1 + 0.1), Vector2(long, k * 0.1 + 0.1), Vector2(long, k * 0.1)], dye)


static func _closed(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.set_material(Palette.craft())
	return st.commit()


## A stretch of wall, all reeds, standing side by side and bound to laths: from the middle of its foot, along X.
static func _panel(long: float, tops: Callable, hole: Rect2, seeds: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := int(long / 0.046)
	for k in many:
		var x := (k + 0.5) / many * long - long * 0.5
		var top: float = tops.call(x)
		var dye := Palette._tone(REED.lerp([Color("a98f58"), Color("dcc68d"), Color("a7a468")][rng.randi() % 3], rng.randf() * 0.7).darkened(rng.randf() * 0.12), 0)
		var z := rng.randf_range(-0.012, 0.012)
		for run: Vector2 in ([Vector2(0.0, hole.position.y), Vector2(hole.end.y, top)] if x > hole.position.x and x < hole.end.x else [Vector2(0.0, top)]):
			if run.y - run.x > 0.04:
				_stalk(st, Vector3(x + rng.randf_range(-0.006, 0.006), run.x, z), Vector3(x + rng.randf_range(-0.006, 0.006), run.y, z), 0.027, 0.024, dye)
	for y: float in [0.16, 0.86, 1.84, 2.28]:
		for face: float in [-1.0, 1.0]:
			if y > 0.5 and y < 2.0 or tops.call(0.0) > y:
				_stalk(st, Vector3(-long * 0.5, y, face * 0.045), Vector3(long * 0.5, y, face * 0.045), 0.022, 0.022, Palette._tone(Color("8a6e4a"), 1))
	return _closed(st)


## A course of the thatch, `long` along X and hanging down along +Z: a thick mat below, loose ends on top of it.
static func _course(long: float, down: float, seeds: int, edge: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := 0.24
	var under := Palette._tone(STRAW.darkened(0.24), 0)
	TeaHouse._sheet(st, [Vector3(-long * 0.5, 0.0, 0), Vector3(long * 0.5, 0.0, 0), Vector3(long * 0.5, thick * 0.55, down), Vector3(-long * 0.5, thick * 0.55, down)], Vector3.UP, under)
	TeaHouse._sheet(st, [Vector3(-long * 0.5, -0.05, 0), Vector3(long * 0.5, -0.05, 0), Vector3(long * 0.5, -0.02, down), Vector3(-long * 0.5, -0.02, down)], Vector3.DOWN, Palette._tone(STRAW.darkened(0.38), 1))
	TeaHouse._sheet(st, [Vector3(-long * 0.5, -0.02, down), Vector3(long * 0.5, -0.02, down), Vector3(long * 0.5, thick * 0.55, down), Vector3(-long * 0.5, thick * 0.55, down)], Vector3.BACK, under)
	for end: float in [-1.0, 1.0]:                                             # thick at the sides, too: cut ends, seen from there
		var x := end * long * 0.5
		TeaHouse._sheet(st, [Vector3(x, -0.05, 0), Vector3(x, 0.0, 0), Vector3(x, thick * 0.60, down), Vector3(x, -0.02, down)], Vector3(end, 0, 0), under)
		for k in 26:
			var at := Vector3(x + end * rng.randf_range(0.0, 0.03), 0, rng.randf_range(0.05, down))
			at.y = rng.randf_range(-0.03, thick * 0.6 * at.z / down)
			_stalk(st, at, at + Vector3(0, 0.012, 0.16), 0.011, 0.008, Palette._tone(STRAW.lerp([Color("8f7a50"), Color("d9c08a")][k % 2], 0.6), 0), 4)
	for layer in (3 if edge else 2):
		var many := int(long / 0.030)
		for k in many:
			var x := (k + rng.randf()) / many * long - long * 0.5
			var wide := rng.randf_range(0.013, 0.024)
			var lean := rng.randf_range(-0.05, 0.05)
			var y: float = thick * [0.72, 0.60, 0.25][layer] + rng.randf_range(-0.02, 0.025)
			var end := down + rng.randf_range(0.01, 0.10) - 0.03 * layer
			var dye := STRAW.lerp([Color("8f7a50"), Color("d9c08a"), Color("9c9468"), Color("a98654")][rng.randi() % 4], rng.randf() * 0.75).darkened(0.12 * layer + rng.randf() * 0.10)
			var n := Vector3(rng.randf_range(-0.4, 0.4), 1, rng.randf_range(0.0, 0.5)).normalized()
			TeaHouse._sheet(st, [Vector3(x - wide * 0.5, y * 0.25, 0.0), Vector3(x + wide * 0.5, y * 0.25, 0.0), Vector3(x + lean + wide * 0.4, y, end), Vector3(x + lean - wide * 0.4, y, end)], n, Palette._tone(dye, 0))
			if layer == 0 or edge:
				TeaHouse._sheet(st, [Vector3(x + lean - wide * 0.4, y, end), Vector3(x + lean + wide * 0.4, y, end), Vector3(x + lean + wide * 0.4, y - 0.028, end - 0.01), Vector3(x + lean - wide * 0.4, y - 0.028, end - 0.01)], Vector3.BACK, Palette._tone(dye.lightened(0.10), 0))
	return _closed(st)


## Reeds in a bundle, lying along X, with two bands round it.
static func bundle(long: float, r: float, seeds: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 46:
		var a := rng.randf() * TAU
		var out := r * sqrt(rng.randf_range(0.55, 1.0)) * 0.94
		var mid := Vector3(0, sin(a) * out, cos(a) * out)
		var dye := REED.lerp([GREEN, Color("e0cb8c"), Color("9a8350")][rng.randi() % 3], rng.randf() * 0.6).darkened(rng.randf() * 0.12)
		_stalk(st, mid + Vector3(-long * 0.5 + rng.randf() * 0.03, 0, 0), mid + Vector3(long * 0.3, 0, 0), 0.020, 0.018, Palette._tone(dye, 0))
		_stalk(st, mid + Vector3(long * 0.3, 0, 0), mid * 1.35 + Vector3(long * 0.5 + rng.randf_range(-0.05, 0.12), 0, 0), 0.018, 0.006, Palette._tone(dye.lightened(0.08), 0), 4)
	for end: float in [-0.485, 0.29]:                                          # closed at the ends
		for k in 14:
			var p := TAU * k / 14.0
			var q := TAU * (k + 1) / 14.0
			Palette._facet(st, [Vector3(long * end, 0, 0), Vector3(long * end, sin(p), cos(p)) * Vector3(1, r * 0.9, r * 0.9), Vector3(long * end, sin(q), cos(q)) * Vector3(1, r * 0.9, r * 0.9)], [Vector3.LEFT * -signf(end), Vector3.LEFT * -signf(end), Vector3.LEFT * -signf(end)], [Vector2.ZERO, Vector2(0, 0.1), Vector2(0.1, 0)], Palette._tone(STRAW.darkened(0.25), 0))
	for x: float in [-0.28, 0.18]:
		for k in 16:
			var p := TAU * k / 16.0
			var q := TAU * (k + 1) / 16.0
			_stalk(st, Vector3(x * long, sin(p) * (r + 0.016), cos(p) * (r + 0.016)), Vector3(x * long, sin(q) * (r + 0.016), cos(q) * (r + 0.016)), 0.017, 0.017, Palette._tone(Color("7d6240"), 1), 4)
	return _closed(st)


static func _shell() -> Array:
	var out := []
	var flat := func(_x: float) -> float: return 2.34
	var window := Rect2(-0.42, 0.92, 0.84, 0.86)
	for s: float in [-1.0, 1.0]:
		out.append([_panel(1.92, flat, window, 11), Transform3D(Basis(), Vector3(s * 1.57, 0, WALL))])
		out.append([_panel(2.42, flat, Rect2(), 12), Transform3D(Basis(), Vector3(s * 1.28, 0, BACK))])
		var side := Basis(Vector3.UP, PI / 2.0)                                  # x goes to -z
		out.append([_panel(1.92, flat, window, 13), Transform3D(side, Vector3(s * HALF, 0, (MID + WALL) * 0.5))])
		out.append([_panel(1.94, flat, Rect2(), 14), Transform3D(side, Vector3(s * HALF, 0, (MID + BACK) * 0.5))])
		out.append([_panel(4.0, func(x: float) -> float: return _roof(MID - x) - 0.2 - 2.44, Rect2(), 15), Transform3D(side, Vector3(s * HALF, 2.44, MID))])
	for at: Array in [[Vector3(-1.57, 0, WALL + 0.03), 0.0], [Vector3(1.57, 0, WALL + 0.03), 0.0], [Vector3(-HALF - 0.03, 0, (MID + WALL) * 0.5), -PI / 2.0], [Vector3(HALF + 0.03, 0, (MID + WALL) * 0.5), PI / 2.0]]:
		var turn := Basis(Vector3.UP, at[1])
		for y: float in [0.90, 1.80]:
			TeaHouse._block(out, Vector3(1.0, 0.075, 0.17), POST, Transform3D(turn, at[0] + Vector3(0, y, 0)))
		for x: float in [-0.45, 0.0, 0.45]:
			TeaHouse._block(out, Vector3(0.07 if x else 0.035, 0.86, 0.12 if x else 0.05), POST, Transform3D(turn, at[0] + turn * Vector3(x, 1.35, 0)))
	var rows := []                                                            # [z, which way it hangs, how long, whether it's the last]
	for k in 8:
		rows.append([MID - 0.34 * k * 0.98, -1.0, k == 7])
	for k in 14:
		rows.append([MID + 0.32 * k, 1.0, k == 13])
	var cuts := {}                                                            # a few courses, and each of them more than once
	for row: Array in rows:
		var z: float = row[0]
		var steep := absf(z - MID) < 2.30
		var slope := atan(1.10 if steep else 0.28)
		var turn := Basis(Vector3.UP, 0.0 if row[1] > 0.0 else PI) * Basis(Vector3.RIGHT, slope)
		for half: float in [-1.0, 1.0]:
			var which := [steep, row[2], (absi(int(z * 31.0)) + int(half + 1.0)) % 4 if not row[2] else 0]
			if not cuts.has(which):
				cuts[which] = _course(3.36, 0.56 if steep else 0.44, 40 + which[2] + int(steep) * 7, row[2])
			out.append([cuts[which], Transform3D(turn, Vector3(half * 1.67, _roof(z) - 0.06, z))])
	for half: float in [-1.0, 1.0]:                                             # the ridge, sewn down, and sticks across it
		for s: float in [0.0, PI]:
			out.append([_course(3.4, 0.50, 91 + int(half + s), true), Transform3D(Basis(Vector3.UP, s) * Basis(Vector3.RIGHT, 0.72), Vector3(half * 1.69, RIDGE + 0.09, MID))])
	for k in 6:
		var x := (k - 2.5) * 1.18
		for s: float in [-1.0, 1.0]:
			TeaHouse._beam(out, Vector3(x + s * 0.05, RIDGE - 0.24, MID + s * 0.55), Vector3(x + s * 0.05, RIDGE + 0.62, MID - s * 0.20), 0.055, 0.055, POST)
	for s: float in [-1.0, 1.0]:
		FireHut._log(out, Vector3(-3.3, RIDGE - 0.02, MID + s * 0.36), Vector3(3.3, RIDGE - 0.02, MID + s * 0.36), 0.032, POST.lightened(0.05))
		for leg: Array in [[MID, BACK - 0.35], [MID, MID + 2.35], [MID + 2.35, 4.0]]:   # the ends of the roof, bound in a roll
			var a := Vector3(s * 3.36, _roof(leg[0]) + 0.09, leg[0])
			var b := Vector3(s * 3.36, _roof(leg[1]) + 0.09, leg[1])
			var to := (b - a).normalized()
			out.append([bundle(snappedf(a.distance_to(b) + 0.1, 0.01), 0.145, 70 + int(s)), Transform3D(Basis(to, Vector3.RIGHT.cross(to), to.cross(Vector3.RIGHT.cross(to))), (a + b) * 0.5)])
	for row in 5:                                                             # the stove's pipe
		out.append([Palette.cyl_shape(0.10, 0.10, 0.44, Color("55525c").darkened(0.05 * (row % 2))), Transform3D(Basis(), Vector3(-1.95, 2.3 + row * 0.46, -1.65))])
	out.append([Palette.cyl_shape(0.03, 0.19, 0.13, Color("55525c")), Transform3D(Basis(), Vector3(-1.95, 4.58, -1.65))])
	return out


static func panes() -> Array:
	var z := (MID + WALL) * 0.5
	return [[Vector3(-1.57, 1.35, WALL), 0.0, Vector2(0.86, 0.86), false], [Vector3(1.57, 1.35, WALL), 0.0, Vector2(0.86, 0.86), false],
		[Vector3(-HALF, 1.35, z), PI / 2.0, Vector2(0.86, 0.86), false], [Vector3(HALF, 1.35, z), PI / 2.0, Vector2(0.86, 0.86), false]]


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	v._solid(house, Vector3(5.4, 0.3, 4.2), Transform3D(Basis(), Vector3(0, -0.15, -0.25)))
	v._solid(house, Vector3(DECK.y - DECK.x, 0.3, FRONT - WALL + 0.1), Transform3D(Basis(), Vector3(0.1, -0.15, (FRONT + WALL) * 0.5)))
	v._solid(house, Vector3(1.64, 0.3, WALL - BANK), Transform3D(Basis(), Vector3(3.8, -0.15, (WALL + BANK) * 0.5)))
	v._solid(house, Vector3(1.64, 0.2, 2.6), Transform3D(Basis(Vector3.RIGHT, -0.36), Vector3(3.8, -0.54, BANK - 1.15)))
	for edge: Array in [[Vector3(9.2, 1.0, 0.1), Vector3(0.1, 0.5, FRONT + 0.02)], [Vector3(0.1, 1.0, 3.6), Vector3(DECK.x, 0.5, 3.6)], [Vector3(0.1, 1.0, FRONT - BANK), Vector3(DECK.y, 0.5, (FRONT + BANK) * 0.5)], [Vector3(0.1, 1.0, BACK - BANK), Vector3(LANE.x, 0.5, (BACK + BANK) * 0.5)], [Vector3(1.8, 1.0, 0.1), Vector3(-3.5, 0.5, WALL)]]:
		v._solid(house, edge[0], Transform3D(Basis(), edge[1]), GatheringView.EDGE)
	if not walls:
		return
	v._solid(house, Vector3(5.4, 2.6, 0.16), Transform3D(Basis(), Vector3(0, 1.3, BACK)))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.16, 2.6, 4.2), Transform3D(Basis(), Vector3(s * HALF, 1.3, MID)))
		v._solid(house, Vector3(2.08, 2.6, 0.16), Transform3D(Basis(), Vector3(s * 1.60, 1.3, WALL)))
	for leg: Array in [[MID, BACK - 0.6], [MID, MID + 2.35], [MID + 2.35, 4.1]]:
		var a := Vector3(0, _roof(leg[0]), leg[0])
		var b := Vector3(0, _roof(leg[1]), leg[1])
		var to := (b - a).normalized()
		v._solid(house, Vector3(6.7, 0.16, a.distance_to(b)), Transform3D(Basis(Vector3.RIGHT, to.cross(Vector3.RIGHT), to) if to.z < 0.0 else Basis(Vector3.RIGHT, -Vector3.RIGHT.cross(to), to), (a + b) * 0.5))
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		v._solid(house, Vector3(0.15, 2.1, 0.15), Transform3D(Basis(), Vector3(x, 1.05, 3.35)))


# ---- what's put into it ----

static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	const BLUES := [Color("9cc4f0"), Color("c5dcfa"), Color("fff6e8"), Color("8fb0ea")]        # forget-me-nots
	TownKit.garland(st, Vector3(-0.85, 2.30, WALL + 0.12), Vector3(0.85, 2.30, WALL + 0.12), 0.12, Vector3.BACK, BLUES, rng, 0.14)
	for s: float in [-1.0, 1.0]:
		TownKit.garland(st, Vector3(s * 1.57 - 0.42, 0.98, WALL + 0.14), Vector3(s * 1.57 + 0.42, 0.98, WALL + 0.14), 0.01, Vector3.BACK, BLUES, rng, 0.13)
	TownKit.kind(st, TownKit.MATTE)
	var rope := Color("cdb98c")
	var line := func(a: Vector3, b: Vector3) -> void:                            # rope between the posts, hanging a little
		for k in 8:
			var p := a.lerp(b, k / 8.0) - Vector3(0, 0.14 * sin(PI * k / 8.0), 0)
			var q := a.lerp(b, (k + 1) / 8.0) - Vector3(0, 0.14 * sin(PI * (k + 1) / 8.0), 0)
			TownKit.tube(st, p, q, 0.014, 0.014, rope, 5)
	for run: Array in _rails():
		for k in run.size():
			TownKit.tube(st, run[k] - Vector3(0, 0.15, 0), run[k] + Vector3(0, 0.92, 0), 0.05, 0.042, POST, 8)
			TownKit.tube(st, run[k] + Vector3(0, 0.80, 0), run[k] + Vector3(0, 0.86, 0), 0.058, 0.058, rope, 8)
			if k:
				line.call(run[k - 1] + Vector3(0, 0.83, 0), run[k] + Vector3(0, 0.83, 0))
				line.call(run[k - 1] + Vector3(0, 0.42, 0), run[k] + Vector3(0, 0.42, 0))
	return st.commit()


static func _rails() -> Array:
	var w := DECK.x + 0.08
	var e := DECK.y - 0.07
	var f := FRONT - 0.07
	return [[Vector3(w, 0, 2.0), Vector3(w, 0, 3.0)], [Vector3(w, 0, 4.3), Vector3(w, 0, f), Vector3(-2.4, 0, f), Vector3(-0.4, 0, f), Vector3(1.7, 0, f)], [Vector3(4.3, 0, f), Vector3(e, 0, 3.6), Vector3(e, 0, 1.6), Vector3(e, 0, -0.6), Vector3(e, 0, -2.8), Vector3(e, 0, -5.0), Vector3(e, 0, BANK + 0.2)],
		[Vector3(LANE.x + 0.07, 0, -2.9), Vector3(LANE.x + 0.07, 0, -5.1), Vector3(LANE.x + 0.07, 0, BANK + 0.2)]]


## A basket, woven: from the middle of its foot.
static func basket(r: float, tall: float, dye := REED) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROUND := 24
	var rows := maxi(int(tall / 0.028), 4)
	for j in rows:
		for k in ROUND:
			var out := func(i: int) -> float: return r * (0.80 + 0.20 * sin(PI * 0.62 * j / rows)) + (0.008 if (i + j) % 2 else -0.004)
			var a: Vector3 = Vector3(cos(TAU * k / ROUND), 0, sin(TAU * k / ROUND)) * out.call(k) + Vector3(0, (j + 0.5) * 0.028, 0)
			var b: Vector3 = Vector3(cos(TAU * (k + 1) / ROUND), 0, sin(TAU * (k + 1) / ROUND)) * out.call(k + 1) + Vector3(0, (j + 0.5) * 0.028, 0)
			_stalk(st, a, b, 0.0165, 0.0165, Palette._tone(dye.darkened([0.0, 0.10, 0.05, 0.20][j % 4]), 0), 5)
	return _closed(st)


static func gift() -> Array:
	var out := []
	out.append([basket(0.24, 0.26), Transform3D(Basis(), Vector3(-0.22, 0, 0.02))])
	out.append([basket(0.17, 0.20, GREEN.lightened(0.25)), Transform3D(Basis(), Vector3(0.22, 0, 0.10))])
	out.append([basket(0.15, 0.16, Color("a9824f")), Transform3D(Basis(), Vector3(0.24, 0.20, 0.10))])
	out.append([bundle(0.66, 0.085, 5), Transform3D(Basis(Vector3.BACK, 1.35), Vector3(0.52, 0.32, -0.16))])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 22:
		var a := k * 2.4
		var far := 0.19 * sqrt((k + 0.5) / 22.0)
		var at := Vector3(-0.22 + cos(a) * far, 0.27 + rng.randf() * 0.07, 0.02 + sin(a) * far)
		TownKit.flower(st, at, Vector3(cos(a) * 0.4, 1, sin(a) * 0.4).normalized(), 0.042, [Color("9cc4f0"), Color("c5dcfa"), Color("8fb0ea")][k % 3])
		TownKit.leaf(st, at - Vector3(0, 0.03, 0), Vector3(cos(a), 0.4, sin(a)).normalized(), Vector3.UP, 0.09, GREEN)
	return [out, st.commit()]


## Reeds in the water, with the wind in them. Whatever stands on the near side of `cut` has been mown.
static func reeds(r: Vector2, many: int, seeds: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeds
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in many:
		var at := Vector3(rng.randf_range(-r.x, r.x), 0, rng.randf_range(-r.y, r.y))
		if (Vector2(at.x, at.z) / r).length() > 1.05:
			continue
		var tall := rng.randf_range(1.5, 2.5)
		var lean := Vector3(rng.randf_range(-0.22, 0.22), 0, rng.randf_range(-0.22, 0.22))
		st.set_uv2(Vector2(at.z, rng.randf()))
		var green := GREEN.lerp([Color("a8a862"), Color("5f7f48"), Color("c3b172")][rng.randi() % 3], rng.randf() * 0.7)
		for blade in 3:                                                          # long leaves
			var a := rng.randf() * TAU
			var side := Vector3(cos(a), 0, sin(a))
			var out := Vector3(-side.z, 0, side.x) * rng.randf_range(0.15, 0.42)
			var high := tall * rng.randf_range(0.65, 1.0)
			for j in 3:
				var t := j / 3.0
				var u := (j + 1) / 3.0
				var p := at + (lean + out * t) * t + Vector3(0, high * t, 0)
				var q := at + (lean + out * u) * u + Vector3(0, high * u * (1.0 - 0.12 * u * u), 0)
				var w0 := side * 0.020 * (1.0 - 0.55 * t)
				var w1 := side * 0.020 * (1.0 - 0.95 * u)
				for one: Array in [[p - w0, t], [p + w0, t], [q + w1, u], [p - w0, t], [q + w1, u], [q - w1, u]]:
					st.set_normal((Vector3.UP + out.normalized() * 0.6).normalized())
					st.set_color(green.darkened(0.45 * (1.0 - one[1])))
					st.add_vertex(one[0])
		if k % 3 == 0:                                                           # and here and there a bulrush
			TownKit.tube(st, at, at + lean + Vector3(0, tall, 0), 0.010, 0.007, green.darkened(0.1), 4)
			TownKit.tube(st, at + lean + Vector3(0, tall, 0), at + lean * 1.12 + Vector3(0, tall + 0.24, 0), 0.030, 0.027, Color("6b452c"), 7)
			TownKit.tube(st, at + lean * 1.12 + Vector3(0, tall + 0.24, 0), at + lean * 1.2 + Vector3(0, tall + 0.36, 0), 0.007, 0.002, STRAW, 4)
	return st.commit()


static func _wind() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shade.of("
shader_type spatial;
render_mode cull_disabled;
instance uniform float cut = -99.0;
varying float gone;
void vertex() {
	float h = max(VERTEX.y, 0.0);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float blow = sin(TIME * 1.1 + at.x * 0.35 + at.z * 0.22) * 0.6 + sin(TIME * 2.7 + UV2.y * 6.3) * 0.25;
	VERTEX.xz += vec2(0.045, 0.03) * blow * h * h * 0.45;
	float mown = step(UV2.x, cut);
	gone = mown * h;
}
void fragment() {
	if (gone > 0.42) discard;
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * 0.5;
	NORMAL = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0) + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
")
	return mat


static func furnish(v: GatheringView, house: Node3D, sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	var wind := _wind()
	var out := []
	# reeds and lilies round the house
	var clump := reeds(Vector2(1.3, 0.8), 90, 6)
	for at: Array in [[Vector2(-5.6, -1.2), 0.4], [Vector2(-6.4, 7.0), 1.2], [Vector2(6.4, -2.0), 2.0], [Vector2(6.8, 2.6), 0.7], [Vector2(0.4, -4.4), 0.0], [Vector2(-3.2, -4.8), 2.6], [Vector2(9.0, 3.2), 1.7], [Vector2(-8.4, 2.4), 1.5]]:
		var foot := _ground(house, at[0].x, at[0].y)
		var one := GatheringView._thing(house, clump, wind, Vector3(foot.x, clampf(foot.y, sea - 0.5, sea + 0.3), foot.z), 110.0)
		one.rotation.y = at[1]
	for at: Vector2 in [Vector2(-1.7, 7.4), Vector2(-3.6, 8.6), Vector2(7.2, 4.3), Vector2(-4.8, -2.9), Vector2(1.4, -5.6)]:
		var pads := GatheringView._thing(house, BoatHouse.lilies(0.40, 0.0, 6), paint, Vector3(at.x, sea + 0.02, at.y), 70.0)
		pads.scale = Vector3.ONE * 2.1
		pads.rotation.y = at.x
	# what has been cut: on the deck, on the racks to dry, and on the trestle to be tied
	for k in 5:
		out.append([bundle(1.35, 0.15, 20 + k), Transform3D(Basis(Vector3.UP, 0.04 * (k % 3)), STACK + Vector3(0.02 * k, 0.15 + 0.262 * (k / 3), [-0.31, 0.0, 0.31, -0.15, 0.16][k]))])
	v._solid(house, Vector3(1.4, 0.6, 0.95), Transform3D(Basis(), STACK + Vector3(0, 0.3, 0)))
	var dry := BoatHouse.reeds()
	for at: Vector2 in RACKS:
		var foot := _ground(house, at.x, at.y)
		for s: float in [-1.0, 1.0]:
			for t: float in [-1.0, 1.0]:
				TeaHouse._beam(out, foot + Vector3(s * 1.25, -0.2, t * 0.34), foot + Vector3(s * 1.25, 1.30, -t * 0.06), 0.06, 0.06, POST)
		FireHut._log(out, foot + Vector3(-1.4, 1.22, 0), foot + Vector3(1.4, 1.22, 0), 0.035, POST)
		for k in 7:
			var lean := 0.27 * (1.0 if k % 2 else -1.0)
			var one := GatheringView._thing(house, dry, paint, foot + Vector3((k - 3) * 0.34, -0.03, lean * 1.25), 80.0)
			one.rotation.x = -lean
		v._solid(house, Vector3(2.7, 1.4, 0.55), Transform3D(Basis(), foot + Vector3(0, 0.7, 0)))
	var bench := _ground(house, TRESTLE.x, TRESTLE.y)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			TeaHouse._beam(out, bench + Vector3(s * 0.55, -0.1, t * 0.30), bench + Vector3(s * 0.55, 0.80, -t * 0.16), 0.055, 0.055, POST)
	out.append([bundle(1.5, 0.17, 31), Transform3D(Basis(), bench + Vector3(0, 0.80, 0))])
	for k in 3:
		out.append([bundle(1.35, 0.15, 24 + k), Transform3D(Basis(Vector3.UP, 1.2), bench + Vector3(1.55 + 0.28 * (k % 2), 0.13 + 0.24 * (k / 2), 0.2 - 0.12 * (k % 2)))])
	v._solid(house, Vector3(1.6, 0.95, 0.65), Transform3D(Basis(), bench + Vector3(0, 0.47, 0)))
	for k in 3:
		out.append([basket(0.20 - 0.02 * k, 0.24), Transform3D(Basis(), [Vector3(1.05, 0, 2.15), Vector3(1.50, 0, 2.18), Vector3(2.25, 0, -0.55)][k])])
	out.append([basket(0.15, 0.10), Transform3D(Basis(), Vector3(1.35, 0.78, -1.6))])
	for k in 5:                                                               # honey cakes
		var a := k * 1.26
		TeaHouse._block(out, Vector3(0.10, 0.05, 0.075), Color("c98a45").darkened(0.05 * (k % 2)), Transform3D(Basis(Vector3.UP, a), Vector3(1.35 + cos(a) * 0.065, 0.89 + 0.02 * (k % 2), -1.6 + sin(a) * 0.065)))
	v._touch(house, "reed.cake", Vector3(0.8, 0.6, 0.6), Vector3(1.4, 1.0, -1.6))
	# the way up to the boards from the bank
	for k in 3:
		var at := Vector3(3.8, -0.17 - 0.17 * k, BANK - 0.16 - k * 0.42)
		if at.y > _ground(house, at.x, at.z).y - 0.12:
			TeaHouse._put(out, Vector3(1.6, 0.09, 0.42), BOARD.darkened(0.1 + 0.05 * k), at)
	# the other bank
	var over := far_side(house)
	var top := over.y
	for k in 13:
		TeaHouse._block(out, Vector3([1.9, 1.84, 1.95][k % 3], 0.055, 0.262), BOARD.darkened([0.0, 0.09, 0.04][k % 3]), Transform3D(Basis(Vector3.UP, [0.0, 0.015, -0.01][k % 3]), Vector3(LANDS, top - 0.03, over.z + 0.13 + k * 0.274)))
	for x: float in [-0.85, 0.85]:
		for z: float in [0.15, 2.0]:
			out.append([Palette.cyl_shape(0.08, 0.10, 2.4, POST), Transform3D(Basis(), Vector3(LANDS + x, top - 1.2 + (0.35 if z < 1.0 else 0.0), over.z + z))])
	TeaHouse._put(out, Vector3(0.09, 2.2, 0.09), POST, Vector3(LANDS + 1.05, top + 1.0, over.z + 1.1))
	TeaHouse._beam(out, Vector3(LANDS + 1.10, top + 2.05, over.z + 1.1), Vector3(LANDS + 0.55, top + 2.05, over.z + 1.1), 0.06, 0.07, POST)
	house.add_child(ShopInteriors.lantern(Vector3(LANDS + 0.66, top + 2.0, over.z + 1.1), 0.7))
	house.add_child(MushroomHouse.glim(Vector3(LANDS + 0.4, top + 1.6, over.z + 1.1), 6.0, 1.0))
	v._solid(house, Vector3(1.9, 0.3, 3.6), Transform3D(Basis(), Vector3(LANDS, top - 0.15, over.z + 1.78)))
	var log_ := _ground(house, LANDS - 2.6, over.z + 3.6)
	FireHut._log(out, log_ + Vector3(-0.9, 0.19, 0), log_ + Vector3(0.9, 0.21, 0), 0.20, POST.lightened(0.1))
	TeaHouse._put(out, Vector3(1.65, 0.05, 0.34), POST.lightened(0.2), log_ + Vector3(0, 0.41, 0))
	var seat := StaticBody3D.new()
	seat.position = log_
	seat.rotation.y = PI
	seat.set_meta("seat", [Vector3(0, 0, 0.12), 0.0, Vector3(0, 0.52, 0.02)])
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.8, 0.44, 0.42)
	shape.position.y = 0.22
	seat.add_child(shape)
	house.add_child(seat)
	house.add_child(v._joined(out))
	# lamps, smoke, the raft and the sickle
	for at: Array in [[Vector3(4.35, 0, FRONT - 0.07), -1.0], [Vector3(LANE.x + 0.07, 0, BANK + 0.2), 1.0]]:
		var post := []
		TeaHouse._put(post, Vector3(0.08, 2.1, 0.08), POST, at[0] + Vector3(0, 1.0, 0))
		TeaHouse._beam(post, at[0] + Vector3(0, 2.0, 0), at[0] + Vector3(at[1] * 0.5, 2.0, 0), 0.055, 0.065, POST)
		house.add_child(v._joined(post))
		house.add_child(ShopInteriors.lantern(at[0] + Vector3(at[1] * 0.4, 1.95, 0), 0.7))
	house.add_child(MushroomHouse.glim(Vector3(3.8, 1.6, FRONT - 0.3), 7.0, 1.0))
	house.add_child(MushroomHouse.glim(Vector3(0, 1.8, 3.0), 7.0, 0.9))
	house.add_child(v._steam(Vector3(-1.95, 4.75, -1.65), 0.05, 18, 0.9))
	var raft := Raft.new()
	raft.main = v.main
	raft.near = Vector3(FERRY, sea, FRONT + 1.15)
	raft.far = Vector3(LANDS, sea, over.z - 1.15)
	raft.lands = [Vector3(FERRY, 0.05, FRONT - 0.7), Vector3(LANDS, top + 0.05, over.z + 1.0)]
	house.add_child(raft)
	v.raft = raft
	var bed := GatheringView._thing(house, reeds(Vector2(1.55, 1.9), 210, 9), wind, BED - Vector3(0, 0.25, 0), 110.0)
	var sickle := Sickle.new()
	sickle.bed = bed
	sickle.position = Vector3(DECK.x + 0.22, 0, 3.65)
	house.add_child(sickle)
	v.sickle = sickle
	v._touch(house, "reed.cut", Vector3(0.6, 1.5, 0.9), Vector3(DECK.x + 0.15, 0.75, 3.65))


## Where the boards on the other bank begin: the nearest place over there where the ground comes up to the water.
static func far_side(house: Node3D) -> Vector3:
	var z := FRONT
	while z < 30.0 and _ground(house, LANDS, z).y < SEA - 0.55:
		z += 0.25
	return Vector3(LANDS, maxf(SEA + 0.55, _ground(house, LANDS, z + 3.4).y + 0.10), z)


static func _ground(house: Node3D, x: float, z: float) -> Vector3:
	return GatheringView._ground(house, x, z)


## Logs, with a bundle of reeds on them to sit on. A pole pushes it, and nobody's holding the pole.
class Raft extends StaticBody3D:
	const PACE := 1.35
	const SEAT := Vector3(0, 0.20, -0.62)
	const HIPS := Vector3(0, 0.68, -0.65)
	var main: Node
	var near := Vector3.ZERO
	var far := Vector3.ZERO
	var lands := []
	var aboard := false
	var over := false              # on the other side
	var way := Curve3D.new()
	var _going := false
	var _along := 0.0
	var _beat := 0.0
	var _alone := 0.0
	var _body := Node3D.new()
	var _pole: Node3D

	func _ready() -> void:
		collision_layer = 2
		collision_mask = 0
		set_meta("story", "place:reed.raft")
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.9, 1.3, 2.9)
		shape.position.y = 0.6
		add_child(shape)
		add_child(_body)
		var out := []
		for k in 7:
			FireHut._log(out, Vector3((k - 3) * 0.265, 0.02, -1.42 - 0.05 * (k * 3 % 4)), Vector3((k - 3) * 0.265, 0.02, 1.40 + 0.06 * (k * 5 % 3)), 0.135, ReedHouse.POST.lightened(0.05 * (k % 3)))
		for z: float in [-1.0, 0.1, 1.05]:
			TeaHouse._put(out, Vector3(1.86, 0.06, 0.20), ReedHouse.BOARD, Vector3(0, 0.17, z))
		for k in 3:
			out.append([ReedHouse.bundle(1.35, 0.155, 60 + k), Transform3D(Basis(), Vector3(0.0, 0.335 + 0.21 * (k / 2), [-0.92, -0.62, -0.77][k]))])
		TeaHouse._put(out, Vector3(0.07, 1.25, 0.07), ReedHouse.POST, Vector3(-0.72, 0.75, 1.15))
		TeaHouse._beam(out, Vector3(-0.72, 1.33, 1.15), Vector3(-0.72, 1.33, 1.50), 0.05, 0.06, ReedHouse.POST)
		_body.add_child(GatheringView._joined(out))
		_body.add_child(ShopInteriors.lantern(Vector3(-0.72, 1.29, 1.42), 0.55))
		_body.add_child(MushroomHouse.glim(Vector3(-0.6, 1.1, 1.5), 4.5, 0.8))
		var pole := []
		FireHut._log(pole, Vector3(0, -1.5, 0), Vector3(0, 1.7, 0), 0.028, ReedHouse.POST.lightened(0.12))
		_pole = GatheringView._joined(pole)
		_pole.material_overlay = Arcane.born()
		_pole.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		_pole.set_instance_shader_parameter("light", 0.0)
		add_child(_pole)
		position = near
		rotation.y = PI / 2.0
		way.add_point(near, Vector3.ZERO, Vector3(4.0, 0, 0.6))
		way.add_point(far, Vector3(-4.0, 0, -0.4), Vector3.ZERO)

	func use() -> void:
		if _going:
			return
		aboard = true
		_going = true
		var player: CharacterBody3D = main.player
		player.rest("sit", to_global(SEAT), global_rotation.y + PI, to_global(HIPS))
		player.hold(self)
		Sound.at("mount", global_position, -12.0)

	func _physics_process(delta: float) -> void:
		var t := Time.get_ticks_msec() * 0.001
		_body.position.y = 0.015 * sin(t * 1.2)
		_body.rotation = Vector3(0.008 * sin(t * 0.8), 0, 0.012 * sin(t * 1.1 + 1.0))
		var long := way.get_baked_length()
		if _going:
			var was := rotation.y
			var back := -1.0 if over else 1.0
			var from := long - _along if over else _along
			var to := way.sample_baked(clampf(from + back * 0.6, 0.0, long)) - way.sample_baked(clampf(from - back * 0.6, 0.0, long))
			var facing := atan2(to.x, to.z)
			var off := absf(angle_difference(rotation.y, facing))
			rotation.y = rotate_toward(rotation.y, facing, 0.9 * delta)
			if off < 0.5:
				var left := minf(_along, long - _along)
				_along = minf(_along + PACE * clampf(left / 1.6 + 0.2, 0.2, 1.0) * (0.75 + 0.5 * maxf(sin(_beat * TAU), 0.0)) * delta, long)
			position = way.sample_baked(long - _along if over else _along)
			var last := _beat
			_beat = fposmod(_beat + delta / 2.4, 1.0)
			if _beat < last and global_position.distance_to(main.player.global_position) < 40.0:
				Sound.at("paddle", global_position, -15.0)
			if aboard and main.player.resting == "":                          # off on her broom, or over the side
				aboard = false
				main.player.hold(null)
			if aboard:
				main.player.global_position = to_global(SEAT + Vector3(0, _body.position.y, 0))
				main.player._model.rotation.y = global_rotation.y + PI
				main.player._yaw.rotation.y += angle_difference(was, rotation.y)
			if _along >= long:
				_land()
		elif over:                                                            # nobody there any more: it goes home
			_alone = _alone + delta if global_position.distance_to(main.player.global_position) > 16.0 else 0.0
			if _alone > 6.0:
				_alone = 0.0
				_going = true
		var push := 0.42 * sin(_beat * TAU) if _going else 0.0
		var lift := 0.35 * maxf(-cos(_beat * TAU), 0.0) if _going else 0.0
		_pole.position = _pole.position.lerp(Vector3(1.06, 0.15 + lift, -0.25), 1.0 - exp(-6.0 * delta))
		_pole.rotation.x = lerp_angle(_pole.rotation.x, push, 1.0 - exp(-6.0 * delta))
		_pole.set_instance_shader_parameter("light", move_toward(_pole.get_instance_shader_parameter("light"), 0.45 if _going else 0.0, delta))

	func _land() -> void:
		_going = false
		_along = 0.0
		_beat = 0.0
		over = not over
		if aboard:
			aboard = false
			main.player.hold(null)
			main.player.leave((get_parent() as Node3D).to_global(lands[1 if over else 0]))


## Hanging on its post. When she lifts a hand it goes out over the reeds, and what it cuts ties itself up and comes
## in to the others. The reeds are back after a while.
class Sickle extends Node3D:
	const LONG := 4.2
	var bed: MeshInstance3D
	var _blade: MeshInstance3D
	var _tied: MeshInstance3D
	var _t := -1.0

	func _ready() -> void:
		_blade = GatheringView._joined(ReedHouse.sickle())
		_blade.material_overlay = Arcane.born()
		_blade.set_instance_shader_parameter("tint", Vector3(Arcane.GOLD.r, Arcane.GOLD.g, Arcane.GOLD.b))
		_blade.set_instance_shader_parameter("light", 0.0)
		add_child(_blade)
		_blade.transform = _home()
		var post := []
		TeaHouse._put(post, Vector3(0.10, 1.35, 0.10), ReedHouse.POST, Vector3(-0.12, 0.62, 0))
		TeaHouse._put(post, Vector3(0.16, 0.03, 0.03), ReedHouse.POST.darkened(0.2), Vector3(-0.02, 1.16, 0))
		add_child(GatheringView._joined(post))
		_tied = MeshInstance3D.new()
		_tied.mesh = ReedHouse.bundle(1.35, 0.15, 27)
		_tied.visible = false
		add_child(_tied)

	func _home() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, PI), Vector3(0.03, 1.20, 0))

	func use() -> bool:
		if _t >= 0.0:
			return false
		_t = 0.0
		return true

	func _process(delta: float) -> void:
		if _t < 0.0:
			return
		_t += delta
		var k := clampf((_t - 0.8) / LONG, 0.0, 1.0)
		var z := lerpf(-1.95, 1.95, k)
		var mid := bed.position - position
		var up := smoothstep(0.0, 0.8, _t) * (1.0 - smoothstep(LONG + 0.8, LONG + 2.0, _t))
		var swing := sin(_t * 5.2)
		var home := _home()
		var way := Transform3D(Basis(Vector3.UP, 0.9 * swing) * Basis(Vector3.RIGHT, PI / 2.0), mid + Vector3(1.15 * swing, 0.62, z))
		_blade.transform = home.interpolate_with(way, up)
		_blade.position.y += 0.5 * sin(PI * up)
		_blade.set_instance_shader_parameter("light", 0.55 * up)
		var fresh := smoothstep(80.0, 110.0, _t)
		bed.set_instance_shader_parameter("cut", z if k < 1.0 and _t > 0.8 else -99.0 if _t < 0.8 else lerpf(2.2, -2.2, fresh))
		var done := smoothstep(LONG + 0.6, LONG + 2.6, _t)
		_tied.visible = k > 0.06 and _t < 100.0
		_tied.scale = Vector3.ONE * maxf(lerpf(0.3, 1.0, k) * (1.0 - smoothstep(94.0, 100.0, _t)), 0.02)
		var from := mid + Vector3(0, 1.35 + 0.06 * sin(_t * 3.0), z - 0.5)
		var to := ReedHouse.STACK + Vector3(0.03, 0.70, 0.0) - position
		_tied.position = from.lerp(to, done) + Vector3(0, 0.9 * sin(PI * done), 0)
		_tied.rotation = Vector3((1.0 - done) * _t * 1.6, 0, 0)
		if _t > LONG + 2.6 and _t - delta <= LONG + 2.6:
			Sound.at("tap", _tied.global_position, -12.0)
		if _t > 111.0:
			bed.set_instance_shader_parameter("cut", -99.0)
			_t = -1.0


static func sickle() -> Array:
	var out := []
	FireHut._log(out, Vector3(0, -0.02, 0), Vector3(0, 0.20, 0), 0.020, Color("8a5a3a"))
	for k in 9:
		var a := lerpf(-0.35, 2.5, k / 9.0)
		var b := lerpf(-0.35, 2.5, (k + 1) / 9.0)
		var mid := Vector3(0.17, 0.27, 0)
		TeaHouse._beam(out, mid + Vector3(-cos(a), sin(a), 0) * 0.18, mid + Vector3(-cos(b), sin(b), 0) * 0.18, 0.008, 0.045 * (1.0 - 0.07 * k), Color("b9bcc6"))
	return out


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * _ground(house, x, z), g.basis * way_, what]
	var on := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * Vector3(x, 0, z), g.basis * way_, what]
	return {
		"keep": [on.call(-0.95, -0.75, Vector3(-1, 0, -0.8), "idle"), on.call(1.5, -0.8, Vector3(0, 0, -1), "idle"), on.call(0.75, 3.4, Vector3(0.2, 0, 1), "idle"), on.call(3.75, -1.2, Vector3(1, 0, 0.1), "idle")],
		"cut": [on.call(-3.75, 4.75, Vector3(-1, 0, -0.2), "kneel"), on.call(-3.8, 2.35, Vector3(-1, 0, 0.3), "kneel"), on.call(3.95, 0.4, Vector3(1, 0, 0), "kneel"), out.call(-0.7, -8.85, Vector3(0, 0, -1), "idle"), out.call(-5.2, -9.45, Vector3(0, 0, -1), "idle"), on.call(1.6, 4.75, Vector3(0, 0, 1), "kneel")],
		"tie": [out.call(7.9, -9.6, Vector3(0, 0, -1), "idle"), out.call(8.3, -11.75, Vector3(0, 0, 1), "idle"), on.call(-1.9, 3.3, Vector3(0, 0, -1), "kneel"), out.call(-2.3, -11.2, Vector3(0, 0, 1), "idle")],
		"play": [on.call(1.2, 4.7, Vector3(0.2, 0, 1), "kneel"), on.call(3.9, -4.4, Vector3(1, 0, 0.2), "kneel"), out.call(2.0, -9.6, Vector3(-1, 0, 0), "idle"), on.call(3.8, 3.4, Vector3(1, 0, 0), "idle")],
		"rest": [on.call(-1.25, 4.12, Vector3.BACK, "sit"), on.call(-0.55, 4.12, Vector3.BACK, "sit"), on.call(2.3, 4.7, Vector3(0, 0, 1), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 5.0 and p.z > -4.0 and p.z < 6.0 or p.x > 2.6 and p.x < 5.0 and p.z > -10.0 and p.z < 0.0 or open and (p.x > -7.6 and p.x < 10.0 and p.z > -12.4 and p.z < -7.0 or absf(p.x - FERRY) < 1.6 and p.z > 8.0)


static func way(p: Vector2, t: Vector2) -> Vector2:
	return Gathering.around("reed", p, t, THINGS, TURNS)
