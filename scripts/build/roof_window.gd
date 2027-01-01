class_name RoofWindow
extends RefCounted
## Windows in a roof: "dormer", a small gabled house of its own that looks out over the eaves, and
## "skylight", a pane that lies in the slope. `side` is the way one faces. Everything is measured from the
## line over the wall, `v` metres in and up the slope, and built with that line at z = 0 and the slope
## rising toward -z.

const T := 4.0
const KINDS := ["dormer", "skylight"]
const OUT := 0.46              # how far the lowest row of tiles hangs out, and how deep a row is
const ROW := 0.25
const WIDE := {"dormer": 0.80, "skylight": 0.60}         # half of each
const PEAK := 0.85             # the slope of a dormer's own roof
const LAP := 0.20              # how far that hangs over its walls
const LEAD := Color("77716c")


## Where a window goes in that tile of a roof: {kind, side, v0, v1, and for a dormer high}, or {} if there's no
## room. It faces `side` if that's one of the slopes, or else the other way.
static func spot(kind: String, tile: Vector2i, rect: Rect2i, along_x: bool, hip: bool, side: int, pitch: float) -> Dictionary:
	var best := {}
	for k: int in [0, 2, 1, 3]:
		var s: int = (side + k) % 4
		var d: Vector2i = HousePlan.SIDES[s]
		var axis := 0 if d.x != 0 else 1
		if (axis == 0) == along_x and not hip:
			continue
		var deep := (rect.size[axis] if not hip else mini(rect.size.x, rect.size.y)) * T / 2.0
		var n: int = rect.end[axis] - 1 - tile[axis] if d[axis] > 0 else tile[axis] - rect.position[axis]
		var from := n * T
		var till := minf(from + T, deep)
		if hip:
			var i := mini(tile[1 - axis] - rect.position[1 - axis], rect.end[1 - axis] - 1 - tile[1 - axis])
			till = minf(till, (i + 0.5) * T - 1.1)
		best = _fit(kind, from, till, pitch)
		if not best.is_empty():
			best.kind = kind
			best.side = s
			return best
	return {}


static func _row(v: float) -> float:
	return roundf((v + OUT) / ROW) * ROW - OUT


static func _fit(kind: String, from: float, till: float, pitch: float) -> Dictionary:
	if kind == "skylight":
		if till - from < 1.7:
			return {}
		var long := 1.25 if till - from > 2.5 or pitch < 0.9 else 1.0
		var v0 := _row((from + till - long) / 2.0)
		return {"v0": v0, "v1": v0 + long}
	for start: float in [0.75, 0.5, 0.25]:
		var v0 := _row(from + start)
		var high := minf(1.20, pitch * (till - v0) - WIDE.dormer * PEAK - 0.08)
		if high >= 0.80:
			return {"v0": v0, "v1": _row(v0 + high / pitch), "high": high}
	return {}


## The part of the roof that is open under it, in the tile's own metres: along x and z from its corner.
static func hole(at: Dictionary, tile: Vector2i, rect: Rect2i) -> Rect2:
	var d: Vector2i = HousePlan.SIDES[at.side]
	var axis := 0 if d.x != 0 else 1
	var half: float = WIDE[at.kind] - 0.04
	var mid := (tile[1 - axis] + 0.5) * T
	var out := Rect2()
	out.position[1 - axis] = mid - half
	out.size[1 - axis] = half * 2.0
	out.size[axis] = at.v1 - at.v0
	out.position[axis] = rect.end[axis] * T - at.v1 if d[axis] > 0 else rect.position[axis] * T + at.v0
	return out


## `look`: {wood, tiles, wall (a material), pitch, lift}. Its middle is the tile's.
static func build(root: Node3D, at: Dictionary, tile: Vector2i, rect: Rect2i, look: Dictionary, key: String) -> void:
	var d: Vector2i = HousePlan.SIDES[at.side]
	var axis := 0 if d.x != 0 else 1
	var wall := (rect.end[axis] if d[axis] > 0 else rect.position[axis]) * T
	var place := Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(0, look.lift, 0))
	place.origin[0 if axis == 0 else 2] = wall - (tile[axis] + 0.5) * T
	if at.kind == "skylight":
		_skylight(root, at, place, look, key)
	else:
		_dormer(root, at, place, look, key)


