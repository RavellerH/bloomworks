class_name TownStone
extends RefCounted
## Moonwell's sandstone: walls, towers, piers and posts laid stone by stone over a plain core, which keeps
## the shape and the colliders they always had.

const SANDS := [Color("c8ae8c"), Color("bda384"), Color("d1ba98"), Color("b79c7e"), Color("cbb596"), Color("c0a88e")]
const CREAMS := [Color("d8cebc"), Color("cec3b0"), Color("e0d7c6"), Color("c6bba9"), Color("d6cab4")]
const COPE := [Color("d3c0a2"), Color("c9b594"), Color("dac9ad")]
const CORE := Color("a08a70")
const BLUES := [Color("4f6595"), Color("465b8a"), Color("5a709f"), Color("536b96"), Color("3f5380"), Color("6078a4")]
const MOSS := Color("77805a")
static var quick := false          # the joined stones are at hand already, so none need cutting


## Many small faces, written straight into a mesh: a SurfaceTool takes ten times as long. The faces that are all one
## sees from further off are marked, and `far_lod` draws those alone.
class Faces:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var mark := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()

	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, out: Vector3, u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2, dye: Color, front := false) -> void:
		var k := v.size()
		v.append(p0)
		v.append(p1)
		v.append(p2)
		v.append(p3)
		uv.append(u0)
		uv.append(u1)
		uv.append(u2)
		uv.append(u3)
		var m := Vector2.ONE if front else Vector2.ZERO
		for i in 4:
			n.append(out)
			c.append(dye)
			mark.append(m)
		ix.append(k)
		if (p1 - p0).cross(p2 - p0).dot(out) > 0.0:           # seen clockwise from outside
			ix.append(k + 2)
			ix.append(k + 1)
			ix.append(k)
			ix.append(k + 3)
			ix.append(k + 2)
		else:
			ix.append(k + 1)
			ix.append(k + 2)
			ix.append(k)
			ix.append(k + 2)
			ix.append(k + 3)

	func mesh() -> ArrayMesh:
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = v
		all[Mesh.ARRAY_NORMAL] = n
		all[Mesh.ARRAY_TEX_UV] = uv
		all[Mesh.ARRAY_TEX_UV2] = mark
		all[Mesh.ARRAY_COLOR] = c
		all[Mesh.ARRAY_INDEX] = ix
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		return out

	func put(root: Node3D, at := Vector3.ZERO) -> void:
		if v.is_empty() or TownStone.quick:
			return
		var mi := MeshInstance3D.new()
		mi.mesh = mesh()
		mi.material_override = Palette.craft()
		mi.position = at
		mi.set_meta("stones", true)
		root.add_child(TownStone.skin(mi))


