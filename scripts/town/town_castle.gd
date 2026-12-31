class_name TownCastle
extends RefCounted
## The castle behind the Guild Hall: a round keep with a stair that winds up along its wall to a lookout, a great hall
## on its west side, where one comes in, and a library on its east side. Everything is measured from the keep's middle.

const AT := Vector3(0, 6.0, -170.5)
const FLOOR := 0.06
const NEAR := 4.6                  # a wing begins inside the keep's wall
const FAR := 14.5
const DEEP := 3.5
const THICK := 0.6
const HIGH := 6.2
const RIDGE := 10.3
const FOOT := -7.0
const GATE_X := -8.9
const GATE := 0.95
const SPRING := 2.5
const HOLE := GATE + 0.05         # the plaster keeps behind the stones of the arch
const FLOORS := [FLOOR, 7.4, 14.8, 22.2]
const HEAD := 34.0
const SPIRE := 18.0


static func keep() -> RoundTower:
	var k := RoundTower.new()
	k.front = 0.0
	k.outline = [[FOOT, 6.25], [21.1, 5.8], [22.14, 6.45]]
	k.base = FOOT
	k.foot = FOOT
	k.room = 4.7
	k.well = 3.2
	k.floors = FLOORS
	k.flights = [[110.0, 320.0], [340.0, 550.0], [570.0, 780.0]]
	k.clear = 2.4
	k.doors = [[90.0, 0.85, 0.0, 2.3], [270.0, 0.85, 0.0, 2.3]]
	k.windows = [[0.0, 10.4, 0.9, 1.9], [215.0, 10.0, 0.9, 1.9], [270.0, 11.2, 0.8, 1.6], [90.0, 17.8, 0.9, 1.9], [0.0, 18.0, 0.9, 1.9], [180.0, 17.6, 0.9, 1.9], [270.0, 18.6, 0.8, 1.6]]
	k.blind = [[140.0, 3.4, 0.6, 1.2], [180.0, 4.2, 0.8, 1.6], [220.0, 3.4, 0.6, 1.2]]
	k.row = 0.6
	k.dyes = TownStone.CREAMS
	k.plaster = TownStone.CREAMS[3]
	k.luck = 41
	k.look = {"y": 22.2, "lip": 23.15, "top": 25.6, "spring": 24.2, "many": 12, "pier": 5.0}
	k.rings = [[-0.3, 0.0, 0.14], [7.1, 7.4, 0.12], [14.5, 14.8, 0.12]]
	k.corbels = 44
	return k


## Whether a point of the ground lies under the castle, by at least `within`.
static func covers(p: Vector2, within := 0.0) -> bool:
	var d := p - Vector2(AT.x, AT.z)
	return d.length() < 6.0 - within or (absf(d.x) < FAR - within and absf(d.y) < DEEP - within)


static func _box(f: TownStone.Faces, a: Vector3, b: Vector3) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	for s in 2:
		var x := hi.x if s == 1 else lo.x
		var y := hi.y if s == 1 else lo.y
		var z := hi.z if s == 1 else lo.z
		var way := 1.0 if s == 1 else -1.0
		f.quad(Vector3(x, lo.y, lo.z), Vector3(x, lo.y, hi.z), Vector3(x, hi.y, hi.z), Vector3(x, hi.y, lo.z), Vector3(way, 0, 0), Vector2(lo.z, lo.y), Vector2(hi.z, lo.y), Vector2(hi.z, hi.y), Vector2(lo.z, hi.y), Color.WHITE, true)
		f.quad(Vector3(lo.x, y, lo.z), Vector3(hi.x, y, lo.z), Vector3(hi.x, y, hi.z), Vector3(lo.x, y, hi.z), Vector3(0, way, 0), Vector2(lo.x, lo.z), Vector2(hi.x, lo.z), Vector2(hi.x, hi.z), Vector2(lo.x, hi.z), Color.WHITE, true)
		f.quad(Vector3(lo.x, lo.y, z), Vector3(hi.x, lo.y, z), Vector3(hi.x, hi.y, z), Vector3(lo.x, hi.y, z), Vector3(0, 0, way), Vector2(lo.x, lo.y), Vector2(hi.x, lo.y), Vector2(hi.x, hi.y), Vector2(lo.x, hi.y), Color.WHITE, true)


