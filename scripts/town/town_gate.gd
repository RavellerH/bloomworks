class_name TownGate
extends RefCounted
## The two round towers at the south gate. One can go in: a room at the foot, a stair that winds up along the wall,
## a room over it, and the lookout under the roof, from where a walk leads over the gate to the other tower.
## Angles are in degrees from the door, which is on the town's side; the eastern tower is the western one's mirror.

const THICK := 0.65
const ROOM := 3.35
const HEAD := 4.45
const WELL := 2.2                  # inside of it the floors are whole
const FLOORS := [0.04, 4.6, 9.2]
const FLIGHTS := [[35.0, 205.0], [220.0, 390.0]]
const HOLES := [[95.0, 205.0], [280.0, 390.0]]
const DOOR := 0.68
const DOOR_HIGH := 2.3
const WALK := 246.0                # towards the other tower
const PIER := 7.5
const LIP := 10.1
const TOP := 12.1
const SPRING := 10.75
const ARCH := 1.08
const OAK := [Color("6b4a36"), Color("74523c"), Color("624331")]
const IRON := Color("3a3740")
const PLASTER := Color("d8c8ac")
const WINDOWS := [[180.0, 2.0, 0.62, 1.1], [180.0, 6.6, 0.86, 1.2], [132.0, 6.6, 0.56, 1.1], [228.0, 6.9, 0.56, 1.1], [0.0, 6.5, 0.62, 1.1], [312.0, 2.2, 0.5, 0.9]]
## What stands in there: [what, at which angle, how far out, how high, turned].
const THINGS := {
	"gate_e": [["bed", 288.0, 2.32, 0.04, 90.0], ["writing_desk", 180.0, 2.72, 0.04, 0.0], ["stool", 180.0, 2.0, 0.04, 0.0], ["books", 184.0, 2.72, 0.84, 0.3], ["mailbox", 238.0, 2.95, 0.04, 0.0],
		["bookshelf", 62.0, 3.0, 4.6, 0.0], ["armchair", 40.0, 1.5, 4.6, 30.0], ["globe", 86.0, 2.85, 4.6, 0.0], ["rug", 0.0, 0.0, 4.6, 0.0], ["pendant", 0.0, 0.0, 4.35, 0.0, "up"], ["pendant", 0.0, 0.0, 8.95, 0.0, "up"],
		["bench", 170.0, 2.7, 9.2, 180.0], ["barrel", 62.0, 3.5, 9.2, 0.0], ["bubble_lamp", 62.0, 3.5, 9.97, 0.0]],
	"gate_w": [["table", 285.0, 2.1, 0.04, 90.0], ["stool", 285.0, 1.25, 0.04, 0.0], ["tea_set", 285.0, 2.1, 0.82, 0.0], ["barrel", 180.0, 2.9, 0.04, 0.0], ["barrel", 194.0, 2.9, 0.04, 0.4], ["crate", 164.0, 2.85, 0.04, 0.2], ["sack", 172.0, 2.2, 0.04, 0.0], ["grandfather_clock", 238.0, 2.95, 0.04, 0.0],
		["potion_shelf", 62.0, 3.0, 4.6, 0.0], ["sofa", 20.0, 1.6, 4.6, 0.0], ["coffee_table", 200.0, 0.3, 4.6, 20.0], ["plant", 86.0, 2.9, 4.6, 0.0], ["rug", 0.0, 0.0, 4.6, 0.0], ["pendant", 0.0, 0.0, 4.35, 0.0, "up"], ["pendant", 0.0, 0.0, 8.95, 0.0, "up"],
		["bench", 170.0, 2.7, 9.2, 180.0], ["orrery", 62.0, 3.1, 9.2, 0.0]],
}


static func hand(id: String) -> float:
	return -1.0 if id == "gate_e" else 1.0


static func turn(id: String, a: float) -> float:
	return PI + hand(id) * deg_to_rad(a)