## Joins [mesh, surface, where] into one surface of `mesh`, drawn from further off with none but the marked faces.
static func far_lod(mesh: ArrayMesh, parts: Array, mat: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var front := PackedInt32Array()
	for part: Array in parts:
		var one: Array = (part[0] as Mesh).surface_get_arrays(part[1])
		var xf: Transform3D = part[2]
		var from := v.size()
		var mark: PackedVector2Array = one[Mesh.ARRAY_TEX_UV2]
		v.append_array(xf * (one[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		n.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (one[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		uv.append_array(one[Mesh.ARRAY_TEX_UV])
		c.append_array(one[Mesh.ARRAY_COLOR])
		var its: PackedInt32Array = one[Mesh.ARRAY_INDEX]
		for i in range(0, its.size(), 6):                      # four corners, and six steps round them
			var all := [its[i] + from, its[i + 1] + from, its[i + 2] + from, its[i + 3] + from, its[i + 4] + from, its[i + 5] + from]
			ix.append_array(all)
			if mark[its[i]].x > 0.5:
				front.append_array(all)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = ix
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.02: front})
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## One stone: `p` its four corners on the core, going round; it stands `proud` of it, with its edges taken off.
static func stone(to: Faces, p: Array, n: Vector3, proud: float, cut: float, dye: Color, uv: Vector2) -> void:
	if quick:
		return
	var c := Palette._tone(dye, 3)
	var p0: Vector3 = p[0]
	var p1: Vector3 = p[1]
	var p2: Vector3 = p[2]
	var p3: Vector3 = p[3]
	var x := (p1 - p0).normalized()
	var y := (p3 - p0).normalized()
	var wide := p0.distance_to(p1)
	var high := p0.distance_to(p3)
	var s := (x + y) * 0.007
	var d := (y - x) * 0.007
	var b0 := p0 + s
	var b1 := p1 + d
	var b2 := p2 - s
	var b3 := p3 - d
	s = (x + y) * cut
	d = (y - x) * cut
	var o := n * proud
	var a0 := b0 + s + o
	var a1 := b1 + d + o
	var a2 := b2 - s + o
	var a3 := b3 - d + o
	var u1 := uv + Vector2(wide, 0)
	var u2 := uv + Vector2(wide, high)
	var u3 := uv + Vector2(0, high)
	to.quad(a0, a1, a2, a3, n, uv, u1, u2, u3, c, true)
	var lean := n * 0.9
	to.quad(a0, a1, b1, b0, (lean - y).normalized(), uv, u1, u1, uv, c)
	to.quad(a1, a2, b2, b1, (lean + x).normalized(), u1, u2, u2, u1, c)
	to.quad(a2, a3, b3, b2, (lean + y).normalized(), u2, u3, u3, u2, c)
	to.quad(a3, a0, b0, b3, (lean - x).normalized(), u3, uv, uv, u3, c)


## What only lies over a core: the core throws the shadow, and is what one bumps into.
static func skin(mi: MeshInstance3D) -> MeshInstance3D:
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("piece", true)
	return mi


static func _done(root: Node3D, st: SurfaceTool, at := Vector3.ZERO) -> MeshInstance3D:
	st.index()
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Palette.craft()
	mi.position = at
	root.add_child(mi)
	return mi


## Courses along a line that bends: `line` holds [point on the face, way out, top, the ground there], and may step up
## and down. Made in lengths of their own, so that what's out of sight isn't drawn.
static func along(root: Node3D, line: Array, row := 0.45, least := 0.7, most := 1.35, dyes := SANDS, luck := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var far := [0.0]
	for i in range(1, line.size()):
		far.append(far[-1] + (line[i][0] as Vector2).distance_to(line[i - 1][0]))
	var low := INF
	var high := -INF
	for one: Array in line:
		low = minf(low, one[3])
		high = maxf(high, one[2])
	var at := func(s: float) -> Array:
		var i := clampi(far.bsearch(s) - 1, 0, line.size() - 2)
		var t := clampf((s - far[i]) / maxf(far[i + 1] - far[i], 0.001), 0.0, 1.0)
		return [(line[i][0] as Vector2).lerp(line[i + 1][0], t), (line[i][1] as Vector2).lerp(line[i + 1][1], t).normalized(), line[i][2] if t < 0.5 else line[i + 1][2], lerpf(line[i][3], line[i + 1][3], t)]
	var length := 15.0
	var many := maxi(1, roundi(far[-1] / length))
	var sts := []
	var mids := []
	for k in many:
		sts.append(Faces.new())
		var m: Array = at.call((k + 0.5) * far[-1] / many)
		mids.append(Vector3(m[0].x, m[2] - 2.0, m[0].y))
	for r in range(floori((low - 0.2) / row), ceili(high / row)):
		var s: float = 0.0
		while s < far[-1] - 0.02:
			var one: float = minf(rng.randf_range(least, most), far[-1] - s)
			if far[-1] - s - one < least * 0.5:
				one = far[-1] - s
			var a: Array = at.call(s)
			var b: Array = at.call(s + one)
			var m: Array = at.call(s + one * 0.5)
			var y0 := r * row
			var y1: float = minf(y0 + row, minf(a[2], b[2]))
			var ground: float = minf(a[3], b[3])
			if y1 - y0 > 0.06 and y1 > ground - 0.15:
				var k := clampi(int((s + one * 0.5) / far[-1] * many), 0, many - 1)
				var o: Vector3 = mids[k]
				var dye: Color = dyes[rng.randi() % dyes.size()]
				var damp := clampf(1.0 - (y0 - ground) / 1.1, 0.0, 1.0)            # the ground's damp in the lowest ones
				if damp > 0.0:
					dye = dye.lerp(MOSS, damp * rng.randf_range(0.05, 0.55)).darkened(damp * 0.10)
				var n := Vector3(m[1].x, 0, m[1].y)
				stone(sts[k], [Vector3(a[0].x, y0, a[0].y) - o, Vector3(b[0].x, y0, b[0].y) - o, Vector3(b[0].x, y1, b[0].y) - o, Vector3(a[0].x, y1, a[0].y) - o], n, rng.randf_range(0.030, 0.065), 0.022, dye, Vector2(rng.randf(), rng.randf()) * 7.0)
			s += one
	for k in many:
		(sts[k] as Faces).put(root, mids[k])


## Courses round a drum, from `y0` to `y1`; with few `sides` it has flat ones, and corners. A round one leaves out
## the stones, or what part of them for which `open` (from and to which angle, from and to how high) says so.
static func drum(root: Node3D, at: Vector3, r0: float, r1: float, y0: float, y1: float, row := 0.4, dyes := SANDS, sides := 0, turn := 0.0, luck := 1, open := Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var st := Faces.new()
	var rows := maxi(1, roundi((y1 - y0) / row))
	for k in rows:
		var a0 := lerpf(y0, y1, k / float(rows))
		var a1 := lerpf(y0, y1, (k + 1) / float(rows))
		var low := lerpf(r0, r1, k / float(rows))
		var high := lerpf(r0, r1, (k + 1) / float(rows))
		var spans := []
		if sides > 0:
			for s in sides:
				var wide := 2.0 * low * sin(PI / sides)
				var many := maxi(1, roundi(wide / (row * 1.9)))
				var half := 0.5 if k % 2 == 1 and many > 1 else 0.0
				for q in range(0, many + (1 if half > 0.0 else 0)):
					var t0 := clampf((q - half) / many, 0.0, 1.0)
					var t1 := clampf((q + 1 - half) / many, 0.0, 1.0)
					spans.append([s, t0, t1])
		else:
			var many := clampi(roundi(TAU * low / (row * 1.7)), 8, 40)
			for q in many:
				var from: float = TAU * (q + 0.5 * (k % 2)) / many
				var till: float = TAU * (q + 1 + 0.5 * (k % 2)) / many
				if not open.is_valid() or not open.call(from, till, a0, a1):
					spans.append([from, till])
					continue
				var start := -1                                   # what is left of a stone beside an opening
				for e in 9:
					var free: bool = e < 8 and not open.call(lerpf(from, till, e / 8.0), lerpf(from, till, (e + 1) / 8.0), a0, a1)
					if free and start < 0:
						start = e
					elif not free and start >= 0:
						spans.append([lerpf(from, till, start / 8.0), lerpf(from, till, e / 8.0)])
						start = -1
		for one: Array in spans:
			var p := []
			var n: Vector3
			if sides > 0:
				var c0: float = TAU * one[0] / sides + turn
				var c1: float = TAU * (one[0] + 1) / sides + turn
				var e0 := Vector3(sin(c0), 0, cos(c0))
				var e1 := Vector3(sin(c1), 0, cos(c1))
				for q: Array in [[one[1], low, a0], [one[2], low, a0], [one[2], high, a1], [one[1], high, a1]]:
					p.append(e0.lerp(e1, q[0]) * q[1] + Vector3(0, q[2], 0))
				n = (e0 + e1).normalized()
			else:
				for q: Array in [[one[0], low, a0], [one[1], low, a0], [one[1], high, a1], [one[0], high, a1]]:
					p.append(Vector3(sin(q[0]) * q[1], q[2], cos(q[0]) * q[1]))
				var c: float = (one[0] + one[1]) / 2.0
				n = Vector3(sin(c), 0, cos(c))
			var size := minf(row, p[0].distance_to(p[1]))
			stone(st, p, n, rng.randf_range(0.07, 0.13) * minf(size, 0.45), 0.045 * minf(size, 0.45), dyes[rng.randi() % dyes.size()], Vector2(rng.randf(), rng.randf()) * 7.0)
	st.put(root, at)


## The inside of a wall `long` metres along, between two heights: bare stone up to one's waist with a ledge on it, and
## above that old plaster, come away here and there from the stones. `at` (how far along, how high) says where that
## is, `into` (how far along) which way the room lies, and `open` (from, to, from and to how high) what to leave out.
static func lining(root: Node3D, long: float, y0: float, y1: float, at: Callable, into: Callable, open: Callable, dyes := SANDS, luck := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var worn := FastNoiseLite.new()
	worn.seed = luck
	worn.frequency = 0.28
	var st := Faces.new()
	var rows := maxi(1, floori((y1 - y0) / 0.38))
	var high := (y1 - y0) / rows
	for k in rows:
		var low := y0 + k * high
		var ledge := k == 3
		var many := maxi(1, roundi(long / (0.95 if ledge else 0.72)))
		for q in many:
			var from := maxf((q - 0.5 * (k % 2)) * long / many, 0.0)
			var till := (q + 1 - 0.5 * (k % 2)) * long / many if q < many - 1 else long
			var top := low + (0.13 if ledge else high)
			if open.call(from, till, low, top) or (k > 3 and worn.get_noise_2d((from + till) / 2.0, low * 1.4) < 0.02):
				continue
			var p := [at.call(from, low), at.call(till, low), at.call(till, top), at.call(from, top)]
			var dye: Color = COPE[q % 3] if ledge else dyes[rng.randi() % dyes.size()]
			stone(st, p, into.call((from + till) / 2.0), 0.085 if ledge else rng.randf_range(0.022, 0.042), 0.018, dye, Vector2(rng.randf(), rng.randf()) * 7.0)
	st.put(root)


## The same for a round room: `spot` (degrees, how far out, how high) gives its points.
static func round_lining(root: Node3D, room: float, y0: float, y1: float, spot: Callable, doors: Array, windows: Array, dyes := SANDS, luck := 1) -> void:
	var gone := func(from: float, till: float, low: float, top: float) -> bool:
		var mid := rad_to_deg((from + till) / 2.0 / room)
		var half := (till - from) / 2.0
		for d: Array in doors:                                    # which way, half as wide, foot, where its arch begins
			if low < d[3] + d[1] + 0.05 and top > d[2] and deg_to_rad(absf(wrapf(mid - d[0], -180.0, 180.0))) * room < half + d[1]:
				return true
		for w: Array in windows:
			if low < w[1] + (w[3] + w[2]) / 2.0 + 0.1 and top > w[1] - w[3] / 2.0 - 0.1 and deg_to_rad(absf(wrapf(mid - w[0], -180.0, 180.0))) * room < half + w[2] / 2.0 + 0.05:
				return true
		return false
	lining(root, TAU * room, y0, y1, func(u: float, y: float) -> Vector3: return spot.call(rad_to_deg(u / room), room, y), func(u: float) -> Vector3: return -spot.call(rad_to_deg(u / room), 1.0, 0.0), gone, dyes, luck)


## Courses on the four sides of a block (its size, about its middle); the core is whatever stood there.
static func clad(root: Node3D, size: Vector3, xf := Transform3D(), row := 0.4, dyes := SANDS, luck := 1, bare: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var st := Faces.new()
	var rows := maxi(1, roundi(size.y / row))
	var high := size.y / rows
	for f in 4:
		if f in bare:
			continue
		var turn := Basis(Vector3.UP, PI / 2.0 * f)
		var wide := size.x if f % 2 == 0 else size.z
		var deep := (size.z if f % 2 == 0 else size.x) / 2.0
		var n := turn * Vector3.BACK
		for k in rows:
			var y := -size.y / 2.0 + k * high
			var many := maxi(1, roundi(wide / (high * 1.9)))
			var cuts := [0.0]
			for q in many:
				var x := (q + (0.5 if (k + f) % 2 == 1 else 1.0) + rng.randf_range(-0.12, 0.12)) / many
				if x < 0.93 and x > 0.07:
					cuts.append(x)
			cuts.append(1.0)
			for q in cuts.size() - 1:
				var x0: float = (cuts[q] - 0.5) * wide
				var x1: float = (cuts[q + 1] - 0.5) * wide
				var p := [Vector3(x0, y, deep), Vector3(x1, y, deep), Vector3(x1, y + high, deep), Vector3(x0, y + high, deep)].map(func(v: Vector3) -> Vector3: return xf.basis * (turn * v))
				stone(st, p, (xf.basis * n).normalized(), rng.randf_range(0.07, 0.13) * high, 0.05 * high, dyes[rng.randi() % dyes.size()], Vector2(rng.randf(), rng.randf()) * 7.0)
	st.put(root, xf.origin)


## Turned stone: `outline` is [radius, height] from the foot up. `flutes` presses folds into it.
static func turned(outline: Array, dye: Color, sides := 24, flutes := 0, deep := 0.0, kind := 3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Palette._tone(dye, kind)
	var at := func(i: int, k: int) -> Vector3:
		var a := TAU * k / sides
		var r: float = outline[i][0]
		if flutes > 0:
			r *= 1.0 + deep * sin(a * flutes) * (1.0 - i / float(outline.size() - 1))
		return Vector3(sin(a) * r, outline[i][1], cos(a) * r)
	var slope := func(i: int, k: int) -> Vector3:
		var up: Vector3 = at.call(mini(i + 1, outline.size() - 1), k) - at.call(maxi(i - 1, 0), k)
		var a := TAU * k / sides
		var round_it: Vector3 = at.call(i, k + 1) - at.call(i, k - 1)
		if round_it.length() < 0.0001:
			return Vector3.UP * signf(up.y + 0.0001) if absf(up.y) < 0.0001 else (Vector3(sin(a), 0, cos(a)) * 0.3 + Vector3.UP).normalized()
		return round_it.cross(up).normalized() * -1.0 if round_it.cross(up).dot(Vector3(sin(a), 0, cos(a))) < 0.0 else round_it.cross(up).normalized()
	for i in outline.size() - 1:
		for k in sides:
			var p := [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)]
			var n := [slope.call(i, k), slope.call(i, k + 1), slope.call(i + 1, k + 1), slope.call(i + 1, k)]
			var u := 2.2 * float(k) / sides
			var w := 2.2 / sides
			Palette._facet(st, p, n, [Vector2(u, outline[i][1]), Vector2(u + w, outline[i][1]), Vector2(u + w, outline[i + 1][1]), Vector2(u, outline[i + 1][1])], c)
	st.index()
	return st.commit()


## A flat stone lying in the grass, `r` from its middle to its rim, its top `up` over the ground.
static func slab(r: float, up: float, dye: Color, sides := 11, rough := 0.10, luck := 1) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Palette._tone(dye, 3)
	var shift := Vector2(rng.randf(), rng.randf()) * 7.0
	var rim := []
	for k in sides:
		var a := TAU * (k + rng.randf_range(-1.5, 1.5) * rough) / sides
		rim.append(Vector3(sin(a), 0, cos(a)) * r * (1.0 + rng.randf_range(-1.0, 1.0) * rough))
	for k in sides:
		var a: Vector3 = rim[k]
		var b: Vector3 = rim[(k + 1) % sides]
		var out := (a + b).normalized()
		var ring := [[1.0, -0.25], [1.0, up - 0.03], [1.0 - 0.04 / r, up]]
		var at := func(p: Vector3, q: Array) -> Vector3: return p * q[0] + Vector3(0, q[1], 0)
		for q in 2:
			var n := (out + Vector3(0, q, 0)).normalized()
			var p := [at.call(a, ring[q]), at.call(b, ring[q]), at.call(b, ring[q + 1]), at.call(a, ring[q + 1])]
			Palette._facet(st, p, [n, n, n, n], [shift, shift + Vector2(0.4, 0), shift + Vector2(0.4, 0.2), shift + Vector2(0, 0.2)], c)
		var p := [Vector3(0, up, 0), at.call(a, ring[2]), at.call(b, ring[2])]
		for j in 3:
			st.set_normal(Vector3.UP)
			st.set_color(c)
			var one: Vector3 = p[[0, 2, 1][j]]
			st.set_uv(shift + Vector2(one.x, one.z))
			st.add_vertex(one)
	st.index()
	return st.commit()


static func put(root: Node3D, mesh: Mesh, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Palette.craft()
	mi.transform = xf
	root.add_child(mi)
	return mi


## A ball on a small neck, standing on `at`.
static func ball(root: Node3D, at: Vector3, r: float) -> void:
	var line := [[r * 0.72, 0.0], [r * 0.72, r * 0.14], [r * 0.46, r * 0.24], [r * 0.42, r * 0.36]]
	for k in range(2, 12):
		var a := PI * k / 11.0
		line.append([maxf(sin(a) * r, 0.0), r * 1.28 - cos(a) * r])
	put(root, turned(line, COPE[1]), Transform3D(Basis(), at))


## A pointed roof of slates on `sides` sides, its foot at `at`.
static func spire(root: Node3D, at: Vector3, r: float, high: float, sides := 12, dyes := BLUES, turn := 0.0, row := 0.30) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 31.0 + at.z * 7.0)
	var st := Faces.new()
	var parts := []
	var tip := Vector3(0, high, 0)
	for k in sides:
		var a0 := TAU * k / sides + turn
		var a1 := TAU * (k + 1) / sides + turn
		var one := Vector3(sin(a0), 0, cos(a0)) * r
		var two := Vector3(sin(a1), 0, cos(a1)) * r
		TownHouse._lay(st, one, two, tip, tip, dyes, rng, row, row)
		if sides <= 8:
			TownHouse._caps(parts, one + Vector3(0, 0.02, 0), tip, dyes, rng, 0.05 + r * 0.02)
	st.put(root, at)
	var core := Palette.cyl(0.0, r * 0.99, high - 0.02, Color("4a3d3a"), at + Vector3(0, high / 2.0 - 0.01, 0), false, sides)      # the boards under them
	core.rotation.y = turn
	root.add_child(core)
	var caps := Node3D.new()
	caps.position = at
	root.add_child(caps)
	skin(CottageKit._join(caps, parts))


## A tall window in a tower, looking along `xf`'s +Z: stone round it, bars, and glass with a light in it at night.
static func window(root: Node3D, xf: Transform3D, wide: float, high: float) -> void:
	var parts := []
	var w := wide / 2.0
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var one := 0.20 if k % 2 == 0 else 0.13
			CottageKit._put(parts, Vector3(one, high / 5.0 - 0.01, 0.16), COPE[k % 3], Vector3(s * (w + one / 2.0), (k - 2) * high / 5.0, 0.04))
	for k in 7:
		var a := PI * (k + 0.5) / 7.0
		CottageKit._put(parts, Vector3(PI * w / 7.0 + 0.09, 0.18, 0.17), COPE[k % 3], Vector3(cos(a) * (w + 0.08), high / 2.0 + sin(a) * (w + 0.08), 0.04), Basis(Vector3.BACK, a - PI / 2.0))
	CottageKit._put(parts, Vector3(wide + 0.36, 0.10, 0.26), COPE[0], Vector3(0, -high / 2.0 - 0.05, 0.07))
	CottageKit._put(parts, Vector3(0.05, high + w, 0.05), CottageKit.IRON, Vector3(0, w / 2.0, 0.06))
	for k in 3:
		CottageKit._put(parts, Vector3(wide, 0.03, 0.04), CottageKit.IRON, Vector3(0, lerpf(-high / 2.0, high / 2.0, (k + 1) / 3.0), 0.06))
	var frame := Node3D.new()
	frame.transform = xf
	root.add_child(frame)
	skin(CottageKit._join(frame, parts))
	var dark := []
	CottageKit._put(dark, Vector3(wide, high, 0.03), Color("39445c"), Vector3(0, 0, 0.012))
	for k in 6:
		var x := w * (-1.0 + (k + 0.5) / 3.0)
		CottageKit._put(dark, Vector3(wide / 6.0, sqrt(w * w - x * x), 0.03), Color("39445c"), Vector3(x, high / 2.0 + sqrt(w * w - x * x) / 2.0, 0.012))
	skin(CottageKit._join(frame, dark))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(-w, -high / 2.0, 0.045), Vector3(w, -high / 2.0, 0.045)]
	for k in 9:
		var a := PI * k / 8.0
		rim.append(Vector3(cos(a) * w, high / 2.0 + sin(a) * w, 0.045))
	var n := []
	var uv := []
	for p: Vector3 in rim:
		n.append(Vector3.BACK)
		uv.append(Vector2(p.x, p.y))
	Palette._facet(st, rim, n, uv, Color.WHITE)
	st.index()
	var glass := MeshInstance3D.new()
	glass.mesh = st.commit()
	glass.material_override = Night.pane()
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(glass)
