class_name Bundle
extends RefCounted
## A box done up in a blanket: soft at the corners, creased, with a woven border, and rope pulled tight round it twice.

const FINE := 14
const ROPE := Color("d9c79c")


static func add(st: SurfaceTool, xf: Transform3D, size: Vector3, dye: Color, rng: RandomNumberGenerator) -> void:
	var h := size / 2.0
	var own := rng.randf() * 50.0
	for face: Array in [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.BACK], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]:
		var n: Vector3 = face[0]
		var v: Vector3 = face[1]
		var u := v.cross(n)
		for i in FINE:
			for j in FINE:
				var quad := []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					quad.append(n + u * ((i + c.x) * 2.0 / FINE - 1.0) + v * ((j + c.y) * 2.0 / FINE - 1.0))
				for c: int in [0, 1, 2, 0, 2, 3]:
					var q: Vector3 = quad[c]
					var p := _soft(q, h, own)
					var e := 0.05
					var du := _soft(q + u * e, h, own) - _soft(q - u * e, h, own)
					var dv := _soft(q + v * e, h, own) - _soft(q - v * e, h, own)
					var out := du.cross(dv).normalized()
					if out.dot(n) < 0.0:
						out = -out
					st.set_normal((xf.basis * out).normalized())
					st.set_color(_dyed(q, dye))
					st.add_vertex(xf * p)
	for x: float in [-0.46, 0.46]:
		_rope(st, xf, h, own, 0, x)
	_rope(st, xf, h, own, 2, 0.0)
	for x: float in [-0.46, 0.46]:      # tied, and then tied again
		var on := _soft(Vector3(x, 1.0, 0.0), h, own) + Vector3(0, 0.03, 0)
		for s: float in [-1.0, 1.0]:
			var loop: Array[Vector3] = []
			for k in 9:
				var a := TAU * k / 8.0
				loop.append(xf * (on + Vector3(sin(a) * 0.045, 0.014 + 0.030 * (1.0 - cos(a)) * 0.5, s * (1.0 - cos(a)) * 0.065)))
			_cord(st, loop, 0.013)
			_cord(st, [xf * on, xf * (on + Vector3(0.05 * s, 0.004, 0.05)), xf * (on + Vector3(0.075 * s, -0.012, 0.10))], 0.012)


## From a cube of two to the bundle: rounded, creased, and drawn in where the rope goes.
static func _soft(q: Vector3, h: Vector3, own: float) -> Vector3:
	var a := q.abs()
	var big := maxf(a.x, maxf(a.y, a.z))
	var c := q / big
	var r := pow(pow(absf(c.x), 7.0) + pow(absf(c.y), 7.0) + pow(absf(c.z), 7.0), 1.0 / 7.0)
	var p := c / r
	var tight := 0.0
	for x: float in [-0.46, 0.46]:
		tight = maxf(tight, exp(-pow((p.x - x) / 0.11, 2.0)))
	tight = maxf(tight, exp(-pow(p.z / 0.11, 2.0)) * 0.9)
	var crease := sin(p.x * 9.0 + p.y * 5.0 + own) * sin(p.z * 8.0 - p.y * 6.0 + own * 1.7) * 0.030 + sin((p.x - p.z) * 15.0 + p.y * 11.0 + own) * 0.014
	return p * h * (1.0 + crease - 0.055 * tight)


static func _dyed(q: Vector3, dye: Color) -> Color:
	var a := q.abs()
	var big := maxf(a.x, maxf(a.y, a.z))
	var y := q.y / big
	var c := dye
	if absf(absf(y) - 0.68) < 0.15:
		c = dye.lerp(Color("efe2c6"), 0.62)
	elif absf(absf(y) - 0.42) < 0.09:
		c = dye.darkened(0.34)
	return c.darkened(0.10 * (0.5 - 0.5 * y))


static func _rope(st: SurfaceTool, xf: Transform3D, h: Vector3, own: float, axis: int, off: float) -> void:
	var line: Array[Vector3] = []
	for k in 25:
		var a := TAU * k / 24.0
		var q := Vector3(0, cos(a), sin(a)) if axis == 0 else Vector3(sin(a), cos(a), 0)
		q /= maxf(absf(q.x), maxf(absf(q.y), absf(q.z)))
		q[axis] = off
		line.append(xf * (_soft(q, h, own) * 1.022))
	_cord(st, line, 0.017)


static func _cord(st: SurfaceTool, line: Array[Vector3], r: float) -> void:
	for i in line.size() - 1:
		var way := (line[i + 1] - line[i]).normalized()
		if way.length() < 0.5:
			continue
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(way)
		for j in 5:
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a: float = TAU * (j + c[1]) / 5.0
				var n := side * cos(a) + up * sin(a)
				st.set_normal(n)
				st.set_color(ROPE.darkened(0.16 if (i + j) % 2 == 0 else 0.0))
				st.add_vertex(line[i + c[0]] + n * r)
