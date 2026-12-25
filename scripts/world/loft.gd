class_name Loft
extends RefCounted
## Smooth bodies drawn along a line: a row of rings, each [where, half as wide, half as high, colour on top,
## colour below], skinned over with soft normals. For beasts too particular to be made of balls.
## With a `grain` (metres) the skin gets UVs that count scales of that size round it and along it.


static func skin(st: SurfaceTool, rings: Array, sides := 18, caps := true, grain := 0.0, steps := 4) -> void:
	var fine := _smooth(rings, steps)
	var n := fine.size()
	var rows := []
	var round_ := 0.0
	if grain > 0.0:
		var wide := 0.0
		for ring: Array in rings:
			wide = maxf(wide, (ring[1] + ring[2]) * 0.5)
		round_ = maxf(roundf(TAU * wide / grain), 4.0)
	var walked := 0.0
	for i in n:
		var a: Vector3 = fine[maxi(i - 1, 0)][0]
		var b: Vector3 = fine[mini(i + 1, n - 1)][0]
		var ahead := (b - a).normalized()
		var right := Vector3.UP.cross(ahead)
		right = right.normalized() if right.length() > 0.05 else Vector3.RIGHT
		var up := ahead.cross(right).normalized()
		var row := []
		if i > 0 and grain > 0.0:
			walked += fine[i][0].distance_to(fine[i - 1][0]) / grain
		for k in sides:
			var t := k * TAU / sides
			row.append([fine[i][0] + right * cos(t) * fine[i][1] + up * sin(t) * fine[i][2], fine[i][4].lerp(fine[i][3], sin(t) * 0.5 + 0.5), Vector2(round_ * k / sides, walked)])
		rows.append(row)
	for i in n - 1:
		for k in sides:
			var j := (k + 1) % sides
			_quad(st, rows, i, k, j, round_)
	if caps:
		for end: int in [0, n - 1]:
			for k in sides:
				var j := (k + 1) % sides
				var tri := [fine[end][0], rows[end][k][0], rows[end][j][0]] if end == 0 else [fine[end][0], rows[end][j][0], rows[end][k][0]]
				var out: Vector3 = (fine[0][0] - fine[1][0] if end == 0 else fine[n - 1][0] - fine[n - 2][0]).normalized()
				for p: Vector3 in tri:
					st.set_normal(out)
					st.set_color(rows[end][k][1])
					if grain > 0.0:
						st.set_uv(rows[end][k][2])
					st.add_vertex(p)


static func _quad(st: SurfaceTool, rows: Array, i: int, k: int, j: int, round_: float) -> void:
	for at: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i, j), Vector2i(i, j), Vector2i(i + 1, k), Vector2i(i + 1, j)]:
		st.set_normal(_normal(rows, at.x, at.y))
		st.set_color(rows[at.x][at.y][1])
		if round_ > 0.0:
			st.set_uv(Vector2(round_, rows[at.x][at.y][2].y) if j == 0 and at.y == 0 else rows[at.x][at.y][2])
		st.add_vertex(rows[at.x][at.y][0])


static func _normal(rows: Array, i: int, k: int) -> Vector3:
	var sides: int = rows[i].size()
	var along: Vector3 = rows[mini(i + 1, rows.size() - 1)][k][0] - rows[maxi(i - 1, 0)][k][0]
	var round_: Vector3 = rows[i][(k + 1) % sides][0] - rows[i][(k + sides - 1) % sides][0]
	var n := round_.cross(along)
	return n.normalized() if n.length() > 0.00001 else Vector3.UP


## The same line with `more` steps between every two rings, rounded off.
static func _smooth(rings: Array, more: int) -> Array:
	var out := []
	for i in rings.size() - 1:
		var a: Array = rings[maxi(i - 1, 0)]
		var b: Array = rings[i]
		var c: Array = rings[i + 1]
		var d: Array = rings[mini(i + 2, rings.size() - 1)]
		for s in more:
			var t := s / float(more)
			out.append([b[0].cubic_interpolate(c[0], a[0], d[0], t), maxf(cubic_interpolate(b[1], c[1], a[1], d[1], t), 0.002), maxf(cubic_interpolate(b[2], c[2], a[2], d[2], t), 0.002), b[3].lerp(c[3], t), b[4].lerp(c[4], t)])
	out.append(rings[-1])
	return out