static func _pane(root: Node3D, size: Vector2, where: Transform3D, key: String) -> void:
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	glass.mesh = quad
	glass.material_override = CottageKit._glass()
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.transform = where
	root.add_child(glass)
	if key != "":
		var body := BoxShape3D.new()
		body.size = Vector3(size.x, size.y, 0.05)
		_solid(root, body, where, key)


static func _solid(root: Node3D, shape: Shape3D, where: Transform3D, key: String) -> void:
	if key != "":
		StructureView._add_collider(root, shape, where.origin, key)
		root.get_child(-1).basis = where.basis


static func _skylight(root: Node3D, at: Dictionary, place: Transform3D, look: Dictionary, key: String) -> void:
	var p: float = look.pitch
	var long: float = (at.v1 - at.v0) * sqrt(1.0 + p * p)
	var v: float = (at.v0 + at.v1) / 2.0
	var flat := place * Transform3D(Basis(Vector3.RIGHT, atan(p) - PI / 2.0), Vector3(0, p * v, -v))      # x along, y up the slope, z out of it
	var w: float = WIDE.skylight
	var parts := []
	var put := func(size: Vector3, dye: Color, where: Vector3) -> void: CottageKit._put(parts, size, dye, flat * where, flat.basis)
	for s: float in [-1.0, 1.0]:
		put.call(Vector3(0.10, long + 0.08, 0.34), look.wood[0], Vector3(s * (w + 0.01), 0, -0.02))
		put.call(Vector3(0.05, long + 0.20, 0.03), LEAD, Vector3(s * (w + 0.075), 0, 0.085))
	put.call(Vector3(2 * w - 0.08, 0.10, 0.34), look.wood[1], Vector3(0, long / 2 - 0.01, -0.02))
	put.call(Vector3(2 * w - 0.08, 0.10, 0.34), look.wood[1], Vector3(0, -long / 2 + 0.01, -0.02))
	put.call(Vector3(2 * w + 0.22, 0.10, 0.03), LEAD, Vector3(0, long / 2 + 0.08, 0.088))
	put.call(Vector3(2 * w + 0.22, 0.14, 0.025), LEAD, Vector3(0, -long / 2 - 0.10, 0.082))
	put.call(Vector3(0.05, long - 0.1, 0.06), look.wood[2], Vector3(0, 0, 0.10))
	for k: float in [-1.0, 1.0]:
		put.call(Vector3(2 * w - 0.1, 0.035, 0.05), look.wood[2], Vector3(0, k * long / 6.0, 0.10))
	put.call(Vector3(0.20, 0.03, 0.03), Color("b08d4a"), Vector3(0, -long / 2 + 0.10, -0.15))
	CottageKit._join(root, parts)
	_pane(root, Vector2(2 * w - 0.08, long - 0.08), flat * Transform3D(Basis(), Vector3(0, 0, 0.10)), key)


