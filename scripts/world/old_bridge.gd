class_name OldBridge
extends RefCounted
## The stone bridge over the river in Mossveil, as Gathering builds it: one wide arch, a paved way over it with a low
## wall on either side, and a gateway where one comes from town. The town is at +Z, and the river runs to +X.

const FROM := -14.0
const TILL := 15.0
const MID := 0.5
const SPAN := 9.3                 # half of it
const TALL := 5.6
const HALF := 2.2                 # from the middle to the outside of the wall
const RING := 0.62
const WIDE := 2.2
const BACK := -15.0
const FRONT := 15.8
const STONE := Color("b3ab9b")
const MOSS := [Color("6f9a4e"), Color("86ad58"), Color("5b8646"), Color("9dbb63")]
const GATE := Vector2(1.0, 27.0)
const TOWN := "Ferns\nfrom Mossveil"
const BENCH := Vector2(1.42, 4.6)
const BEDS := [Vector2(-4.4, 18.6), Vector2(-4.0, -17.6), Vector2(4.2, -18.4)]
const THINGS := [Rect2(1.7, 17.0, 1.6, 1.2), Rect2(-5.5, 17.8, 2.2, 1.6), Rect2(-5.1, -18.4, 2.2, 1.6), Rect2(3.1, -19.2, 2.2, 1.6)]
const TURNS := [Vector2(0, 17.0), Vector2(1.2, 18.6), Vector2(3.7, 18.7), Vector2(-2.9, 17.4), Vector2(-2.9, 19.9), Vector2(-5.9, 19.9), Vector2(0, -15.6), Vector2(-2.5, -16.4), Vector2(-2.5, -18.8), Vector2(-5.6, -18.8), Vector2(2.7, -16.9), Vector2(2.7, -19.6), Vector2(5.7, -19.6)]
const INSIDE := []
const LANTERNS := []
const WHO := [
	[8.0, 17.6, "tend", "a"], [8.6, 18.2, "tend", "o"], [9.5, 18.0, "walk", "a"],
	[13.0, 18.6, "play", "c"], [13.2, 18.6, "play", "c"], [16.0, 21.6, "rest", "a"],
]
const TALK := [
	["“Don't scrub that off. It took ten years to grow”", "“Which side are you from?” “Both, since last week”", "Somebody's sweeping leaves off the stones, one at a time"],
	["“Mine came out first!” “That's MY stick!” “They're both sticks!”", "“My gran used to talk about this bridge.” “What did she say?” “Mostly that it was gone”", "“It doesn't wobble at all.” “It's stone, dear”"],
	["“Hear that? That's the river, talking in its sleep”", "“Shall we go back?” “When the light's gone off the water”", "A leaf goes under the bridge, and comes out on the other side"],
]

static var _ends := {}


## How the ground lies at either end, as the house sees it: [back, front].
static func ends() -> Array:
	var k := maxi(Gathering.site("bridge"), 0)
	if not _ends.has(k):
		var g := Gathering.at("bridge", k)
		var low := func(z: float) -> float:
			var h := -INF
			for x: float in [-1.6, 0.0, 1.6]:
				var p := g * Vector3(x, 0, z)
				h = maxf(h, Island.height(p.x, p.z) - g.origin.y)
			return h
		_ends[k] = [low.call(FROM), low.call(TILL), g]
	return _ends[k]


static func deck(z: float) -> float:
	var u := clampf((z - FROM) / (TILL - FROM), 0.0, 1.0)
	return lerpf(ends()[0], ends()[1], u) + 1.5 * sin(PI * u) + 0.06


static func _lean(z: float) -> Basis:
	return Basis(Vector3.RIGHT, -atan((deck(z + 0.2) - deck(z - 0.2)) / 0.4))


static func _soil(z: float, x := 0.0) -> float:
	var g: Transform3D = ends()[2]
	var p := g * Vector3(x, 0, z)
	return Island.height(p.x, p.z) - g.origin.y


static func _foot() -> float:
	return deck(MID) - 0.42 - RING - TALL


# ---- what it's made of ----

static func _chunk(blocks: Array) -> Array:
	var mid := Vector3.ZERO
	for one: Array in blocks:
		mid += (one[1] as Transform3D).origin / blocks.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Array in blocks:
		st.append_from(one[0], 0, Transform3D(Basis(), -mid) * one[1])
	st.set_material(Palette.craft())
	return [st.commit(), Transform3D(Basis(), mid)]


