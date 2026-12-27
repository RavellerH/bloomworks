class_name RoundTower
extends RefCounted
## A round stone tower one can go up in: a wall with round-headed openings, floors with a well in the middle, a stair
## that winds up along the wall, and a lookout between piers under a slate spire. Fill in the sizes, then `build`.
## Angles are in degrees from `front`, the way its door looks; with `hand` -1 it is its own mirror.

const OAK := [Color("6b4a36"), Color("74523c"), Color("624331")]
const IRON := Color("3a3740")

var front := PI
var hand := 1.0
var outline := []                  # [how high, how far out], from the foot up
var room := 3.35
var well := 2.2                    # inside of it the floors are whole
var floors := [0.04]
var flights := []                  # [from, to] for each floor but the last
var clear := 2.3                   # how much room there is over the stair before the floor above begins
var doors := []                    # [angle, half as wide, how high its foot is, where its arch begins]
var windows := []                  # [angle, how high, wide, tall]; one can look at them from both sides
var blind := []                    # the same, only from outside
var row := 0.46
var dyes: Array = TownStone.SANDS
var bands := []                    # other colours for a length of the outline, by its number
var roofed := true                 # whether its top is closed, with a roof to carry
var plaster := Color("d8c8ac")
var luck := 17
var base := -1.5
var foot := -0.5                   # where its stones begin
var look := {}                     # the lookout: y, lip, top, spring, many, pier (degrees), walk (which way out, or none)
var rings := []                    # [from, to, how proud]: ledges all the way round
var corbels := 30
var spire := []                    # [how far over the wall, how high, sides, how high each slate is]
var drop := 0.0                    # how far under the top the spire's foot is


func turn(a: float) -> float:
	return front + hand * deg_to_rad(a)


func spot(a: float, r: float, y: float) -> Vector3:
	var t := turn(a)
	return Vector3(sin(t) * r, y, cos(t) * r)


## How something against the wall there is turned, to look into the room.
func facing(a: float) -> float:
	return turn(a) + PI


func outer(y: float) -> float:
	for i in range(1, outline.size()):
		if y <= outline[i][0]:
			return lerpf(outline[i - 1][1], outline[i][1], clampf((y - outline[i - 1][0]) / (outline[i][0] - outline[i - 1][0]), 0.0, 1.0))
	return outline[-1][1]


func hole(k: int) -> float:
	var from: float = flights[k][0]
	var till: float = flights[k][1]
	var rise: float = floors[k + 1] - floors[k]
	return lerpf(from, till, clampf((rise - 0.25 - clear) / rise, 0.1, 0.9))


## A bent block between two angles, two radii and two heights; `r2` is how far out it stands at the top.
func block(f: TownStone.Faces, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, dye := Color.WHITE, r2 := -1.0, step := 6.0) -> void:
	var far := r1 if r2 < 0.0 else r2
	var many := maxi(1, ceili((a1 - a0) / step))
	for k in many:
		var one := lerpf(a0, a1, k / float(many))
		var two := lerpf(a0, a1, (k + 1) / float(many))
		var n0 := spot(one, 1.0, 0.0)
		var n1 := spot(two, 1.0, 0.0)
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
			var n := spot(end[0], 1.0, 0.0)
			var side := (spot(end[0] + end[1], 1.0, 0.0) - n).normalized()
			f.quad(n * r0 + Vector3(0, y0, 0), n * r1 + Vector3(0, y0, 0), n * far + Vector3(0, y1, 0), n * r0 + Vector3(0, y1, 0), side, Vector2(r0, y0), Vector2(r1, y0), Vector2(far, y1), Vector2(r0, y1), dye, true)


## What is left of the wall over a round-headed opening, between two heights.
func over(f: TownStone.Faces, mid: float, half: float, r0: float, r1: float, spring: float, low: float, top: float) -> void:
	var wide := rad_to_deg(half / ((r0 + r1) / 2.0))
	for k in 12:
		var x := (k + 0.5) / 6.0 - 1.0
		var y := maxf(spring + sqrt(1.0 - x * x) * half, low)
		if y < top - 0.01:
			block(f, mid + (k / 6.0 - 1.0) * wide, mid + ((k + 1) / 6.0 - 1.0) * wide, r0, r1, y, top)