static func _clad(root: Node3D, a: Vector3, b: Vector3, bare: Array, luck: int) -> void:
	var size := (b - a).abs()
	TownStone.clad(root, size, Transform3D(Basis(), (a + b) / 2.0), 0.55, TownStone.CREAMS, luck, bare)


static func build() -> Node3D:
	var root := Node3D.new()
	root.set_meta("piece", true)
	root.position = AT
	var k := keep()
	var tower := k.build()
	root.add_child(tower)
	var parts := []
	for d: Array in k.doors:                                      # the doors are trimmed on the room's side too
		k.ring_of(parts, d[0], k.room + 0.1, d[1] + 0.02, d[3], 9, 0.28)
	TownStone.skin(CottageKit._join(root, parts))
	_crown(root, k)
	for s: float in [-1.0, 1.0]:
		_wing(root, k, s)
	_porch(root, k)
	_chart(root)
	return root


## The narrower tower over the lookout, four turrets round it, and the tall spire.
static func _crown(root: Node3D, k: RoundTower) -> void:
	var top: float = k.look.top
	var deck := TownStone.Faces.new()
	k.block(deck, 0.0, 360.0, 0.0, 6.42, top + 0.12, top + 0.26)
	k._show(root, deck, Motifs.material("planks", Color("8f6a4a"), Color("5f432f"), 3))
	var skirt := TownStone.Faces.new()                            # a slate slope from the drum down to the parapet
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for q in 24:
		var a := q * 15.0
		TownHouse._lay(skirt, k.spot(a, 6.75, top + 0.24), k.spot(a + 15.0, 6.75, top + 0.24), k.spot(a, 4.1, top + 1.7), k.spot(a + 15.0, 4.1, top + 1.7), TownStone.BLUES, rng, 0.36, 0.36)
	skirt.put(root)
	var under := Palette.cyl(4.05, 6.70, 1.44, Color("4a3d3a"), Vector3(0, top + 0.94, 0), false, 24)
	root.add_child(under)
	var core := Palette.cyl(4.05, 4.15, HEAD - top - 1.0, TownStone.CREAMS[3], Vector3(0, (HEAD + top + 1.0) / 2.0, 0), false, 32)
	core.material_override = Motifs.material("plaster", TownStone.CREAMS[3], TownStone.CREAMS[3].darkened(0.08), 3)
	root.add_child(core)
	TownStone.drum(root, Vector3.ZERO, 4.2, 4.1, top + 1.4, HEAD, 0.55, TownStone.CREAMS, 0, 0.0, 77)
	var trim := TownStone.Faces.new()
	for q in 30:
		k.block(trim, q * 12.0 + 0.15, q * 12.0 + 11.85, 3.9, 4.32, 28.9, 29.12, Palette._tone(TownStone.COPE[q % 3], 3))
		k.block(trim, q * 12.0 + 0.15, q * 12.0 + 11.85, 3.9, 4.50, HEAD - 0.28, HEAD, Palette._tone(TownStone.COPE[(q + 1) % 3], 3))
	trim.put(root)
	for q in 8:
		var a := q * 45.0
		TownStone.window(root, Transform3D(Basis(Vector3.UP, k.turn(a)), k.spot(a, 4.24, 31.2)), 0.85, 2.0)
	TownStone.spire(root, Vector3(0, HEAD, 0), 4.95, SPIRE, 24, TownStone.BLUES, 0.0, 0.46)
	for q in 4:
		var a := 45.0 + q * 90.0
		var at := k.spot(a, 5.35, top + 0.3)
		_turret(root, at, 0.85, 0.85, 4.0, 0.95, 3.6, 61 + q)
		TownStone.window(root, Transform3D(Basis(Vector3.UP, k.turn(a)), at + k.spot(a, 0.84, 2.8)), 0.4, 0.9)