static func _dye(rng: RandomNumberGenerator) -> Color:
	var c := STONE.darkened(rng.randi_range(0, 4) * 0.055)
	return c.lerp(Color("8d9a78"), 0.35) if rng.randf() < 0.22 else c


## The stones of the arch, from one foot to the other: [stone, still there].
static func _ring() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	const MANY := 29
	for k in MANY:
		var a := PI * (k + 0.5) / MANY
		var at := func(b: float, r: float) -> Vector3: return Vector3(0, _foot() + (TALL + r) * sin(b), MID - (SPAN + r) * cos(b))
		var long: float = (at.call(a - PI / MANY * 0.5, RING * 0.5) as Vector3).distance_to(at.call(a + PI / MANY * 0.5, RING * 0.5))
		var way: Vector3 = (at.call(a + 0.01, 0.3) - at.call(a - 0.01, 0.3)).normalized()
		var turn := Basis(Vector3.RIGHT, -atan2(way.y, way.z))
		var some := []
		for j in 4:
			TeaHouse._block(some, Vector3(1.09, RING + 0.05 * (k % 2), snappedf(long - 0.015, 0.01)), _dye(rng), Transform3D(turn, at.call(a, RING * 0.5) + Vector3((j - 1.5) * 1.1, 0, 0)))
		out.append([_chunk(some), k < 5 or k > MANY - 6])
	for s: float in [-1.0, 1.0]:                                            # the feet it springs from
		for row in 6:
			var some := []
			for j in 4:
				TeaHouse._block(some, Vector3(1.14, 0.55, 1.15), _dye(rng), Transform3D(Basis(), Vector3((j - 1.5) * 1.14, _foot() - 0.25 - row * 0.56, MID + s * (SPAN + 0.42))))
			out.append([_chunk(some), true])
	return out


## The walls between the arch and the way over it.
static func _sides() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	const LONG := 0.86
	var cols := int((TILL - FROM) / LONG)
	for s: float in [-1.0, 1.0]:
		var some := []
		for c in cols + 1:
			for row in 18:
				var z := FROM + (c + 0.5 * (row % 2)) * LONG
				if z > TILL:
					continue
				var top := deck(z) - 0.10
				var y := top - 0.21 - row * 0.42
				var t := (z - MID) / (SPAN + RING)
				var arch := _foot() + (TALL + RING) * sqrt(maxf(1.0 - t * t, 0.0)) if absf(t) < 1.0 else -INF
				if y + 0.05 < arch or y + 0.2 < _soil(z, s * 2.0) - 0.4:
					continue
				var tall := 0.41
				TeaHouse._block(some, Vector3(0.42, tall, LONG - 0.015), _dye(rng), Transform3D(_lean(z), Vector3(s * (HALF - 0.27), y, z)))
			if (c + 1) % 3 == 0 or c == cols:
				if not some.is_empty():
					out.append([_chunk(some), absf(FROM + c * LONG - MID) > SPAN + 1.6])
				some = []
	return out


static func _way_over() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var z := FROM - 0.9
	while z < TILL + 1.0:
		var some := []
		var x := -HALF + 0.05
		var long := rng.randf_range(0.50, 0.66)
		while x < HALF - 0.1:
			var w := minf(rng.randf_range(0.6, 1.05), HALF - 0.05 - x)
			if HALF - 0.05 - x - w < 0.3:
				w = HALF - 0.05 - x
			TeaHouse._block(some, Vector3(snappedf(w - 0.02, 0.01), 0.20, snappedf(long - 0.02, 0.01)), _dye(rng).lightened(0.05), Transform3D(_lean(z), Vector3(x + w * 0.5, deck(z) - 0.10 + rng.randf_range(-0.008, 0.008), z)))
			x += w
		out.append(_chunk(some))
		z += long
	for s: float in [-1.0, 1.0]:
		z = FROM
		while z < TILL - 0.3:
			var some := []
			var turn := _lean(z)
			for row in 2:
				for j in 2:
					TeaHouse._block(some, Vector3(0.32, 0.30, 0.53), _dye(rng), Transform3D(turn, Vector3(s * (HALF - 0.20), deck(z + j * 0.54) + 0.13 + row * 0.30, z + (j + 0.5 * (row % 2)) * 0.54)))
			TeaHouse._block(some, Vector3(0.46, 0.13, 1.07), STONE.lightened(0.06).darkened(rng.randf() * 0.08), Transform3D(turn, Vector3(s * (HALF - 0.20), deck(z + 0.4) + 0.66, z + 0.4)))
			out.append(_chunk(some))
			z += 1.08
	return out