## A point in a tower, from the middle of its floor.
static func spot(id: String, a: float, r: float, y: float) -> Vector3:
	var t := turn(id, a)
	return Vector3(sin(t) * r, y, cos(t) * r)


## How something against the wall there is turned, to look into the room.
static func facing(id: String, a: float) -> float:
	return turn(id, a) + PI


static func _outer(y: float) -> float:
	return lerpf(4.06, 3.92, clampf(y / 8.3, 0.0, 1.0))


## A bent block between two angles, two radii and two heights; `r2` is how far out it stands at the top.
static func _block(f: TownStone.Faces, id: String, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, dye := Color.WHITE, r2 := -1.0, step := 6.0) -> void:
	var far := r1 if r2 < 0.0 else r2
	var many := maxi(1, ceili((a1 - a0) / step))
	for k in many:
		var one := lerpf(a0, a1, k / float(many))
		var two := lerpf(a0, a1, (k + 1) / float(many))
		var n0 := spot(id, one, 1.0, 0.0)
		var n1 := spot(id, two, 1.0, 0.0)
		var mid := (n0 + n1).normalized()
		var u0 := deg_to_rad(one) * r1
		var u1 := deg_to_rad(two) * r1
		for side: Array in [[r1, far, 1.0], [r0, r0, -1.0]]:
			if side[0] <= 0.0:
				continue
			f.quad(n0 * side[0] + Vector3(0, y0, 0), n1 * side[0] + Vector3(0, y0, 0), n1 * side[1] + Vector3(0, y1, 0), n0 * side[1] + Vector3(0, y1, 0), mid * side[2], Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1), dye, true)
			var last := f.n.size()                                   # round, not in flats
			f.n[last - 4] = n0 * side[2]
			f.n[last - 3] = n1 * side[2]
			f.n[last - 2] = n1 * side[2]
			f.n[last - 1] = n0 * side[2]
		for end: Array in [[y1, far, Vector3.UP], [y0, r1, Vector3.DOWN]]:
			var up := Vector3(0, end[0], 0)
			var p := [n0 * end[1] + up, n1 * end[1] + up, n1 * r0 + up, n0 * r0 + up]
			f.quad(p[0], p[1], p[2], p[3], end[2], Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z), Vector2(p[3].x, p[3].z), dye, true)
	if a1 - a0 < 359.0:
		for end: Array in [[a0, -1.0], [a1, 1.0]]:
			var n := spot(id, end[0], 1.0, 0.0)
			var side := (spot(id, end[0] + end[1], 1.0, 0.0) - n).normalized()
			f.quad(n * r0 + Vector3(0, y0, 0), n * r1 + Vector3(0, y0, 0), n * far + Vector3(0, y1, 0), n * r0 + Vector3(0, y1, 0), side, Vector2(r0, y0), Vector2(r1, y0), Vector2(far, y1), Vector2(r0, y1), dye, true)


## A block with a round-headed opening under it: from the arch up to `top`.
static func _over(f: TownStone.Faces, id: String, mid: float, half: float, r0: float, r1: float, spring: float, top: float) -> void:
	var wide := rad_to_deg(half / ((r0 + r1) / 2.0))
	for k in 12:
		var x := (k + 0.5) / 6.0 - 1.0
		_block(f, id, mid + (k / 6.0 - 1.0) * wide, mid + ((k + 1) / 6.0 - 1.0) * wide, r0, r1, spring + sqrt(1.0 - x * x) * half, top)


