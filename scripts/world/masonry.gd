class_name Masonry
extends RefCounted
## Stone cut for the night school: pillars, pointed arches, windows with coloured light in them. Drawn into
## one SurfaceTool, so a whole hall is a single mesh.


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	for p: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_color(colour)
		st.add_vertex(p)


static func box(st: SurfaceTool, xf: Transform3D, size: Vector3, colour: Color) -> void:
	var h := size / 2.0
	var p := []
	for i in 8:
		p.append(xf * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for f: Array in [[4, 6, 7, 5], [1, 3, 2, 0], [5, 7, 3, 1], [0, 2, 6, 4], [6, 2, 3, 7], [0, 4, 5, 1]]:
		quad(st, p[f[0]], p[f[1]], p[f[2]], p[f[3]], colour)


## A round thing on `foot`: rings of [height, how wide].
static func lathe(st: SurfaceTool, foot: Vector3, rings: Array, colour: Color, sides := 14) -> void:
	for i in rings.size() - 1:
		var y0: float = rings[i][0]
		var y1: float = rings[i + 1][0]
		var r0: float = rings[i][1]
		var r1: float = rings[i + 1][1]
		var slope := Vector3(0, clampf((r0 - r1) / maxf(absf(y1 - y0), 0.001), -50.0, 50.0), 0)
		for k in sides:
			var u := Vector3(cos(k * TAU / sides), 0, sin(k * TAU / sides))
			var v := Vector3(cos((k + 1) * TAU / sides), 0, sin((k + 1) * TAU / sides))
			for p: Array in [[u, r0, y0], [v, r0, y0], [u, r1, y1], [v, r0, y0], [v, r1, y1], [u, r1, y1]]:
				st.set_normal((p[0] + slope).normalized())
				st.set_color(colour)
				st.add_vertex(foot + p[0] * p[1] + Vector3(0, p[2], 0))


static func pillar(st: SurfaceTool, foot: Vector3, tall: float, r: float, colour: Color) -> void:
	lathe(st, foot, [[0.0, r * 1.7], [r * 0.6, r * 1.7], [r * 0.9, r * 1.35], [r * 1.3, r * 1.05], [tall - r * 2.4, r * 0.86], [tall - r * 1.9, r * 1.05], [tall - r * 1.2, r * 1.25], [tall - r * 0.4, r * 1.75], [tall, r * 1.75], [tall + 0.01, 0.0]], colour, 16)


## The line of a pointed arch, from the left springing to the right one, `wide` across and `rise` tall.
static func ogive(wide: float, rise: float, steps := 9) -> Array:
	var out := []
	for side: float in [-1.0, 1.0]:
		var bit := []
		for i in steps + 1:
			var t := i / float(steps)
			var a := t * PI / 2.0
			bit.append(Vector2(side * wide / 2.0 * pow(cos(a), 0.80), rise * (0.86 * sin(a) + 0.14 * t * t)))
		if side > 0.0:
			bit.reverse()
			bit.remove_at(0)
		out.append_array(bit)
	return out


## A rib along a line in a plane: `xf` takes (x, y) there. thick by deep.
static func rib(st: SurfaceTool, xf: Transform3D, line: Array, thick: float, deep: float, colour: Color) -> void:
	var d := deep / 2.0
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var a1 := a + _out(line, i) * thick
		var b1 := b + _out(line, i + 1) * thick
		var p := func(q: Vector2, z: float) -> Vector3: return xf * Vector3(q.x, q.y, z)
		quad(st, p.call(a, d), p.call(a1, d), p.call(b1, d), p.call(b, d), colour)
		quad(st, p.call(b, -d), p.call(b1, -d), p.call(a1, -d), p.call(a, -d), colour)
		quad(st, p.call(a, -d), p.call(a, d), p.call(b, d), p.call(b, -d), colour)
		quad(st, p.call(a1, d), p.call(a1, -d), p.call(b1, -d), p.call(b1, d), colour)


static func _out(line: Array, i: int) -> Vector2:
	var d: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
	return Vector2(-d.y, d.x)


## A pointed pane to go inside an arch, with somewhere for its picture: UV across and up it.
static func pane(st: SurfaceTool, xf: Transform3D, wide: float, tall: float, rise: float) -> void:
	var pts := [Vector2(-wide / 2.0, 0)]
	for p: Vector2 in ogive(wide, rise):
		pts.append(p + Vector2(0, tall - rise))
	pts.append(Vector2(wide / 2.0, 0))
	var mid := Vector2(0, tall * 0.45)
	for i in pts.size():
		for p: Vector2 in [mid, pts[i], pts[(i + 1) % pts.size()]]:
			st.set_normal(xf.basis.z)
			st.set_uv(Vector2(p.x / wide + 0.5, 1.0 - p.y / tall))
			st.set_color(Color.WHITE)
			st.add_vertex(xf * Vector3(p.x, p.y, 0))