## The gateway, and two short posts at the far end.
static func _gateway() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var y := deck(TILL)
	for s: float in [-1.0, 1.0]:
		for row in 9:
			var big := 0.92 if row == 0 or row == 8 else 0.74
			TeaHouse._block(out, Vector3(big, 0.40, big), _dye(rng), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), Vector3(s * 2.15, y - 0.35 + row * 0.40, FRONT - 0.3)))
	for k in 11:
		var a := PI * (k + 0.5) / 11.0
		var r := 2.15
		TeaHouse._block(out, Vector3(0.60 if k != 5 else 0.66, 0.62 if k != 5 else 0.82, 0.62 if k != 5 else 0.74), _dye(rng) if k != 5 else STONE.lightened(0.1), Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(cos(a) * r, y + 3.10 + sin(a) * r, FRONT - 0.3)))
	for s: float in [-1.0, 1.0]:
		for row in 4:
			var big := 0.66 if row in [0, 3] else 0.54
			TeaHouse._block(out, Vector3(big, 0.36, big), _dye(rng), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)), Vector3(s * 2.05, deck(FROM) - 0.2 + row * 0.36, FROM - 0.35)))
	return out


static func base() -> Array:
	return (_ring() + _sides()).filter(func(one: Array) -> bool: return one[1]).map(func(one: Array) -> Array: return one[0])


static func ruin(_sea: float) -> Array:
	var out := base()
	var rng := RandomNumberGenerator.new()
	rng.seed = 79
	for s: float in [-1.0, 1.0]:
		for row in 3 if s < 0.0 else 5:
			TeaHouse._block(out, Vector3(0.74, 0.40, 0.74), _dye(rng), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)), Vector3(s * 2.15, deck(TILL) - 0.35 + row * 0.40, FRONT - 0.3)))
	for k in 5:
		var at := Vector3([-3.9, -3.2, 3.6, 4.4, -4.6][k], 0, [16.6, 17.5, 15.4, 16.2, 15.2][k])
		TeaHouse._block(out, Vector3(0.62, 0.40, 0.60), _dye(rng), Transform3D(Basis.from_euler(Vector3(0.3 - k * 0.12, k * 1.3, 0.2)), at + Vector3(0, _soil(at.z, at.x) + 0.08, 0)))
	return out


static func parts(k: int, _sea: float) -> Array:
	if k == 0:
		return _ring().filter(func(one: Array) -> bool: return not one[1]).map(func(one: Array) -> Array: return one[0])
	return _sides().filter(func(one: Array) -> bool: return not one[1]).map(func(one: Array) -> Array: return one[0]) + _way_over() + _gateway()


## From both banks to the middle.
static func when(at: Vector3) -> float:
	return clampf(1.0 - absf(at.z - MID) / 15.0, 0.0, 1.0)


static func panes() -> Array:
	return []


static func solids(v: GatheringView, house: Node3D, walls: bool, _sea: float) -> void:
	if not walls:
		return
	var z := FROM - 1.0
	while z < TILL + 1.0:
		var turn := _lean(z + 0.75)
		v._solid(house, Vector3(HALF * 2.0, 0.5, 1.56), Transform3D(turn, Vector3(0, deck(z + 0.75) - 0.25, z + 0.75)))
		if z > FROM - 0.2 and z < TILL - 0.8:
			for s: float in [-1.0, 1.0]:
				v._solid(house, Vector3(0.44, 1.0, 1.56), Transform3D(turn, Vector3(s * (HALF - 0.20), deck(z + 0.75) + 0.25, z + 0.75)))
		z += 1.5
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		v._solid(house, Vector3(HALF * 2.0, 0.6, 2.6), Transform3D(Basis(Vector3.RIGHT, -atan2(TALL * cos(a), SPAN * sin(a))), Vector3(0, _foot() + (TALL + 0.3) * sin(a), MID - (SPAN + 0.3) * cos(a))))
	for s: float in [-1.0, 1.0]:
		v._solid(house, Vector3(0.8, 4.0, 0.8), Transform3D(Basis(), Vector3(s * 2.15, deck(TILL) + 1.4, FRONT - 0.3)))
		v._solid(house, Vector3(0.6, 1.6, 0.6), Transform3D(Basis(), Vector3(s * 2.05, deck(FROM) + 0.4, FROM - 0.35)))