static func _turret(root: Node3D, at: Vector3, r0: float, r1: float, high: float, over: float, roof: float, luck: int) -> void:
	var core := Palette.cyl(r1 * 0.95, r0 * 0.95, high, TownStone.CREAMS[3], at + Vector3(0, high / 2.0, 0), false, 20)
	root.add_child(core)
	TownStone.drum(root, at, r0, r1, 0.0, high, 0.45, TownStone.CREAMS, 0, 0.0, luck)
	root.add_child(Palette.cyl(over + 0.02, over + 0.02, 0.2, TownStone.COPE[2], at + Vector3(0, high + 0.05, 0), false, 20))
	TownStone.spire(root, at + Vector3(0, high + 0.15, 0), over + 0.18, roof, 14, TownStone.BLUES, 0.0, 0.28)
	root.add_child(Palette.cyl(0.03, 0.03, 0.9, Color("f0c24a"), at + Vector3(0, high + roof + 0.5, 0)))


static func _wing(root: Node3D, k: RoundTower, s: float) -> void:
	var wall := TownStone.Faces.new()
	var from := s * NEAR
	var till := s * FAR
	var inner := DEEP - THICK
	_box(wall, Vector3(from, FOOT, -DEEP), Vector3(till, HIGH, -inner))
	_box(wall, Vector3(till - s * THICK, FOOT, -inner), Vector3(till, HIGH, inner))
	if s > 0.0:
		_box(wall, Vector3(from, FOOT, inner), Vector3(till, HIGH, DEEP))
		_clad(root, Vector3(NEAR, FOOT, inner), Vector3(FAR, HIGH, DEEP), [1, 2, 3], 5)
	else:
		_box(wall, Vector3(-FAR, FOOT, inner), Vector3(-NEAR, 0.0, DEEP))
		_box(wall, Vector3(-FAR, 0.0, inner), Vector3(GATE_X - HOLE, HIGH, DEEP))
		_box(wall, Vector3(GATE_X + HOLE, 0.0, inner), Vector3(-NEAR, HIGH, DEEP))
		_box(wall, Vector3(GATE_X - HOLE, SPRING + HOLE, inner), Vector3(GATE_X + HOLE, HIGH, DEEP))
		for q in 16:
			var x := GATE_X + HOLE * ((q + 0.5) / 8.0 - 1.0)
			var y := SPRING + sqrt(HOLE * HOLE - pow(maxf(absf(x - GATE_X) - HOLE / 16.0, 0.0), 2.0))
			_box(wall, Vector3(x - HOLE / 16.0, y, inner), Vector3(x + HOLE / 16.0, SPRING + HOLE, DEEP))
		_clad(root, Vector3(-FAR, FOOT, inner), Vector3(-NEAR, 0.0, DEEP), [1, 2, 3], 5)
		_clad(root, Vector3(-FAR, 0.0, inner), Vector3(GATE_X - GATE, HIGH, DEEP), [1, 2, 3], 6)
		_clad(root, Vector3(GATE_X + GATE, 0.0, inner), Vector3(-NEAR, HIGH, DEEP), [1, 2, 3], 7)
		_clad(root, Vector3(GATE_X - GATE, SPRING + GATE + 0.3, inner), Vector3(GATE_X + GATE, HIGH, DEEP), [1, 2, 3], 8)
	_clad(root, Vector3(minf(from, till), FOOT, -DEEP), Vector3(maxf(from, till), HIGH, DEEP), [0, 1 if s < 0.0 else 3], 11 + int(s))
	k._show(root, wall, Motifs.material("plaster", TownStone.CREAMS[3], TownStone.CREAMS[3].darkened(0.08), 3))
	var flags := TownStone.Faces.new()
	_box(flags, Vector3(s * 5.4, -0.4, -inner - 0.05), Vector3(till - s * 0.5, FLOOR, inner + 0.05))
	k._show(root, flags, Motifs.material("tiles", Color("a99a86"), Color("7d705f"), 3))
	var roof := TownStone.Faces.new()                             # what the slates lie on, seen from below
	var eave := DEEP + 0.45
	var low := HIGH - 0.02
	var hip := s * (FAR - 2.6)
	var a := Vector3(s * 4.5, low, eave)
	var b := Vector3(s * (FAR + 0.45), low, eave)
	var c := Vector3(hip, RIDGE, 0)
	var d := Vector3(s * 5.5, RIDGE, 0)
	var back := Vector3(1, 1, -1)
	var slopes := [[a, b, c, d], [a * back, b * back, c, d], [b, b * back, c, c]]
	for p: Array in slopes:
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		n *= signf(n.y)
		for side: float in [1.0, -1.0]:
			roof.quad(p[0], p[1], p[2], p[3], n * side, Vector2(0, 0), Vector2(p[0].distance_to(p[1]), 0), Vector2(p[0].distance_to(p[1]), 5), Vector2(0, 5), Color.WHITE, true)
	k._show(root, roof, Motifs.material("planks", Color("7d5b41"), Color("553b2a"), 3))
	k._solid(root, [wall, flags, roof], 1)
	var slates := TownStone.Faces.new()
	var caps := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 21 + int(s)
	var lift := Vector3(0, 0.05, 0)
	for p: Array in slopes:
		TownHouse._lay(slates, p[0] + lift, p[1] + lift, p[3] + lift, p[2] + lift, TownStone.BLUES, rng, 0.36, 0.36)
	slates.put(root)
	TownHouse._caps(caps, d + lift, c + lift, TownStone.BLUES, rng, 0.17)
	for e: Vector3 in [b, b * back]:
		TownHouse._caps(caps, e + lift, c + lift, TownStone.BLUES, rng, 0.15)
	for z: float in [-1.0, 1.0]:                                  # a ledge under the eaves, a plinth at the foot
		for q in 9:
			var x := s * lerpf(NEAR + 0.6, FAR - 0.5, (q + 0.5) / 9.0)
			CottageKit._put(caps, Vector3(0.99, 0.22, 0.34), TownStone.COPE[q % 3], Vector3(x, HIGH - 0.15, z * DEEP))
			if s > 0.0 or z < 0.0 or absf(x - GATE_X) > GATE + 0.9:
				CottageKit._put(caps, Vector3(0.99, 0.30, 0.30), TownStone.COPE[(q + 1) % 3], Vector3(x, 0.05, z * DEEP))
	for q in 7:
		for y: float in [HIGH - 0.15, 0.03]:
			CottageKit._put(caps, Vector3(0.34, 0.24, 0.93), TownStone.COPE[q % 3], Vector3(till, y, lerpf(-DEEP + 0.4, DEEP - 0.4, (q + 0.5) / 7.0)))
	TownStone.skin(CottageKit._join(root, caps))
	var oak := []
	for q in 4:                                                   # open trusses over the room
		var x := s * lerpf(6.9, FAR - 2.6, q / 3.0)
		CottageKit._put(oak, Vector3(0.24, 0.28, inner * 2.0 + 0.1), RoundTower.OAK[0], Vector3(x, HIGH - 0.12, 0))
		CottageKit._beam(oak, Vector3(x, HIGH, 0), Vector3(x, RIDGE - 0.2, 0), 0.18, 0.18, RoundTower.OAK[1])
		for z: float in [-1.0, 1.0]:
			CottageKit._beam(oak, Vector3(x, HIGH, z * 3.2), Vector3(x, RIDGE - 0.35, 0), 0.18, 0.2, RoundTower.OAK[2])
			CottageKit._beam(oak, Vector3(x, HIGH + 0.6, 0), Vector3(x, HIGH + 2.0, z * 1.5), 0.12, 0.12, RoundTower.OAK[1])
			CottageKit._beam(oak, Vector3(x, HIGH - 1.3, z * inner), Vector3(x, HIGH - 0.2, z * (inner - 1.1)), 0.14, 0.16, RoundTower.OAK[0])
	TownStone.skin(CottageKit._join(root, oak))
	var panes := [[s * 7.4, -1.0], [s * 12.2, -1.0], [s * 12.2, 1.0]]
	if s > 0.0:
		panes.append_array([[9.7, -1.0], [9.7, 1.0], [7.4, 1.0]])
	for w: Array in panes:
		for out: float in [1.0, -1.0]:
			var z: float = w[1] * (DEEP + 0.05 if out > 0.0 else inner - 0.05)
			TownStone.window(root, Transform3D(Basis(Vector3.UP, 0.0 if w[1] * out > 0.0 else PI), Vector3(w[0], 3.75, z)), 0.95, 2.1)
	for out: float in [1.0, -1.0]:
		TownStone.window(root, Transform3D(Basis(Vector3.UP, s * out * PI / 2.0), Vector3(till + s * 0.05 if out > 0.0 else till - s * (THICK + 0.05), 3.75, -0.3)), 1.2, 2.3)
	for side: float in [-1.0, 1.0]:
		var bare := func(u0: float, u1: float, y0: float, y1: float) -> bool:
			var x0 := NEAR + u0
			var x1 := NEAR + u1
			if s < 0.0 and side > 0.0 and y0 < SPRING + GATE + 0.05 and x0 < -GATE_X + GATE + 0.1 and x1 > -GATE_X - GATE - 0.1:
				return true
			return y0 < 5.4 and y1 > 2.6 and panes.any(func(w: Array) -> bool: return w[1] == side and x0 < absf(w[0]) + 0.5 and x1 > absf(w[0]) - 0.5)
		TownStone.lining(root, FAR - THICK - NEAR, FLOOR, HIGH - 0.2, func(u: float, y: float) -> Vector3: return Vector3(s * (NEAR + u), y, side * inner), func(_u: float) -> Vector3: return Vector3(0, 0, -side), bare, TownStone.CREAMS, 30 + int(s * 2.0 + side))
	var pane := func(u0: float, u1: float, y0: float, y1: float) -> bool: return y0 < 5.6 and y1 > 2.5 and u0 < inner - 0.3 + 0.62 and u1 > inner - 0.3 - 0.62
	TownStone.lining(root, inner * 2.0, FLOOR, HIGH - 0.2, func(u: float, y: float) -> Vector3: return Vector3(till - s * THICK, y, u - inner), func(_u: float) -> Vector3: return Vector3(-s, 0, 0), pane, TownStone.CREAMS, 40 + int(s))
	var corner := Vector3(till, FOOT, DEEP)
	_turret(root, corner, 1.35, 1.2, 9.4 - FOOT, 1.35, 5.2, 90 + int(s))
	TownStone.window(root, Transform3D(Basis(), corner + Vector3(0, 7.8 - FOOT, 1.2)), 0.5, 1.1)
	TownStone.window(root, Transform3D(Basis(Vector3.UP, s * PI / 2.0), corner + Vector3(s * 1.2, 7.8 - FOOT, 0)), 0.5, 1.1)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	body.position = corner + Vector3(0, 8.0, 0)
	var shape := CollisionShape3D.new()
	var round_it := CylinderShape3D.new()
	round_it.radius = 1.3
	round_it.height = 16.0
	shape.shape = round_it
	body.add_child(shape)
	root.add_child(body)