static func _show(root: Node3D, f: TownStone.Faces, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = f.mesh()
	mi.material_override = mat
	root.add_child(mi)


## How high the stair is there, or -1.
static func _climb(flight: int, a: float) -> float:
	var one: Array = FLIGHTS[flight]
	var from: float = FLOORS[flight]
	return lerpf(from, FLOORS[flight + 1], clampf((a - one[0]) / (one[1] - one[0]), 0.0, 1.0))


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.set_meta("piece", true)
	var wall := TownStone.Faces.new()
	var gap := rad_to_deg(DOOR / 3.7)
	_block(wall, id, gap, 360.0 - gap, ROOM, _outer(0.0), -1.5, DOOR_HIGH, Color.WHITE, _outer(DOOR_HIGH))
	_over(wall, id, 0.0, DOOR, ROOM, _outer(2.6), DOOR_HIGH, 3.2)
	_block(wall, id, gap, 360.0 - gap, ROOM, _outer(DOOR_HIGH), DOOR_HIGH, 3.2, Color.WHITE, _outer(3.2))
	_block(wall, id, 0.0, 360.0, ROOM, _outer(3.2), 3.2, 8.3, Color.WHITE, _outer(8.3))
	_block(wall, id, 0.0, 360.0, ROOM, _outer(8.3), 8.3, 8.95, Color.WHITE, HEAD)
	_block(wall, id, 0.0, 360.0, ROOM, HEAD, 8.95, 9.2)
	var near := 22.5 - PIER
	_block(wall, id, WALK + near, WALK + 360.0 - near, HEAD - 0.5, HEAD, 9.2, LIP)
	for k in 8:
		var mid := WALK + 45.0 * k
		_block(wall, id, mid + near, mid + 45.0 - near, HEAD - 0.5, HEAD, LIP, TOP)
		_over(wall, id, mid, deg_to_rad(near) * (HEAD - 0.25), HEAD - 0.5, HEAD, SPRING, TOP)
	_show(root, wall, Motifs.material("plaster", PLASTER, PLASTER.darkened(0.08), 3))
	var flags := TownStone.Faces.new()
	_block(flags, id, 0.0, 360.0, 0.0, ROOM + 0.05, -0.3, 0.04)
	_block(flags, id, -gap, gap, ROOM, 4.35, -0.3, 0.04)
	_show(root, flags, Motifs.material("tiles", Color("a99a86"), Color("7d705f"), 3))
	var boards := TownStone.Faces.new()
	for k in 2:
		var y: float = FLOORS[k + 1]
		_block(boards, id, 0.0, 360.0, 0.0, WELL, y - 0.25, y)
		_block(boards, id, HOLES[k][1], HOLES[k][0] + 360.0, WELL, ROOM + 0.02, y - 0.25, y)
	_block(boards, id, 0.0, 360.0, ROOM, HEAD - 0.5, 9.1, 9.202)
	_block(boards, id, WALK - near, WALK + near, HEAD - 0.5, HEAD, 9.1, 9.202)
	_show(root, boards, Motifs.material("planks", Color("8f6a4a"), Color("5f432f"), 3))
	var ramps := TownStone.Faces.new()
	_ramps(ramps, id)
	_block(ramps, id, 0.0, 360.0, 0.0, HEAD, TOP, TOP + 0.2)
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	for f: TownStone.Faces in [wall, flags, boards, ramps]:
		var shape := CollisionShape3D.new()
		shape.shape = f.mesh().create_trimesh_shape()
		(shape.shape as ConcavePolygonShape3D).backface_collision = true
		body.add_child(shape)
	root.add_child(body)
	var hold := StaticBody3D.new()                                # the camera doesn't slip out between the piers
	hold.collision_layer = Solid.BIG
	hold.collision_mask = 0
	hold.set_meta("piece_key", "town")
	var fence := TownStone.Faces.new()
	_block(fence, id, WALK + near, WALK + 360.0 - near, HEAD - 0.62, HEAD, 9.2, TOP)
	var round_it := CollisionShape3D.new()
	round_it.shape = fence.mesh().create_trimesh_shape()
	(round_it.shape as ConcavePolygonShape3D).backface_collision = true
	hold.add_child(round_it)
	root.add_child(hold)
	_stones(root, id)
	for k in 2:
		TownStone.round_lining(root, ROOM, FLOORS[k], FLOORS[k + 1] - 0.3, func(a: float, r: float, y: float) -> Vector3: return spot(id, a, r, y), [[0.0, DOOR, 0.0, DOOR_HIGH]], WINDOWS, TownStone.SANDS, 71 + k + (4 if id == "gate_e" else 0))
	_stairs(root, id)
	_timber(root, id)
	_roof(root, id)
	return root


## What one walks on, and the rails one can't walk through.
static func _ramps(f: TownStone.Faces, id: String) -> void:
	for k in 2:
		var from: float = FLIGHTS[k][0]
		var till: float = FLIGHTS[k][1]
		for q in 34:
			var a0 := lerpf(from - 5.0, till, q / 34.0)
			var a1 := lerpf(from - 5.0, till, (q + 1) / 34.0)
			var h0 := minf(_climb(k, a0) + (0.1 if q > 0 else 0.0), FLOORS[k + 1])
			var h1 := minf(_climb(k, a1) + 0.1, FLOORS[k + 1])
			f.quad(spot(id, a0, WELL - 0.05, h0), spot(id, a1, WELL - 0.05, h1), spot(id, a1, ROOM + 0.02, h1), spot(id, a0, ROOM + 0.02, h0), Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Color.WHITE)
			if a0 > from + 8.0:
				f.quad(spot(id, a0, WELL, h0 - 0.3), spot(id, a1, WELL, h1 - 0.3), spot(id, a1, WELL, h1 + 1.0), spot(id, a0, WELL, h0 + 1.0), spot(id, a0, 1.0, 0.0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Color.WHITE)
		var y: float = FLOORS[k + 1]
		for q in 12:
			var a0 := lerpf(HOLES[k][0], HOLES[k][1] - 2.0, q / 12.0)
			var a1 := lerpf(HOLES[k][0], HOLES[k][1] - 2.0, (q + 1) / 12.0)
			f.quad(spot(id, a0, WELL, y), spot(id, a1, WELL, y), spot(id, a1, WELL, y + 1.0), spot(id, a0, WELL, y + 1.0), spot(id, a0, 1.0, 0.0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Color.WHITE)
		var end: float = HOLES[k][0]
		f.quad(spot(id, end, WELL, y), spot(id, end, ROOM + 0.6, y), spot(id, end, ROOM + 0.6, y + 1.0), spot(id, end, WELL, y + 1.0), spot(id, end + 90.0, 1.0, 0.0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Color.WHITE)


static func _stones(root: Node3D, id: String) -> void:
	var here := func(a0: float, a1: float) -> float:             # how far the nearer edge of a stone is from the door, in degrees
		var mid := rad_to_deg(wrapf((a0 + a1) / 2.0 - PI, -PI, PI))
		return absf(mid) - rad_to_deg(a1 - a0) / 2.0
	var door := func(a0: float, a1: float, y0: float, y1: float) -> bool:
		return y0 < DOOR_HIGH + DOOR + 0.05 and y1 > 0.0 and here.call(a0, a1) < rad_to_deg((DOOR + 0.02) / 4.0)
	TownStone.drum(root, Vector3.ZERO, _outer(0.0) + 0.01, _outer(8.3) + 0.01, -0.5, 8.3, 0.46, TownStone.SANDS, 0, 0.0, 17 if id == "gate_w" else 23, door)
	var trim := TownStone.Faces.new()
	for ring: Array in [[4.42, 4.60, 0.11], [8.86, 9.12, 0.07]]:
		for k in 30:
			var r: float = (_outer(4.5) if ring[0] < 8.0 else HEAD) + ring[2]
			_block(trim, id, k * 12.0 + 0.15, k * 12.0 + 11.85, r - 0.2, r, ring[0], ring[1], Palette._tone(TownStone.COPE[k % 3], 3))
	for k in 32:                                                  # a sill all round the lookout, and the ring the roof sits on
		var a := WALK + k * 11.25 + 5.625
		var off := absf(wrapf(a - WALK, -180.0, 180.0))
		if off > 22.5 - PIER:
			_block(trim, id, a - 5.55, a + 5.55, HEAD - 0.58, HEAD + 0.10, LIP, LIP + 0.10, Palette._tone(TownStone.COPE[k % 3], 3))
		_block(trim, id, a - 5.55, a + 5.55, HEAD - 0.55, HEAD + 0.14, TOP, TOP + 0.22, Palette._tone(TownStone.COPE[(k + 1) % 3], 3))
	var parts := []
	for k in 30:                                                  # corbels that carry the head
		var a := k * 12.0 + 6.0
		for q in 2:
			CottageKit._put(parts, Vector3(0.24, 0.26, 0.30 + q * 0.24), TownStone.COPE[(k + q) % 3], spot(id, a, 3.98 + q * 0.12, 8.36 + q * 0.27), Basis(Vector3.UP, turn(id, a)))
	var piers := func(a0: float, a1: float, _y0: float, _y1: float) -> bool:
		var mid := (a0 + a1) / 2.0
		for k in 8:
			if absf(wrapf(mid - turn(id, WALK + 45.0 * k), -PI, PI)) - (a1 - a0) / 2.0 < deg_to_rad(22.5 - PIER - 0.8):
				return true
		return false
	var walk := func(a0: float, a1: float, _y0: float, _y1: float) -> bool:
		return absf(wrapf((a0 + a1) / 2.0 - turn(id, WALK), -PI, PI)) - (a1 - a0) / 2.0 < deg_to_rad(22.5 - PIER)
	TownStone.drum(root, Vector3.ZERO, HEAD + 0.01, HEAD + 0.01, 9.14, LIP, 0.45, TownStone.SANDS, 0, 0.1, 31, walk)
	for k in 8:                                                   # piers of three stones a course, and the arch between
		var mid := WALK + 45.0 * k
		for row in 2:
			_block(trim, id, mid + 22.5 - PIER - 0.4, mid + 22.5 + PIER + 0.4, HEAD - 0.53, HEAD + 0.05, LIP + 0.10 + row * 0.30, LIP + 0.385 + row * 0.30, Palette._tone(TownStone.SANDS[(k + row * 2) % 6], 3))
		_ring(parts, id, mid, HEAD + 0.02, ARCH + 0.05, SPRING, 9, 0.24)
	_ring(parts, id, 0.0, 4.03, DOOR + 0.02, DOOR_HIGH, 9, 0.30)
	for s: float in [-1.0, 1.0]:                                  # the door's posts
		for k in 6:
			var wide := 0.42 if k % 2 == 0 else 0.28
			CottageKit._put(parts, Vector3(wide, DOOR_HIGH / 6.0 - 0.012, 0.34), TownStone.COPE[k % 3], spot(id, rad_to_deg(s * (DOOR + wide / 2.0) / 4.0), 4.02, (k + 0.5) * DOOR_HIGH / 6.0), Basis(Vector3.UP, turn(id, rad_to_deg(s * (DOOR + wide / 2.0) / 4.0))))
	trim.put(root)
	TownStone.skin(CottageKit._join(root, parts))
	for one: Array in WINDOWS:
		for s: float in [1.0, -1.0]:                              # the same window from the street and from the room
			var r: float = _outer(one[1]) + 0.06 if s > 0.0 else ROOM - 0.05
			TownStone.window(root, Transform3D(Basis(Vector3.UP, turn(id, one[0]) + (0.0 if s > 0.0 else PI)), spot(id, one[0], r, one[1])), one[2], one[3])
	_shutters(root, id)


## Arch stones round an opening's head.
static func _ring(parts: Array, id: String, mid: float, r: float, half: float, spring: float, many: int, tall: float) -> void:
	for k in many:
		var a := PI * (k + 0.5) / many
		var x := cos(a) * (half + tall / 2.0)
		var on := mid + rad_to_deg(x / r) * hand(id)
		CottageKit._put(parts, Vector3(PI * (half + tall * 0.5) / many - 0.012, tall + (0.08 if k == many / 2 else 0.0), 0.34), TownStone.COPE[k % 3], spot(id, on, r, spring + sin(a) * (half + tall / 2.0)), Basis(Vector3.UP, turn(id, on)) * Basis(Vector3.BACK, a - PI / 2.0))


## The large window to the road has shutters, and a box of flowers.
static func _shutters(root: Node3D, id: String) -> void:
	var on := Node3D.new()
	on.position = spot(id, 180.0, _outer(6.6) + 0.10, 6.6)
	on.rotation.y = turn(id, 180.0)
	root.add_child(on)
	var parts := []
	for s: float in [-1.0, 1.0]:
		var back := Basis(Vector3.UP, s * 0.24)
		for k in 4:
			CottageKit._put(parts, Vector3(0.115, 1.28, 0.035), Color("5e7f8c").darkened(0.04 * (k % 2)), Vector3(s * (0.70 + k * 0.12), 0.03, 0.03 - k * 0.028), back)
		for y: float in [-0.42, 0.48]:
			CottageKit._put(parts, Vector3(0.48, 0.07, 0.03), Color("4d6a76"), Vector3(s * 0.88, y, 0.015), back)
	CottageKit._put(parts, Vector3(1.12, 0.22, 0.26), OAK[1], Vector3(0, -0.80, 0.16))
	CottageKit._put(parts, Vector3(1.18, 0.05, 0.30), OAK[0], Vector3(0, -0.70, 0.16))
	TownStone.skin(CottageKit._join(on, parts))
	CottageKit._blooms(on, 0.52, -0.68, 0.16, 1.0, CottageKit._luck(id))


static func _stairs(root: Node3D, id: String) -> void:
	var steps := TownStone.Faces.new()
	var iron := []
	for k in 2:
		var from: float = FLIGHTS[k][0]
		var each: float = (FLIGHTS[k][1] - from) / 24.0
		var rise: float = (FLOORS[k + 1] - FLOORS[k]) / 24.0
		var last := Vector3.INF
		for q in 24:
			var y: float = FLOORS[k] + (q + 1) * rise
			var a := from + q * each
			_block(steps, id, a - 0.6, a + each, WELL - 0.03, ROOM + 0.02, maxf(y - 0.25, FLOORS[k] - 0.02), y - 0.05, Palette._tone(TownStone.SANDS[(q * 5) % 6].darkened(0.06), 3), -1.0, 8.0)
			_block(steps, id, a - 1.2, a + each, WELL - 0.06, ROOM + 0.02, y - 0.05, y, Palette._tone(TownStone.COPE[q % 3], 3), -1.0, 8.0)
			if q > 0:
				var foot := spot(id, a + each / 2.0, WELL + 0.05, y)
				CottageKit._put(iron, Vector3(0.028, 0.95, 0.028), IRON, foot + Vector3(0, 0.475, 0))
				if last != Vector3.INF:
					CottageKit._beam(iron, last, foot + Vector3(0, 0.95, 0), 0.06, 0.05, OAK[0])
				last = foot + Vector3(0, 0.95, 0)
		var top: float = FLOORS[k + 1]
		last = spot(id, HOLES[k][0], ROOM + (0.55 if k == 1 else -0.03), top + 0.95)
		var posts := [last]
		posts.append(spot(id, HOLES[k][0], (WELL + ROOM) / 2.0, top + 0.95))
		for q in 14:
			posts.append(spot(id, lerpf(HOLES[k][0], HOLES[k][1] - 3.0, q / 13.0), WELL - 0.03, top + 0.95))
		for q in range(1, posts.size()):
			CottageKit._beam(iron, posts[q - 1], posts[q], 0.06, 0.05, OAK[0])
			CottageKit._put(iron, Vector3(0.028, 0.95, 0.028), IRON, posts[q] - Vector3(0, 0.475, 0))
			var mid: Vector3 = (posts[q - 1] + posts[q]) / 2.0
			CottageKit._put(iron, Vector3(0.028, 0.95, 0.028), IRON, mid - Vector3(0, 0.475, 0))
	steps.put(root)
	TownStone.skin(CottageKit._join(root, iron))


static func _timber(root: Node3D, id: String) -> void:
	var oak := []
	for y: float in [4.35, 8.95]:                                 # beams under the floors
		for x: float in [-1.4, -0.5, 0.5, 1.4]:
			CottageKit._put(oak, Vector3(0.18, 0.20, 2.0 * sqrt(WELL * WELL - x * x) - 0.1), OAK[0], Vector3(x, y - 0.09, 0))
	for k in 8:                                                   # and under the roof
		var a := WALK + 22.5 + 45.0 * k
		CottageKit._beam(oak, spot(id, a, 4.3, TOP + 0.08), Vector3(0, TOP + 0.08, 0), 0.16, 0.16, OAK[k % 3])
	CottageKit._put(oak, Vector3(0.5, 0.34, 0.5), OAK[1], Vector3(0, TOP + 0.02, 0))
	for k in 6:                                                   # the door stands open against the wall
		var x := (k + 0.5) * DOOR / 3.0
		var high := DOOR_HIGH + sqrt(maxf(1.0 - pow(x / DOOR - 1.0, 2.0), 0.0)) * DOOR
		var a := rad_to_deg((DOOR + 0.46 + x) / 4.0)
		CottageKit._put(oak, Vector3(DOOR / 3.0 - 0.008, high - 0.05, 0.07), OAK[k % 3].lightened(0.12), spot(id, a, 4.30, high / 2.0 + 0.045), Basis(Vector3.UP, turn(id, a)))
		for y: float in [0.45, 1.35, 2.2]:
			CottageKit._put(oak, Vector3(DOOR / 3.0 + 0.01, 0.07, 0.02), IRON, spot(id, a, 4.345, y), Basis(Vector3.UP, turn(id, a)))
	TownStone.skin(CottageKit._join(root, oak))


static func _roof(root: Node3D, id: String) -> void:
	var on := Vector3(0, TOP + 0.2, 0)
	TownStone.spire(root, on, HEAD + 0.62, 6.9, 20, TownStone.BLUES, 0.0, 0.34)
	root.add_child(Palette.cyl(0.035, 0.05, 2.0, Color("4a4258"), on + Vector3(0, 7.5, 0)))
	TownStone.put(root, TownStone.turned([[0.0, 0.0], [0.06, 0.02], [0.09, 0.08], [0.05, 0.16], [0.0, 0.28]], Color("c9a24a"), 12), Transform3D(Basis(), on + Vector3(0, 8.46, 0)))
	var flag := TownWalls.cloth(true)
	flag.position = on + Vector3(0.05, 8.42, 0)
	flag.scale = Vector3.ONE * 1.25
	root.add_child(flag)


## Lamps, furniture and pots, through `put` (type, where, turned, whether it's in somebody's way).
static func furnish(id: String, put: Callable) -> void:
	var from: Vector3 = Town.center(id)
	for one: Array in THINGS[id]:
		put.call(one[0], from + spot(id, one[1], one[2], one[3]), facing(id, one[1]) + (deg_to_rad(one[4]) if absf(one[4]) > 3.0 else one[4]), one.size() < 6)
	put.call("wall_lamp", from + spot(id, -17.0, 4.14, 2.1), turn(id, -17.0), false)
	put.call("vase", from + spot(id, -24.0, 4.55, 0.0), 0.0, true)
	put.call("plant", from + spot(id, -31.0, 4.55, 0.0), 0.0, true)
	put.call("plant", from + spot(id, 40.0, 4.6, 0.0), 0.0, true)