# ---- what grows on it, and what's put there ----

static func _frond(st: SurfaceTool, at: Vector3, way: Vector3, long: float, dye: Color) -> void:
	var last := at
	var side := way.cross(Vector3.UP).normalized()
	for k in range(1, 8):
		var t := k / 7.0
		var next := at + way * long * t + Vector3(0, long * (1.15 * t - 1.25 * t * t), 0)
		TownKit.tube(st, last, next, 0.006, 0.005, dye.darkened(0.25), 4)
		for s: float in [-1.0, 1.0]:
			TownKit.leaf(st, next, (side * s + way * 0.45).normalized(), (Vector3.UP + way * 0.2).normalized(), long * 0.36 * sin(PI * (0.18 + t * 0.78)), dye.lightened(0.06 * (k % 2)))
		last = next


static func _fern(st: SurfaceTool, at: Vector3, big: float, rng: RandomNumberGenerator) -> void:
	for k in 8:
		var a := TAU * k / 8.0 + rng.randf() * 0.4
		_frond(st, at, Vector3(cos(a), 0, sin(a)), big * rng.randf_range(0.8, 1.15), MOSS[rng.randi() % 4])


static func trim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	TownKit.kind(st, TownKit.MATTE)
	for k in 46:                                                              # moss, in small cushions, along the wall and on the arch
		var s := 1.0 if k % 2 else -1.0
		var z := rng.randf_range(FROM + 0.8, TILL - 0.8)
		for j in rng.randi_range(6, 15):
			var big := rng.randf_range(0.035, 0.095)
			var p := Vector3(s * (HALF - 0.20 + rng.randf_range(-0.2, 0.2)), 0.0, clampf(z + rng.randfn(0.0, 0.26), FROM + 0.3, TILL - 0.3))
			p.y = deck(p.z) + 0.72
			if k % 3 == 0:
				p.x = s * (HALF - 0.04)
				p.y = deck(p.z) + rng.randf_range(-0.55, 0.5)
			TownKit.ball(st, p, Vector3(big * 0.6, big, big * 1.2) if k % 3 == 0 else Vector3(big, big * 0.55, big * 1.15), MOSS[(k + j) % 4].darkened(0.12 + rng.randf() * 0.16), 8)
	for k in 64:                                                              # and ivy, hanging down the sides
		var s := 1.0 if k % 2 else -1.0
		var at := Vector3(s * (HALF + 0.05), 0, FROM + 1.2 + k * 0.42 + rng.randf_range(-0.2, 0.2))
		at.y = deck(at.z) + 0.60
		var long := rng.randf_range(0.7, 2.1)
		var steps := int(long / 0.13)
		var last := at
		for j in steps:
			var next := last + Vector3(s * (0.03 if j < 2 else 0.0), -0.13, rng.randf_range(-0.035, 0.035))
			TownKit.tube(st, last, next, 0.008, 0.007, Color("5d5238"), 4)
			TownKit.leaf(st, next, Vector3(0, -0.6, 1.0 if j % 2 else -1.0).normalized(), Vector3(s, 0.35, 0).normalized(), rng.randf_range(0.12, 0.20), MOSS[(j + k) % 4])
			if j % 4 == 3 and k % 3 == 0:
				TownKit.flower(st, next + Vector3(s * 0.03, 0, 0), Vector3(s, 0.3, 0).normalized(), 0.05, Color("fff4ea"))
			last = next
	var y := deck(TILL)
	for f: float in [-0.68, 0.08]:                                             # round the gateway
		for k in 26:
			var a := PI * k / 25.0
			var p := Vector3(cos(a) * 2.42, y + 3.10 + sin(a) * 2.42, FRONT + f)
			for j in 3:
				TownKit.leaf(st, p + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1), 0), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 0.6), 0).normalized(), Vector3(0, 0.3, signf(f + 0.3)).normalized(), rng.randf_range(0.12, 0.2), MOSS[(k + j) % 4])
			if k % 3 == 1:
				TownKit.flower(st, p + Vector3(0, 0, 0.05 * signf(f + 0.3)), Vector3(0, 0.1, signf(f + 0.3)), 0.075, [Color("fff4ea"), Color("ffc4d8")][k % 2])
	return st.commit()