## The way in: an arch, two leaves standing open, lamps, and a paved step along the front of both wings.
static func _porch(root: Node3D, k: RoundTower) -> void:
	var parts := []
	for q in 11:
		var a := PI * (q + 0.5) / 11.0
		CottageKit._put(parts, Vector3(PI * (GATE + 0.2) / 11.0 - 0.012, 0.42 + (0.12 if q == 5 else 0.0), 0.80), TownStone.COPE[q % 3], Vector3(GATE_X + cos(a) * (GATE + 0.21), SPRING + sin(a) * (GATE + 0.21), DEEP - THICK / 2.0), Basis(Vector3.BACK, a - PI / 2.0))
	for s: float in [-1.0, 1.0]:
		for q in 6:
			var wide := 0.50 if q % 2 == 0 else 0.34
			CottageKit._put(parts, Vector3(wide, SPRING / 6.0 - 0.012, 0.80), TownStone.COPE[q % 3], Vector3(GATE_X + s * (GATE + wide / 2.0), (q + 0.5) * SPRING / 6.0, DEEP - THICK / 2.0))
		for q in 5:
			var x := (q + 0.5) * GATE / 5.0
			var high := SPRING + sqrt(GATE * GATE - pow(x - GATE, 2.0)) - 0.06
			var at := Vector3(GATE_X + s * (GATE + 0.52 + x), high / 2.0 + 0.09, DEEP + 0.24)
			CottageKit._put(parts, Vector3(GATE / 5.0 - 0.008, high, 0.08), RoundTower.OAK[q % 3].lightened(0.12), at)
			for y: float in [0.5, 1.5, 2.4]:
				CottageKit._put(parts, Vector3(GATE / 5.0 + 0.01, 0.08, 0.02), RoundTower.IRON, Vector3(at.x, y, at.z + 0.05))
	TownStone.skin(CottageKit._join(root, parts))
	var step := TownStone.Faces.new()
	for s: float in [-1.0, 1.0]:
		_box(step, Vector3(s * 4.4, -0.5, DEEP - 0.05), Vector3(s * (FAR + 0.4), 0.035, DEEP + 1.9))
	_box(step, Vector3(GATE_X - GATE, -0.3, DEEP - THICK - 0.1), Vector3(GATE_X + GATE, FLOOR, DEEP + 0.02))
	k._show(root, step, Motifs.material("cobble", TownView.COBBLE, Color("b99a78"), 3))
	k._solid(root, [step], 1)