## The wall between two heights, with its doors left out.
func _wall(f: TownStone.Faces, from: float, till: float) -> void:
	var cuts := [from, till]
	for d: Array in doors:
		cuts.append_array([d[2], d[3], d[3] + d[1] + 0.25])
	for p: Array in outline:
		cuts.append(p[0])
	cuts = cuts.filter(func(y: float) -> bool: return y >= from and y <= till)
	cuts.sort()
	for i in cuts.size() - 1:
		var y0: float = cuts[i]
		var y1: float = cuts[i + 1]
		if y1 - y0 < 0.01:
			continue
		var gaps := []
		for d: Array in doors:
			if d[2] <= y0 + 0.01 and y1 <= d[3] + d[1] + 0.26:
				var half := rad_to_deg(d[1] / ((room + outer(y0)) / 2.0))
				gaps.append([fposmod(d[0], 360.0), half])
				if y0 >= d[3] - 0.01:
					over(f, d[0], d[1], room, outer(y0), d[3], y0, y1)
		gaps.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		if gaps.is_empty():
			block(f, 0.0, 360.0, room, outer(y0), y0, y1, Color.WHITE, outer(y1))
		for g in gaps.size():
			var next: Array = gaps[(g + 1) % gaps.size()]
			var end: float = next[0] + (360.0 if g == gaps.size() - 1 else 0.0)
			block(f, gaps[g][0] + gaps[g][1], end - next[1], room, outer(y0), y0, y1, Color.WHITE, outer(y1))