static func _dormer(root: Node3D, at: Dictionary, place: Transform3D, look: Dictionary, key: String) -> void:
	var p: float = look.pitch
	var w: float = WIDE.dormer
	var high: float = at.high
	var foot: float = p * at.v0
	var z0: float = -at.v0
	var top := foot + high                                # where its own roof begins
	var peak := top + w * PEAK
	var wood: Array = look.wood
	var rng := CottageKit._luck(key + "dormer")
	var on := func(x: float, y: float, z: float) -> Vector3: return place * Vector3(x, y, z)
	var turn := place.basis
	# its cheeks: plaster that runs out where the slope comes up to it
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := -top / p
	for s: float in [-1.0, 1.0]:
		for x: float in [w, w - 0.10]:
			var out: Vector3 = turn * Vector3(s * (1.0 if x == w else -1.0), 0, 0)
			var low := 0.125 if x != w else 0.10
			StructureView._quad(st, [on.call(s * x, foot - low, z0), on.call(s * x, top + 0.02, z0), on.call(s * x, top + 0.02, back), on.call(s * x, top - low, back)],
				[Vector2(0, foot), Vector2(0, top), Vector2(-back, top), Vector2(-back, top - low)], out)
	# and the front, round the window
	var half := 0.52
	var y0 := foot + 0.17
	var y1 := top - 0.06
	for z: float in [z0, z0 - 0.10]:
		var out: Vector3 = turn * Vector3(0, 0, 1.0 if z == z0 else -1.0)
		for s: float in [-1.0, 1.0]:
			StructureView._quad(st, [on.call(s * half, foot - 0.125, z), on.call(s * w, foot - 0.125, z), on.call(s * w, top, z), on.call(s * half, top, z)], [Vector2(half, foot), Vector2(w, foot), Vector2(w, top), Vector2(half, top)], out)
		StructureView._quad(st, [on.call(-half, foot - 0.125, z), on.call(half, foot - 0.125, z), on.call(half, y0, z), on.call(-half, y0, z)], [Vector2(-half, foot), Vector2(half, foot), Vector2(half, y0), Vector2(-half, y0)], out)
		StructureView._quad(st, [on.call(-half, y1, z), on.call(half, y1, z), on.call(half, top, z), on.call(-half, top, z)], [Vector2(-half, y1), Vector2(half, y1), Vector2(half, top), Vector2(-half, top)], out)
		StructureView._tri(st, [on.call(-w, top, z), on.call(w, top, z), on.call(0.0, peak, z)], [Vector2(-w, top), Vector2(w, top), Vector2(0, peak)], out)
	st.index()
	var wall := MeshInstance3D.new()
	wall.mesh = Near.commit(st)
	wall.material_override = look.wall
	root.add_child(wall)
	if key != "":
		StructureView._add_collider(root, Near.of(wall.mesh).create_trimesh_shape(), Vector3.ZERO, key)
	# oak
	var oak := []
	var put := func(size: Vector3, dye: Color, where: Vector3) -> void: CottageKit._put(oak, size, dye, place * where, turn)
	for s: float in [-1.0, 1.0]:
		put.call(Vector3(0.15, high + 0.16, 0.15), wood[0], Vector3(s * (w - 0.055), foot + high / 2 - 0.05, z0 - 0.045))
		put.call(Vector3(0.10, y1 - y0 + 0.02, 0.15), wood[1], Vector3(s * (half - 0.03), (y0 + y1) / 2, z0 - 0.04))
		_rod(oak, on.call(s * (w - 0.02), top - 0.03, z0 - 0.02), on.call(s * (w - 0.02), top - 0.03, back + 0.05), 0.15, 0.12, wood[1])
	for s: float in [-1.0, 1.0]:                          # a casing round the hole, from within
		_rod(oak, on.call(s * (w - 0.03), foot - 0.155, z0 + 0.06), on.call(s * (w - 0.03), top - 0.155, back), 0.06, 0.15, wood[2])
	put.call(Vector3(2 * w + 0.08, 0.07, 0.16), wood[2], Vector3(0, foot - 0.16, z0 - 0.02))
	put.call(Vector3(2 * w - 0.26, 0.13, 0.17), wood[1], Vector3(0, top - 0.02, z0 - 0.045))
	put.call(Vector3(2 * half + 0.26, 0.08, 0.26), wood[0], Vector3(0, y0 - 0.02, z0 + 0.04))
	put.call(Vector3(0.06, y1 - y0, 0.08), wood[2], Vector3(0, (y0 + y1) / 2, z0 - 0.05))
	for s: float in [-1.0, 1.0]:
		put.call(Vector3(0.028, y1 - y0, 0.045), wood[2], Vector3(s * half * 0.5, (y0 + y1) / 2, z0 - 0.05))
	for k in 2:
		put.call(Vector3(2 * half - 0.1, 0.028, 0.045), wood[2], Vector3(0, lerpf(y0, y1, (k + 1) / 3.0), z0 - 0.05))
	put.call(Vector3(0.11, peak - top - 0.12, 0.13), wood[2], Vector3(0, (top + peak) / 2 - 0.03, z0 - 0.02))
	put.call(Vector3(2 * w + 0.16, 0.03, 0.20), LEAD, Vector3(0, foot - 0.02 + 0.03 * p, z0 + 0.10))     # lead under the sill
	CottageKit._join(root, oak)
	_pane(root, Vector2(2 * half, y1 - y0), place * Transform3D(Basis(), Vector3(0, (y0 + y1) / 2, z0 - 0.05)), key)
	# its roof: boards, then tiles in rows, each as far back as the slope
	var front := z0 + 0.24
	var boards := SurfaceTool.new()
	boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var laid := SurfaceTool.new()
	laid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends := []
	var slope := sqrt(1.0 + PEAK * PEAK)
	for s: float in [-1.0, 1.0]:
		var n := turn * (Vector3(s * PEAK, 1.0, 0) / slope)
		var edge := w + LAP
		var y := func(x: float) -> float: return peak - x * PEAK
		for k in 2:
			var q := [on.call(s * edge, y.call(edge) + 0.05 - k * 0.07, front), on.call(0.0, peak + 0.05 - k * 0.07, front), on.call(0.0, peak + 0.05 - k * 0.07, -(peak + 0.12) / p), on.call(s * edge, y.call(edge) + 0.05 - k * 0.07, -(y.call(edge) + 0.12) / p)]
			StructureView._quad(boards, q, [Vector2(front, 0), Vector2(front, 1), Vector2(-peak / p, 1), Vector2(-peak / p, 0)], n * (1.0 if k == 0 else -1.0))
		var rows := ceili((edge + 0.04) / 0.19)
		for r in rows:
			var x0 := edge + 0.04 - r * 0.19
			var x1 := maxf(x0 - 0.25, 0.0)
			var end: float = (y.call((x0 + x1) / 2) + 0.16) / p
			var z := front + 0.03 + (r % 2) * 0.15
			var first := true
			while z > -end:
				var a := minf(z, front + 0.03)
				var b := maxf(z - 0.31, -end)
				z -= 0.31
				if a - b < 0.05:
					continue
				var dye: Color = look.tiles[rng.randi() % look.tiles.size()]
				var lift := 0.085 + rng.randf() * 0.018
				var f := [on.call(s * x0, y.call(x0), a - 0.005) + n * lift, on.call(s * x0, y.call(x0), b + 0.005) + n * lift, on.call(s * x1, y.call(x1), b + 0.005) + n * 0.055, on.call(s * x1, y.call(x1), a - 0.005) + n * 0.055]
				var uv := Vector2(rng.randf(), rng.randf()) * 7.0
				Palette._facet(laid, f, [n, n, n, n], [uv, uv + Vector2(0.31, 0), uv + Vector2(0.31, 0.3), uv + Vector2(0, 0.3)], Palette._tone(dye, 3))
				var down := turn * Vector3(s, 0, 0)
				Palette._facet(laid, [f[0] - n * 0.045, f[1] - n * 0.045, f[1], f[0]], [down, down, down, down], [uv, uv + Vector2(0.31, 0), uv + Vector2(0.31, 0.05), uv + Vector2(0, 0.05)], Palette._tone(dye.darkened(0.28), 3))
				if first:
					var fore := turn * Vector3(0, 0, 1)
					Palette._facet(laid, [f[0] - n * 0.045, f[0], f[3], f[3] - n * 0.045], [fore, fore, fore, fore], [uv, uv, uv, uv], Palette._tone(dye.darkened(0.2), 3))
				first = false
		_rod(ends, on.call(s * (edge + 0.02), y.call(edge + 0.02) - 0.05, front - 0.01), on.call(0.0, peak - 0.05, front - 0.01), 0.17, 0.06, wood[0])
	boards.index()
	var under := MeshInstance3D.new()
	under.mesh = Near.commit(boards)
	under.material_override = look.boards
	root.add_child(under)
	if key != "":
		StructureView._add_collider(root, Near.of(under.mesh).create_trimesh_shape(), Vector3.ZERO, key)
	laid.index()
	var tiles := MeshInstance3D.new()
	tiles.mesh = Near.commit(laid)
	tiles.material_override = Palette.craft()
	root.add_child(tiles)
	var last := -peak / p
	var many := maxi(2, roundi((front - last) / 0.36))
	for k in many:
		CottageKit._put(ends, Vector3(0.13, 0.13, (front - last) / many + 0.03), look.tiles[rng.randi() % look.tiles.size()], on.call(0.0, peak + 0.07 + 0.01 * (k % 2), lerpf(front + 0.03, last, (k + 0.5) / many)), turn * Basis(Vector3.BACK, PI / 4))
	CottageKit._join(root, ends)


static func _rod(out: Array, a: Vector3, b: Vector3, high: float, wide: float, dye: Color) -> void:
	var way := (b - a).normalized()
	var side := Vector3.UP.cross(way).normalized()
	CottageKit._put(out, Vector3(wide, high, a.distance_to(b)), dye, (a + b) / 2, Basis(side, way.cross(side), way))