## The night sky laid into the boards of the upper room, in brass.
static func _chart(root: Node3D) -> void:
	var y: float = FLOORS[2] + 0.012
	var parts := []
	for r: float in [1.5, 2.2, 2.9]:
		for q in 48:
			CottageKit._put(parts, Vector3(TAU * r / 48.0 + 0.004, 0.012, 0.03), Color("c9a24a"), Vector3(sin(TAU * q / 48.0) * r, y, cos(TAU * q / 48.0) * r), Basis(Vector3.UP, TAU * q / 48.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := Vector3.INF
	for q in 42:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.0, 2.8)
		var at := Vector3(sin(a) * r, y, cos(a) * r)
		var big := rng.randf_range(0.05, 0.11)
		for turn in 2:
			CottageKit._put(parts, Vector3(big, 0.014, big), Color("ecd28a"), at, Basis(Vector3.UP, a + turn * PI / 4.0))
		if q % 4 != 0 and last.distance_to(at) < 1.4:
			var way := at - last
			CottageKit._put(parts, Vector3(0.012, 0.010, way.length()), Color("c9a24a"), (at + last) / 2.0, Basis(Vector3.UP, atan2(way.x, way.z)))
		last = at
	TownStone.skin(CottageKit._join(root, parts))


## Everything that stands and hangs in it, through `put` (type, where, turned, whether it's in somebody's way).
static func furnish(put: Callable) -> void:
	var k := keep()
	var hall := [["fireplace", GATE_X, -2.55, 0.0], ["armchair", -10.3, -0.9, 2.7], ["armchair", -7.5, -0.9, -2.7], ["rug", GATE_X, -0.9, 0.0],
		["table", -12.4, -0.95, PI / 2.0], ["table", -12.4, 0.55, PI / 2.0], ["stool", -11.6, -1.3, 0.0], ["stool", -11.6, -0.4, 0.0], ["stool", -11.6, 0.6, 0.0], ["stool", -13.2, -1.3, 0.0], ["stool", -13.2, -0.4, 0.0], ["stool", -13.2, 0.6, 0.0],
		["grandfather_clock", -6.7, -2.6, 0.0], ["plant", -7.3, 2.5, 0.0], ["plant", -10.7, 2.5, 0.0]]
	for x: float in [6.6, 13.2]:      # between them hang the boards of the KeepingRoom, across from them stands its case
		hall.append(["bookshelf", x, 2.65, PI])
	hall.append_array([["rug", 9.7, 0.0, 0.0], ["writing_desk", 11.4, 0.0, -PI / 2.0], ["stool", 10.7, 0.0, 0.0], ["armchair", 8.6, -0.9, 0.5], ["armchair", 8.6, 0.9, 2.6], ["globe", 12.1, 2.55, 0.0], ["floor_lamp", 9.3, 2.65, 0.0]])
	for one: Array in hall:
		put.call(one[0], AT + Vector3(one[1], FLOOR, one[2]), one[3], one[0] != "rug")
	put.call("tea_set", AT + Vector3(-12.4, FLOOR + 0.78, 0.5), 0.4, false)
	put.call("cake_stand", AT + Vector3(-12.4, FLOOR + 0.78, -0.9), 0.0, false)
	put.call("books", AT + Vector3(11.4, FLOOR + 0.82, 0.4), 1.4, false)
	for x: float in [-11.4, 9.7]:
		put.call("chandelier", AT + Vector3(x, HIGH - 0.26, 0), 0.0, false)
	for x: float in [-10.6, -6.4]:
		put.call("guild_banner", AT + Vector3(x, 3.0, -DEEP + THICK + 0.07), 0.0, false)
	for x: float in [GATE_X - 1.9, GATE_X + 1.9]:
		put.call("wall_lamp", AT + Vector3(x, 3.85, DEEP + 0.12), 0.0, false)
	var rooms := [["star_fountain", 0.0, 0.0, 0], ["bench", 0.0, 4.2, 0], ["plant", 24.0, 4.2, 0], ["plant", 336.0, 4.2, 0], ["grandfather_clock", 48.0, 4.25, 0], ["plant", 292.0, 4.25, 0],
		["cauldron_deco", 0.0, 0.0, 1], ["potion_shelf", 205.0, 4.2, 1], ["bookshelf", 228.0, 4.2, 1], ["writing_desk", 100.0, 2.5, 1], ["stool", 100.0, 1.8, 1], ["armchair", 30.0, 2.3, 1], ["barrel", 150.0, 2.6, 1],
		["bookshelf", 73.0, 4.2, 2], ["bookshelf", 92.0, 4.2, 2], ["orrery", 0.0, 0.0, 2], ["sofa", 150.0, 2.4, 2], ["writing_desk", 330.0, 2.5, 2], ["stool", 330.0, 1.8, 2]]
	for one: Array in rooms:
		put.call(one[0], AT + k.spot(one[1], one[2], FLOORS[one[3]]), k.facing(one[1]), true)
	for y: float in [7.15, 14.55, 21.95]:
		put.call("pendant", AT + k.spot(135.0, 1.6, y), 0.0, false)
	for a: float in [120.0, 180.0, 240.0]:
		put.call("bench", AT + k.spot(a, 5.0, FLOORS[3]), k.turn(a), true)
	put.call("plant", AT + k.spot(150.0, 5.4, FLOORS[3]), 0.0, true)
	put.call("plant", AT + k.spot(210.0, 5.4, FLOORS[3]), 0.0, true)
	put.call("bubble_lamp", AT + k.spot(90.0, 5.3, FLOORS[3]), 0.0, false)