func _show(root: Node3D, f: TownStone.Faces, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = f.mesh()
	mi.material_override = mat
	root.add_child(mi)


func _climb(k: int, a: float) -> float:
	return lerpf(floors[k], floors[k + 1], clampf((a - flights[k][0]) / (flights[k][1] - flights[k][0]), 0.0, 1.0))


func build() -> Node3D:
	var root := Node3D.new()
	root.set_meta("piece", true)
	var wall := TownStone.Faces.new()
	var head: float = outline[-1][1]
	_wall(wall, base, outline[-1][0])
	if not look.is_empty():
		_lookout(wall, head)
	_show(root, wall, Motifs.material("plaster", plaster, plaster.darkened(0.08), 3))
	var flags := TownStone.Faces.new()
	block(flags, 0.0, 360.0, 0.0, room + 0.05, floors[0] - 0.34, floors[0])
	for d: Array in doors:
		if d[2] <= floors[0]:
			var half := rad_to_deg(d[1] / room)
			block(flags, d[0] - half, d[0] + half, room, outer(0.0) + 0.3, floors[0] - 0.34, floors[0])
	_show(root, flags, Motifs.material("tiles", Color("a99a86"), Color("7d705f"), 3))
	var boards := TownStone.Faces.new()
	for k in flights.size():
		var y: float = floors[k + 1]
		block(boards, 0.0, 360.0, 0.0, well, y - 0.25, y)
		block(boards, flights[k][1], hole(k) + 360.0, well, room + 0.02, y - 0.25, y)
	if not look.is_empty():
		block(boards, 0.0, 360.0, room, head - 0.5, look.y - 0.1, look.y + 0.002)
		if look.has("walk"):
			var near: float = 180.0 / look.many - look.pier
			block(boards, look.walk - near, look.walk + near, head - 0.5, head, look.y - 0.1, look.y + 0.002)
	if not boards.v.is_empty():
		_show(root, boards, Motifs.material("planks", Color("8f6a4a"), Color("5f432f"), 3))
	var ramps := TownStone.Faces.new()
	_ramps(ramps)
	var top: float = look.get("top", outline[-1][0])
	if roofed:
		block(ramps, 0.0, 360.0, 0.0, head, top, top + 0.2)
	_solid(root, [wall, flags, boards, ramps], 1)
	if not look.is_empty():                                       # the camera doesn't slip out between the piers
		var fence := TownStone.Faces.new()
		var gap: float = 180.0 / look.many - look.pier if look.has("walk") else 0.0
		block(fence, look.get("walk", 0.0) + gap, look.get("walk", 0.0) + 360.0 - gap, head - 0.62, head, look.y, look.top)
		_solid(root, [fence], Solid.BIG)
	_stones(root, head)
	for k in floors.size() - (0 if look.is_empty() and roofed else 1):
		var over_it: float = floors[k + 1] - 0.3 if k < floors.size() - 1 else outline[-1][0]
		TownStone.round_lining(root, room, floors[k], over_it, spot, doors, windows, dyes, luck + 50 + k)
	_stairs(root)
	_timber(root, head, top)
	if not spire.is_empty():
		_roof(root, head, top)
	return root


func _solid(root: Node3D, all: Array, layer: int) -> void:
	var body := StaticBody3D.new()
	body.set_meta("piece_key", "town")
	body.collision_layer = layer
	for f: TownStone.Faces in all:
		if f.v.is_empty():
			continue
		var shape := CollisionShape3D.new()
		var tri: ConcavePolygonShape3D = f.mesh().create_trimesh_shape()
		tri.backface_collision = true
		shape.shape = tri
		body.add_child(shape)
	root.add_child(body)


func _lookout(wall: TownStone.Faces, head: float) -> void:
	var part: float = 360.0 / look.many
	var near: float = part / 2.0 - look.pier
	var half := deg_to_rad(near) * (head - 0.25)
	var first: float = look.get("walk", 0.0)
	if look.has("walk"):
		block(wall, first + near, first + 360.0 - near, head - 0.5, head, look.y, look.lip)
	else:
		block(wall, 0.0, 360.0, head - 0.5, head, look.y, look.lip)
	for k: int in look.many:
		var mid := first + part * k
		block(wall, mid + near, mid + part - near, head - 0.5, head, look.lip, look.top)
		over(wall, mid, half, head - 0.5, head, look.spring, look.spring, look.top)


## What one walks on, and the rails one can't walk through.
func _ramps(f: TownStone.Faces) -> void:
	var z := Vector2.ZERO
	for k in flights.size():
		var from: float = flights[k][0]
		var till: float = flights[k][1]
		var y: float = floors[k + 1]
		for q in 34:
			var a0 := lerpf(from - 5.0, till, q / 34.0)
			var a1 := lerpf(from - 5.0, till, (q + 1) / 34.0)
			var h0 := minf(_climb(k, a0) + (0.1 if q > 0 else 0.0), y)
			var h1 := minf(_climb(k, a1) + 0.1, y)
			f.quad(spot(a0, well - 0.05, h0), spot(a1, well - 0.05, h1), spot(a1, room + 0.02, h1), spot(a0, room + 0.02, h0), Vector3.UP, z, z, z, z, Color.WHITE)
			if a0 > from + 8.0:
				f.quad(spot(a0, well, h0 - 0.3), spot(a1, well, h1 - 0.3), spot(a1, well, h1 + 1.0), spot(a0, well, h0 + 1.0), spot(a0, 1.0, 0.0), z, z, z, z, Color.WHITE)
		var start := hole(k)
		for q in 12:
			var a0 := lerpf(start, till - 2.0, q / 12.0)
			var a1 := lerpf(start, till - 2.0, (q + 1) / 12.0)
			f.quad(spot(a0, well, y), spot(a1, well, y), spot(a1, well, y + 1.0), spot(a0, well, y + 1.0), spot(a0, 1.0, 0.0), z, z, z, z, Color.WHITE)
		var out := _edge(k)
		f.quad(spot(start, well, y), spot(start, out, y), spot(start, out, y + 1.0), spot(start, well, y + 1.0), spot(start + 90.0, 1.0, 0.0), z, z, z, z, Color.WHITE)


## How far out the floor over flight `k` goes.
func _edge(k: int) -> float:
	return outline[-1][1] - 0.5 if k == flights.size() - 1 and not look.is_empty() else room


func _stones(root: Node3D, head: float) -> void:
	var top: float = outline[-1][0]
	var gone := func(a0: float, a1: float, y0: float, y1: float) -> bool:
		var mid := (a0 + a1) / 2.0
		for d: Array in doors:
			if y0 < d[3] + d[1] + 0.05 and y1 > d[2] and absf(wrapf(mid - turn(d[0]), -PI, PI)) - (a1 - a0) / 2.0 < (d[1] + 0.02) / outer(y0):
				return true
		return false
	for i in range(1, outline.size()):
		var low: float = maxf(outline[i - 1][0], foot if i == 1 else -INF)
		if outline[i][0] - low > 0.3 and absf(outline[i][1] - outline[i - 1][1]) < 0.6:
			TownStone.drum(root, Vector3.ZERO, outer(low) + 0.01, outline[i][1] + 0.01, low, outline[i][0], row, bands[i] if bands.size() > i else dyes, 0, 0.0, luck + i, gone)
	var trim := TownStone.Faces.new()
	var blocks := roundi(TAU * outer(0.0) / 0.85)
	var each := 360.0 / blocks
	for ring: Array in rings:
		for k in blocks:
			var r: float = outer(ring[0]) + ring[2]
			block(trim, k * each + 0.12, (k + 1) * each - 0.12, r - 0.2 - ring[2], r, ring[0], ring[1], Palette._tone(TownStone.COPE[k % 3], 3))
	var parts := []
	if not look.is_empty():
		var part: float = 360.0 / look.many
		var near: float = part / 2.0 - look.pier
		var half := deg_to_rad(near) * (head - 0.25) + 0.05
		var first: float = look.get("walk", 0.0)
		for k in blocks:                                              # a sill all round the lookout, and the ring the roof sits on
			var a := first + (k + 0.5) * each
			if not look.has("walk") or absf(wrapf(a - first, -180.0, 180.0)) > near:
				block(trim, a - each / 2.0 + 0.08, a + each / 2.0 - 0.08, head - 0.58, head + 0.10, look.lip, look.lip + 0.10, Palette._tone(TownStone.COPE[k % 3], 3))
			block(trim, a - each / 2.0 + 0.08, a + each / 2.0 - 0.08, head - 0.55, head + 0.14, look.top, look.top + 0.22, Palette._tone(TownStone.COPE[(k + 1) % 3], 3))
		var under := outer(outline[-2][0] - 0.7)
		for k in corbels:                                             # corbels that carry the head
			var a := (k + 0.5) * 360.0 / corbels
			for q in 2:
				CottageKit._put(parts, Vector3(0.24, 0.26, 0.30 + q * 0.24), TownStone.COPE[(k + q) % 3], spot(a, under + 0.06 + q * 0.12, look.y - 0.84 + q * 0.27), Basis(Vector3.UP, turn(a)))
		var walk := func(a0: float, a1: float, _y0: float, _y1: float) -> bool:
			return look.has("walk") and absf(wrapf((a0 + a1) / 2.0 - turn(first), -PI, PI)) - (a1 - a0) / 2.0 < deg_to_rad(near)
		TownStone.drum(root, Vector3.ZERO, head + 0.01, head + 0.01, look.y - 0.06, look.lip, 0.45, dyes, 0, 0.1, luck + 9, walk)
		for k: int in look.many:
			var mid := first + part * k
			var courses := maxi(1, floori((look.spring - look.lip - 0.1) / 0.3))
			for q in courses:
				var tall: float = (look.spring - look.lip - 0.1) / courses
				block(trim, mid + near - 0.4, mid + part - near + 0.4, head - 0.53, head + 0.05, look.lip + 0.10 + q * tall, look.lip + 0.085 + (q + 1) * tall, Palette._tone(dyes[(k + q * 2) % dyes.size()], 3))
			ring_of(parts, mid, head + 0.02, half, look.spring, 9, 0.24)
	for d: Array in doors:
		var r := outer(d[2]) - 0.02
		ring_of(parts, d[0], r, d[1] + 0.02, d[3], 9, 0.30)
		var courses := maxi(2, roundi((d[3] - d[2]) / 0.38))
		for s: float in [-1.0, 1.0]:
			for k in courses:
				var wide := 0.42 if k % 2 == 0 else 0.28
				var near: float = rad_to_deg(d[1] / ((room + r) / 2.0)) - 0.3          # they go right through the wall
				var far: float = near + rad_to_deg(wide / r)
				var tall: float = (d[3] - d[2]) / courses
				block(trim, d[0] + (near if s > 0.0 else -far), d[0] + (far if s > 0.0 else -near), room - 0.05, r + 0.15, d[2] + k * tall, d[2] + (k + 1) * tall - 0.012, Palette._tone(TownStone.COPE[k % 3], 3))
	trim.put(root)
	TownStone.skin(CottageKit._join(root, parts))
	for one: Array in windows + blind:
		for s: float in [1.0, -1.0]:                              # the same window from the street and from the room
			if s < 0.0 and one in blind:
				continue
			var r: float = outer(one[1]) + 0.06 if s > 0.0 else room - 0.05
			TownStone.window(root, Transform3D(Basis(Vector3.UP, turn(one[0]) + (0.0 if s > 0.0 else PI)), spot(one[0], r, one[1])), one[2], one[3])


## Arch stones round an opening's head.
func ring_of(parts: Array, mid: float, r: float, half: float, spring: float, many: int, tall: float) -> void:
	for k in many:
		var a := PI * (k + 0.5) / many
		var on := mid + rad_to_deg(cos(a) * (half + tall / 2.0) / r) * hand
		CottageKit._put(parts, Vector3(PI * (half + tall * 0.5) / many - 0.012, tall + (0.08 if k == many / 2 else 0.0), 0.34), TownStone.COPE[k % 3], spot(on, r, spring + sin(a) * (half + tall / 2.0)), Basis(Vector3.UP, turn(on)) * Basis(Vector3.BACK, a - PI / 2.0))


func _stairs(root: Node3D) -> void:
	var steps := TownStone.Faces.new()
	var iron := []
	for k in flights.size():
		var from: float = flights[k][0]
		var many := roundi((floors[k + 1] - floors[k]) / 0.19)
		var each: float = (flights[k][1] - from) / many
		var rise: float = (floors[k + 1] - floors[k]) / many
		var last := Vector3.INF
		for q in many:
			var y: float = floors[k] + (q + 1) * rise
			var a := from + q * each
			block(steps, a - 0.6, a + each, well - 0.03, room + 0.02, maxf(y - 0.25, floors[k] - 0.02), y - 0.05, Palette._tone(TownStone.SANDS[(q * 5) % 6].darkened(0.06), 3), -1.0, 8.0)
			block(steps, a - 1.0, a + each, well - 0.06, room + 0.02, y - 0.05, y, Palette._tone(TownStone.COPE[q % 3], 3), -1.0, 8.0)
			if q > 0:
				var foot := spot(a + each / 2.0, well + 0.05, y)
				CottageKit._put(iron, Vector3(0.028, 0.95, 0.028), IRON, foot + Vector3(0, 0.475, 0))
				if last != Vector3.INF:
					CottageKit._beam(iron, last, foot + Vector3(0, 0.95, 0), 0.06, 0.05, OAK[0])
				last = foot + Vector3(0, 0.95, 0)
		var top: float = floors[k + 1]
		var start := hole(k)
		var posts := [spot(start, _edge(k) - 0.03, top + 0.95), spot(start, (well + _edge(k)) / 2.0, top + 0.95)]
		var along := maxi(6, roundi(deg_to_rad(flights[k][1] - start) * well / 0.32))
		for q in along:
			posts.append(spot(lerpf(start, flights[k][1] - 3.0, q / (along - 1.0)), well - 0.03, top + 0.95))
		for q in range(1, posts.size()):
			CottageKit._beam(iron, posts[q - 1], posts[q], 0.06, 0.05, OAK[0])
			CottageKit._put(iron, Vector3(0.028, 0.95, 0.028), IRON, posts[q] - Vector3(0, 0.475, 0))
			var mid: Vector3 = (posts[q - 1] + posts[q]) / 2.0
			CottageKit._put(iron, Vector3(0.028, 0.95, 0.028), IRON, mid - Vector3(0, 0.475, 0))
	steps.put(root)
	TownStone.skin(CottageKit._join(root, iron))


func _timber(root: Node3D, head: float, top: float) -> void:
	var oak := []
	var across := maxi(3, roundi(well * 1.8))
	for k in flights.size():                                      # beams under the floors
		for q in across:
			var x := (q + 0.5) / across * 2.0 * well - well
			CottageKit._put(oak, Vector3(0.18, 0.20, maxf(2.0 * sqrt(well * well - x * x) - 0.1, 0.1)), OAK[0], Vector3(x, floors[k + 1] - 0.34, 0))
	for k in 8 if roofed else 0:                                  # and under the roof
		CottageKit._beam(oak, spot(45.0 * k + look.get("walk", 0.0) + 22.5, (head if not look.is_empty() else room) - 0.15, top + 0.08), Vector3(0, top + 0.08, 0), 0.16, 0.16, OAK[k % 3])
	if roofed:
		CottageKit._put(oak, Vector3(0.5, 0.34, 0.5), OAK[1], Vector3(0, top + 0.02, 0))
	TownStone.skin(CottageKit._join(root, oak))


func _roof(root: Node3D, head: float, top: float) -> void:
	var on := Vector3(0, top + 0.2 - drop, 0)
	var high: float = spire[1]
	TownStone.spire(root, on, head + spire[0], high, spire[2], TownStone.BLUES, 0.0, spire[3])


## A door of boards that stands open against the wall beside its opening.
func leaf(root: Node3D, d: Array) -> void:
	var oak := []
	var half: float = d[1]
	var r := outer(d[2]) + 0.27
	for k in 6:
		var x := (k + 0.5) * half / 3.0
		var high: float = d[3] - d[2] + sqrt(maxf(1.0 - pow(x / half - 1.0, 2.0), 0.0)) * half
		var a: float = d[0] + rad_to_deg((half + 0.46 + x) / (r - 0.3))
		CottageKit._put(oak, Vector3(half / 3.0 - 0.008, high - 0.05, 0.07), OAK[k % 3].lightened(0.12), spot(a, r, d[2] + high / 2.0 + 0.045), Basis(Vector3.UP, turn(a)))
		for y: float in [0.2, 0.55, 0.92]:
			CottageKit._put(oak, Vector3(half / 3.0 + 0.01, 0.07, 0.02), IRON, spot(a, r + 0.045, d[2] + y * (d[3] - d[2])), Basis(Vector3.UP, turn(a)))
	TownStone.skin(CottageKit._join(root, oak))


## A pole with a gold tip and the town's pennant, standing on `at`.
static func pennant(root: Node3D, at: Vector3, big := 1.0) -> void:
	root.add_child(Palette.cyl(0.035 * big, 0.05 * big, 2.0 * big, Color("4a4258"), at + Vector3(0, big, 0)))
	TownStone.put(root, TownStone.turned([[0.0, 0.0], [0.06, 0.02], [0.09, 0.08], [0.05, 0.16], [0.0, 0.28]], Color("c9a24a"), 12), Transform3D(Basis.from_scale(Vector3.ONE * big), at + Vector3(0, 1.96 * big, 0)))
	var flag := TownWalls.cloth(true)
	flag.position = at + Vector3(0.05, 1.92 * big, 0)
	flag.scale = Vector3.ONE * 1.25 * big
	root.add_child(flag)