static func gift() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	TownKit.kind(st, TownKit.MATTE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_fern(st, Vector3(-0.05, 0.30, 0.0), 0.36, rng)
	_fern(st, Vector3(0.10, 0.28, 0.08), 0.24, rng)
	return [TeaHouse.basket(), st.commit()]


static func furnish(v: GatheringView, house: Node3D, sea: float) -> void:
	var paint: Material = TownGrowth._material(TownKit.PAINT)
	house.add_child(ShopInteriors.lantern(Vector3(0, deck(TILL) + 4.90, FRONT - 0.3), 0.95))
	house.add_child(MushroomHouse.glim(Vector3(0, deck(TILL) + 4.2, FRONT - 0.3), 8.0, 1.1))
	for s: float in [-1.0, 1.0]:
		var top := Vector3(s * 2.05, deck(FROM) + 1.05, FROM - 0.35)
		var arm := []
		FireHut._log(arm, top, top + Vector3(0, 1.0, 0), 0.045, TeaHouse.OAK)
		TeaHouse._beam(arm, top + Vector3(0, 0.95, 0), top + Vector3(-s * 0.42, 1.0, 0), 0.05, 0.06, TeaHouse.OAK)
		house.add_child(v._joined(arm))
		house.add_child(ShopInteriors.lantern(top + Vector3(-s * 0.36, 0.96, 0), 0.6))
	house.add_child(MushroomHouse.glim(Vector3(0, deck(FROM) + 1.8, FROM - 0.4), 6.0, 0.8))
	var bench := DecorView.build_item("bench")
	bench.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(BENCH.x, deck(BENCH.y) - 0.02, BENCH.y))
	house.add_child(bench)
	v._seat(bench, "bench")
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	for at: Vector2 in BEDS:                                                 # ferns and small stones, that somebody looks after
		var node := Node3D.new()
		node.position = GatheringView._ground(house, at.x, at.y)
		house.add_child(node)
		var edge := []
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		TownKit.kind(st, TownKit.MATTE)
		for k in 14:
			var a := TAU * k / 14.0
			TeaHouse._block(edge, Vector3(0.34, 0.24, 0.22), _dye(rng), Transform3D(Basis(Vector3.UP, -a + PI / 2.0), Vector3(cos(a) * 0.95, 0.03, sin(a) * 0.66)))
		for k in 5:
			_fern(st, Vector3((k - 2) * 0.32, 0.02, 0.18 * (k % 2) - 0.08), rng.randf_range(0.34, 0.52), rng)
		for k in 14:
			TownKit.flower(st, Vector3(rng.randf_range(-0.75, 0.75), rng.randf_range(0.10, 0.22), rng.randf_range(-0.45, 0.45)), Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)).normalized(), 0.05, [Color("fff4ea"), Color("ffc4d8"), Color("cdbcff")][k % 3])
		node.add_child(v._joined(edge))
		v._thing(node, st.commit(), paint, Vector3.ZERO, 70.0)
	var game := Sticks.new()
	game.water = sea
	game.main = v.main
	house.add_child(game)
	v.sticks = game
	v._touch(house, "bridge.stick", Vector3(0.7, 1.1, 1.8), Vector3(-1.95, deck(-1.4) + 0.5, -1.4))


## Two sticks go in on one side, and she's to see which comes out first on the other.
class Sticks extends Node3D:
	const FALL := 0.9
	var water := 0.0
	var main: Node
	var _pair := []
	var _t := 0.0

	func drop() -> bool:
		if not _pair.is_empty():
			return false
		_t = 0.0
		for k in 2:
			var some := []
			FireHut._log(some, Vector3(-0.17, 0, 0), Vector3(0.17, 0.02, 0.02), 0.018, [Color("8a6242"), Color("5e4a3c")][k])
			TeaHouse._beam(some, Vector3(0.02, 0.01, 0), Vector3(0.09, 0.05, 0.08), 0.014, 0.014, [Color("8a6242"), Color("5e4a3c")][k])
			var stick: MeshInstance3D = GatheringView._joined(some)
			add_child(stick)
			_pair.append({"node": stick, "z": -1.55 + k * 0.7, "pace": randf_range(0.62, 0.84), "out": false})
		return true

	func _process(delta: float) -> void:
		if _pair.is_empty():
			return
		_t += delta
		var from := OldBridge.deck(-1.4) + 0.95
		for one: Dictionary in _pair:
			var fall := clampf(_t / FALL, 0.0, 1.0)
			var sail := maxf(_t - FALL, 0.0)
			var x: float = -2.75 + sail * one.pace + 0.12 * sin(sail * 1.3 + one.z)
			one.node.position = Vector3(x, lerpf(from, water + 0.03 + 0.012 * sin(_t * 2.4 + one.z), fall * fall), one.z + 0.16 * sin(sail * 0.7 + one.z * 3.0))
			one.node.rotation = Vector3(0, one.z * 2.0 + sail * 0.22 + 0.5 * sin(sail * 0.6), (1.0 - fall) * 2.0)
			if not one.out and x > 2.6:
				one.out = true
				if not _pair.any(func(other: Dictionary) -> bool: return other.out and other != one) and main.player.global_position.distance_to(global_position) < 30.0:
					main.build.say("Yours came out first" if one == _pair[0] else "The other one came out first. By a leaf's width")
		if _t > 22.0:
			for one: Dictionary in _pair:
				one.node.queue_free()
			_pair.clear()


# ---- who's there, and how they walk ----

static func spots(house: Node3D, _sea: float) -> Dictionary:
	var g := house.global_transform
	var out := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * GatheringView._ground(house, x, z), g.basis * way_, what]
	var on := func(x: float, z: float, way_: Vector3, what: String) -> Array: return [g * Vector3(x, deck(z), z), g.basis * way_, what]
	return {
		"tend": [on.call(-1.3, -5.6, Vector3(-1, 0, 0), "kneel"), out.call(-4.4, 17.3, Vector3(0, 0, 1), "kneel"), on.call(1.3, 9.2, Vector3(1, 0, 0), "kneel"), out.call(-4.0, -16.4, Vector3(0, 0, -1), "kneel"), on.call(-1.2, 11.6, Vector3(-1, 0, 0.1), "idle"), out.call(4.2, -17.1, Vector3(0, 0, -1), "kneel")],
		"walk": [out.call(0.8, -21.5, Vector3(0, 0, -1), "idle"), on.call(-1.25, 3.4, Vector3(-1, 0, 0), "idle"), out.call(1.0, 21.5, Vector3(0.3, 0, 1), "idle"), on.call(1.2, -3.6, Vector3(1, 0, 0), "talk")],
		"play": [on.call(-1.35, 0.9, Vector3(-1, 0, 0), "idle"), on.call(1.35, 0.4, Vector3(1, 0, 0), "idle"), on.call(1.35, 1.5, Vector3(1, 0, 0), "idle"), on.call(-1.35, 2.0, Vector3(-1, 0, 0), "talk")],
		"rest": [on.call(1.22, 4.25, Vector3.LEFT, "sit"), on.call(1.22, 4.95, Vector3.LEFT, "sit"), on.call(-1.25, 6.4, Vector3(-1, 0, 0), "idle")],
	}


static func clear(p: Vector3, open: bool) -> bool:
	return absf(p.x) < 3.2 and p.z > FROM - 2.4 and p.z < FRONT + 1.6 or open and (BEDS.any(func(b: Vector2) -> bool: return b.distance_to(Vector2(p.x, p.z)) < 1.7) or absf(p.x) < 1.3 and absf(p.z) < 23.0)


## 1 on the town's side, -1 on the far side, 0 on the bridge.
static func side(p: Vector2) -> int:
	return 1 if p.y > 16.3 else -1 if p.y < -15.0 else 0


static func way(p: Vector2, t: Vector2) -> Vector2:
	const LINE := -0.25
	var here := side(p)
	var there := side(t)
	if here == there and here != 0:
		return Gathering.around("bridge", p, t, THINGS, TURNS)
	if here == 0:
		var to := t.y if there == 0 else there * 16.0 + 1.1 * float(there > 0)
		if absf(p.y - to) < 0.8 and there == 0:
			return t
		return Vector2(LINE, p.y + signf(to - p.y) * minf(1.2, absf(to - p.y))) if absf(p.x - LINE) > 0.15 else Vector2(LINE, to)
	var mouth := Vector2(LINE, 17.1 if here > 0 else -15.8)
	if absf(p.x - LINE) < 0.3 and absf(p.y - mouth.y) < 1.0:
		return Vector2(LINE, 14.0 if here > 0 else -13.0)
	return Gathering.around("bridge", p, mouth, THINGS, TURNS)
